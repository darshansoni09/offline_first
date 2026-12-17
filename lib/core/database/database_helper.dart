import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._({String? databasePathOverride})
      : _databasePathOverride = databasePathOverride;

  /// Creates an isolated in-memory helper for database tests.
  DatabaseHelper.forTesting({String? databasePath})
      : this._(databasePathOverride: databasePath ?? ':memory:');

  static final DatabaseHelper instance = DatabaseHelper._();
  static const _databaseName = 'works_without_signal.db';
  static const visitsTable = 'visits';

  final String? _databasePathOverride;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final databasePath = _databasePathOverride ??
        path.join(await getDatabasesPath(), _databaseName);
    final db = await openDatabase(
      databasePath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $visitsTable (
            id TEXT PRIMARY KEY NOT NULL,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT,
            created_at TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
    _database = db;
    return db;
  }
}
