import 'dart:async';

import 'package:get/get.dart';

import '../core/network/connectivity_service.dart';
import '../data/datasources/remote/fake_visit_remote_data_source.dart';
import '../data/models/visit_model.dart';
import '../data/repositories/visit_repository.dart';

class SyncService extends GetxService {
  SyncService({
    required VisitRepository repository,
    required FakeVisitRemoteDataSource remoteDataSource,
    required ConnectivityService connectivityService,
    this.retryBaseDelay = const Duration(milliseconds: 250),
  }) : _repository = repository,
       _remoteDataSource = remoteDataSource,
       _connectivityService = connectivityService;

  final VisitRepository _repository;
  final FakeVisitRemoteDataSource _remoteDataSource;
  final ConnectivityService _connectivityService;
  final Duration retryBaseDelay;

  static const maxUploadAttempts = 3;

  final RxBool isSyncing = false.obs;
  final RxInt syncRevision = 0.obs;

  StreamSubscription<bool>? _connectivitySubscription;
  bool _syncInProgress = false;
  bool _syncRequestedWhileBusy = false;

  @override
  void onInit() {
    super.onInit();
    _connectivitySubscription = _connectivityService.hasNetworkConnection
        .listen((connected) {
          if (connected) unawaited(syncPendingVisits());
        });
    if (_connectivityService.isConnectedToNetwork) {
      unawaited(syncPendingVisits());
    }
  }

  Future<void> syncPendingVisits() async {
    if (_syncInProgress) {
      _syncRequestedWhileBusy = true;
      return;
    }
    if (!_connectivityService.isConnectedToNetwork) return;

    _syncInProgress = true;
    isSyncing.value = true;
    try {
      final pendingVisits = await _repository.getPendingVisits();
      for (final visit in pendingVisits) {
        await _uploadVisitWithRetries(visit);
      }
    } catch (_) {
      // Local read failures leave records untouched and can be retried next time.
    } finally {
      syncRevision.value++;
      _syncInProgress = false;
      isSyncing.value = false;
      if (_syncRequestedWhileBusy &&
          _connectivityService.isConnectedToNetwork) {
        _syncRequestedWhileBusy = false;
        unawaited(syncPendingVisits());
      } else {
        _syncRequestedWhileBusy = false;
      }
    }
  }

  Future<void> _uploadVisitWithRetries(VisitModel visit) async {
    for (var attempt = 0; attempt < maxUploadAttempts; attempt++) {
      if (!_connectivityService.isConnectedToNetwork) return;
      try {
        await _remoteDataSource.uploadVisit(visit);
        await _repository.updateSyncStatus(visit.id, true);
        return;
      } catch (_) {
        final isFinalAttempt = attempt + 1 == maxUploadAttempts;
        if (isFinalAttempt || !_connectivityService.isConnectedToNetwork) {
          return;
        }
        final backoffFactor = 1 << attempt;
        final delay = Duration(
          microseconds: retryBaseDelay.inMicroseconds * backoffFactor,
        );
        if (delay > Duration.zero) await Future<void>.delayed(delay);
      }
    }
  }

  @override
  void onClose() {
    _connectivitySubscription?.cancel();
    super.onClose();
  }
}
