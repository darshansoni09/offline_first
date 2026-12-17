import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../models/visit_model.dart';

class VisitLocalDataSource {
  VisitLocalDataSource({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<void> insertVisit(VisitModel visit) async {
    final db = await _databaseHelper.database;
    await db.insert(
      DatabaseHelper.visitsTable,
      visit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<VisitModel>> getTodayVisits({DateTime? now}) async {
    final date = now ?? DateTime.now();
    final startOfDay = DateTime(date.year, date.month, date.day);
    final startOfTomorrow = startOfDay.add(const Duration(days: 1));
    final db = await _databaseHelper.database;
    final rows = await db.query(
      DatabaseHelper.visitsTable,
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [
        startOfDay.toIso8601String(),
        startOfTomorrow.toIso8601String(),
      ],
      orderBy: 'created_at DESC',
    );
    return rows.map(VisitModel.fromMap).toList(growable: false);
  }

  Future<List<VisitModel>> getPendingVisits() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      DatabaseHelper.visitsTable,
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'created_at ASC',
    );
    return rows.map(VisitModel.fromMap).toList(growable: false);
  }

  Future<int> updateSyncStatus(String id, bool isSynced) async {
    final db = await _databaseHelper.database;
    return db.update(
      DatabaseHelper.visitsTable,
      {'is_synced': isSynced ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<VisitModel>> getAllVisits() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      DatabaseHelper.visitsTable,
      orderBy: 'created_at DESC',
    );
    return rows.map(VisitModel.fromMap).toList(growable: false);
  }
}
