import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:works_without_signal/core/database/database_helper.dart';
import 'package:works_without_signal/data/datasources/local/visit_local_datasource.dart';
import 'package:works_without_signal/data/models/visit_model.dart';
import 'package:works_without_signal/data/repositories/visit_repository.dart';

void main() {
  late DatabaseHelper databaseHelper;
  late Database database;
  late VisitLocalDataSource dataSource;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    databaseHelper = DatabaseHelper.forTesting();
    database = await databaseHelper.database;
    dataSource = VisitLocalDataSource(databaseHelper: databaseHelper);
  });

  tearDown(() async {
    await database.close();
  });

  VisitModel visit({
    String id = 'visit-1',
    DateTime? createdAt,
    bool isSynced = false,
  }) =>
      VisitModel(
        id: id,
        shopName: 'Corner Store',
        outcome: 'Completed',
        note: 'Follow up next week',
        createdAt: createdAt ?? DateTime(2026, 12, 17, 10),
        isSynced: isSynced,
      );

  test('creates visits table and applies is_synced default', () async {
    final columns = await database.rawQuery('PRAGMA table_info(visits)');
    expect(columns.map((column) => column['name']), containsAll([
      'id',
      'shop_name',
      'outcome',
      'note',
      'created_at',
      'is_synced',
    ]));

    await database.insert('visits', {
      'id': 'default-sync',
      'shop_name': 'Corner Store',
      'outcome': 'Completed',
      'created_at': DateTime(2026, 12, 17, 10).toIso8601String(),
    });
    final saved = await dataSource.getAllVisits();

    expect(saved.single.id, 'default-sync');
    expect(saved.single.isSynced, isFalse);
  });

  test('insertVisit persists fields and keeps the UUID on retrieval', () async {
    final original = visit(id: 'stable-id', isSynced: true);

    await dataSource.insertVisit(original);
    final restored = (await dataSource.getAllVisits()).single;

    expect(restored.id, original.id);
    expect(restored.shopName, original.shopName);
    expect(restored.outcome, original.outcome);
    expect(restored.note, original.note);
    expect(restored.createdAt, original.createdAt);
    expect(restored.isSynced, isTrue);
  });

  test('getTodayVisits uses local calendar day boundaries', () async {
    final now = DateTime(2026, 12, 17, 12);
    await dataSource.insertVisit(visit(
      id: 'yesterday',
      createdAt: DateTime(2026, 12, 16, 23, 59, 59),
    ));
    await dataSource.insertVisit(visit(
      id: 'today-start',
      createdAt: DateTime(2026, 12, 17),
    ));
    await dataSource.insertVisit(visit(
      id: 'today-end',
      createdAt: DateTime(2026, 12, 17, 23, 59, 59),
    ));
    await dataSource.insertVisit(visit(
      id: 'tomorrow',
      createdAt: DateTime(2026, 12, 18),
    ));

    final todaysVisits = await dataSource.getTodayVisits(now: now);

    expect(todaysVisits.map((item) => item.id), ['today-end', 'today-start']);
  });

  test('getPendingVisits returns only unsynced visits', () async {
    await dataSource.insertVisit(visit(id: 'pending'));
    await dataSource.insertVisit(visit(id: 'synced', isSynced: true));

    final pendingVisits = await dataSource.getPendingVisits();

    expect(pendingVisits.map((item) => item.id), ['pending']);
  });

  test('updateSyncStatus updates the matching ID only', () async {
    await dataSource.insertVisit(visit(id: 'target'));
    await dataSource.insertVisit(visit(id: 'other'));

    final updatedCount = await dataSource.updateSyncStatus('target', true);
    final visits = {for (final item in await dataSource.getAllVisits()) item.id: item};

    expect(updatedCount, 1);
    expect(visits['target']!.isSynced, isTrue);
    expect(visits['other']!.isSynced, isFalse);
  });

  test('repository addVisit saves the visit in local storage', () async {
    final repository = VisitRepository(dataSource);
    final newVisit = visit(id: 'repository-added');

    await repository.addVisit(newVisit);

    expect((await dataSource.getAllVisits()).single.id, newVisit.id);
  });

  test('local records survive closing and reopening the database', () async {
    final tempDirectory = await Directory.systemTemp.createTemp('visit-db-');
    final filePath = path.join(tempDirectory.path, 'visits.db');
    final firstHelper = DatabaseHelper.forTesting(databasePath: filePath);
    final firstDataSource = VisitLocalDataSource(databaseHelper: firstHelper);
    final record = visit(id: 'persists-across-reopen');
    await firstDataSource.insertVisit(record);
    await (await firstHelper.database).close();

    final reopenedHelper = DatabaseHelper.forTesting(databasePath: filePath);
    final reopenedVisits = await VisitLocalDataSource(
      databaseHelper: reopenedHelper,
    ).getAllVisits();
    await (await reopenedHelper.database).close();
    await tempDirectory.delete(recursive: true);

    expect(reopenedVisits.single.id, record.id);
    expect(reopenedVisits.single.isSynced, isFalse);
  });
}
