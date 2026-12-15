import 'package:sqflite/sqflite.dart';
import 'history.dart';

/// Only aggregate counts are persisted. No imported keys, values or filenames.
class ReportDatabase {
  final Database _db;
  ReportDatabase(this._db);

  static Future<ReportDatabase> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final location = path ?? '${await f.getDatabasesPath()}/toolbox_reports.db';
    final db = await f.openDatabase(location, options: OpenDatabaseOptions(
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA secure_delete = ON');
      },
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE reports (position INTEGER PRIMARY KEY, nodes INTEGER NOT NULL CHECK(nodes BETWEEN 1 AND 100000), keys INTEGER NOT NULL CHECK(keys >= 0 AND keys < nodes), depth INTEGER NOT NULL CHECK(depth BETWEEN 0 AND 64 AND depth < nodes))');
        await db.execute('CREATE TABLE metadata (name TEXT PRIMARY KEY, value INTEGER NOT NULL)');
      },
    ));
    return ReportDatabase(db);
  }

  static Future<void> _replace(DatabaseExecutor db, List<Map<String,int>> rows) async {
    final validated = rows.take(HistoryStore.limit).map(HistoryStore.summary).toList();
    await db.delete('reports');
    for (var i = 0; i < validated.length; i++) {
      await db.insert('reports', {'position':i,...validated[i]});
    }
  }

  /// The migration marker is committed atomically with the rows. A stale
  /// legacy preference can never restore history after it was cleared.
  Future<void> migrateLegacy(String? raw) async {
    final rows = HistoryStore.restore(raw);
    await _db.transaction((txn) async {
      final marker = await txn.query('metadata', where:'name = ?', whereArgs:['legacy_v1']);
      if (marker.isNotEmpty) return;
      final existing = await txn.query('reports', limit:1);
      if (existing.isEmpty) await _replace(txn, rows);
      await txn.insert('metadata', {'name':'legacy_v1','value':1});
    });
  }

  Future<List<Map<String,int>>> load() async {
    final rows = await _db.query('reports', orderBy:'position ASC', limit:HistoryStore.limit);
    return rows.map(HistoryStore.summary).toList();
  }

  Future<void> replace(List<Map<String,int>> rows) =>
    _db.transaction((txn) async {
      await _replace(txn, rows);
      // A database write supersedes any legacy history even if preferences
      // were temporarily unavailable when the database opened.
      await txn.insert('metadata', {'name':'legacy_v1','value':1}, conflictAlgorithm:ConflictAlgorithm.replace);
    });

  Future<void> close() => _db.close();
}
