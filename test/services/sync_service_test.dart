import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:works_without_signal/core/database/database_helper.dart';
import 'package:works_without_signal/core/network/connectivity_service.dart';
import 'package:works_without_signal/data/datasources/local/visit_local_datasource.dart';
import 'package:works_without_signal/data/datasources/remote/fake_visit_remote_data_source.dart';
import 'package:works_without_signal/data/models/visit_model.dart';
import 'package:works_without_signal/data/repositories/visit_repository.dart';
import 'package:works_without_signal/features/visits/controllers/visit_controller.dart';
import 'package:works_without_signal/services/sync_service.dart';

class _CountingRemoteDataSource extends FakeVisitRemoteDataSource {
  _CountingRemoteDataSource() : super(uploadDelay: Duration.zero);

  final Map<String, int> uploadAttempts = {};
  final Set<String> _activeVisitIds = {};
  final Set<String> duplicateConcurrentVisitIds = {};
  final Set<String> failingVisitIds = {};
  final Completer<void> firstUploadStarted = Completer<void>();
  Completer<void>? blockUploads;

  @override
  Future<void> uploadVisit(VisitModel visit) async {
    uploadAttempts.update(visit.id, (count) => count + 1, ifAbsent: () => 1);
    if (!_activeVisitIds.add(visit.id)) {
      duplicateConcurrentVisitIds.add(visit.id);
    }
    if (!firstUploadStarted.isCompleted) firstUploadStarted.complete();
    try {
      final uploadBlock = blockUploads;
      if (uploadBlock != null) await uploadBlock.future;
      if (failingVisitIds.contains(visit.id)) {
        throw const FakeRemoteUploadException('One simulated upload failed.');
      }
      await super.uploadVisit(visit);
    } finally {
      _activeVisitIds.remove(visit.id);
    }
  }
}

void main() {
  late DatabaseHelper databaseHelper;
  late Database database;
  late VisitRepository repository;
  late _CountingRemoteDataSource remoteDataSource;
  late ConnectivityService connectivityService;
  late StreamController<List<ConnectivityResult>> networkEvents;
  late SyncService syncService;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    databaseHelper = DatabaseHelper.forTesting();
    database = await databaseHelper.database;
    repository = VisitRepository(
      VisitLocalDataSource(databaseHelper: databaseHelper),
    );
    remoteDataSource = _CountingRemoteDataSource();
    networkEvents = StreamController<List<ConnectivityResult>>.broadcast(
      sync: true,
    );
    connectivityService = ConnectivityService(
      connectivityChanges: networkEvents.stream,
      checkConnectivity: () async => [ConnectivityResult.none],
    )..onInit();
    syncService = SyncService(
      repository: repository,
      remoteDataSource: remoteDataSource,
      connectivityService: connectivityService,
      retryBaseDelay: const Duration(milliseconds: 1),
    )..onInit();
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() async {
    syncService.onClose();
    connectivityService.onClose();
    await networkEvents.close();
    await database.close();
  });

  VisitModel visit(String id) => VisitModel(
    id: id,
    shopName: 'Shop $id',
    outcome: 'Interested',
    createdAt: DateTime(2026, 12, 17, 10),
  );

  Future<void> restoreNetwork() async {
    final previousRevision = syncService.syncRevision.value;
    final syncCompleted = syncService.syncRevision.stream.firstWhere(
      (revision) => revision > previousRevision,
    );
    networkEvents.add(const [ConnectivityResult.wifi]);
    await syncCompleted.timeout(const Duration(seconds: 3));
  }

  Future<void> disconnectThenRestoreNetwork() async {
    networkEvents.add(const [ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    await restoreNetwork();
  }

  test(
    'automatically syncs multiple visits when connectivity returns',
    () async {
      await repository.addVisit(visit('first'));
      await repository.addVisit(visit('second'));
      expect(await repository.getPendingVisits(), hasLength(2));

      await restoreNetwork();

      expect(
        remoteDataSource.receivedVisits.map((item) => item.id),
        containsAll(['first', 'second']),
      );
      expect(await repository.getPendingVisits(), isEmpty);
      expect(
        (await repository.getAllVisits()).every((item) => item.isSynced),
        isTrue,
      );
    },
  );

  test('server failure leaves visits pending', () async {
    await repository.addVisit(visit('will-fail'));
    remoteDataSource.setFailureMode(true);

    await restoreNetwork();

    expect(remoteDataSource.receivedVisits, isEmpty);
    expect((await repository.getPendingVisits()).single.id, 'will-fail');
    expect(
      remoteDataSource.uploadAttempts['will-fail'],
      SyncService.maxUploadAttempts,
    );
  });

  test(
    'failed visit retries automatically when connectivity returns again',
    () async {
      await repository.addVisit(visit('retry'));
      remoteDataSource.setFailureMode(true);
      await restoreNetwork();
      expect(await repository.getPendingVisits(), hasLength(1));

      remoteDataSource.setFailureMode(false);
      await disconnectThenRestoreNetwork();

      expect(remoteDataSource.receivedVisits.map((item) => item.id), ['retry']);
      expect(await repository.getPendingVisits(), isEmpty);
      expect(
        remoteDataSource.uploadAttempts['retry'],
        SyncService.maxUploadAttempts + 1,
      );
    },
  );

  test('saving while connected immediately starts synchronization', () async {
    await restoreNetwork();
    final controller = VisitController(repository, syncService)..onInit();

    final saved = await controller.addVisit(
      shopName: 'Online Shop',
      outcome: 'Interested',
    );
    controller.onClose();

    expect(saved, isTrue);
    expect(remoteDataSource.receivedVisits, hasLength(1));
    expect((await repository.getAllVisits()).single.isSynced, isTrue);
  });

  test('fake remote prevents duplicate uploads by visit ID', () async {
    final remote = FakeVisitRemoteDataSource(uploadDelay: Duration.zero);
    final repeatedVisit = visit('duplicate');

    await remote.uploadVisit(repeatedVisit);
    await remote.uploadVisit(repeatedVisit);

    expect(remote.receivedVisits, hasLength(1));
    expect(remote.receivedVisits.single.id, 'duplicate');
  });

  test('one failed upload does not block other visits in the batch', () async {
    await repository.addVisit(visit('failure'));
    await repository.addVisit(visit('success'));
    remoteDataSource.failingVisitIds.add('failure');

    await restoreNetwork();

    final visits = {
      for (final item in await repository.getAllVisits()) item.id: item,
    };
    expect(visits['failure']!.isSynced, isFalse);
    expect(visits['success']!.isSynced, isTrue);
    expect(remoteDataSource.receivedVisits.map((item) => item.id), ['success']);
  });

  test(
    'overlapping sync requests queue remaining work without duplicate uploads',
    () async {
      await restoreNetwork();
      remoteDataSource.blockUploads = Completer<void>();
      await repository.addVisit(visit('first'));

      final startingRevision = syncService.syncRevision.value;
      final queuedSyncsFinished = syncService.syncRevision.stream.firstWhere(
        (revision) => revision >= startingRevision + 2,
      );
      final firstSync = syncService.syncPendingVisits();
      await remoteDataSource.firstUploadStarted.future.timeout(
        const Duration(seconds: 2),
      );
      await repository.addVisit(visit('second'));
      await syncService.syncPendingVisits();
      remoteDataSource.blockUploads!.complete();

      await firstSync;
      await queuedSyncsFinished.timeout(const Duration(seconds: 3));

      expect(remoteDataSource.uploadAttempts, {'first': 1, 'second': 1});
      expect(remoteDataSource.duplicateConcurrentVisitIds, isEmpty);
      expect(await repository.getPendingVisits(), isEmpty);
    },
  );
}
