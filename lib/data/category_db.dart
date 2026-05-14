import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class CategoryDb {
  static const _dbName = 'cocoscrub.db';
  static const _dbVersion = 1;
  static const table = 'categories';

  static Database? _db;

  static Future<Database> _open() async {
    if (_db != null) return _db!;
    final databasesPath = await getDatabasesPath();
    final path = p.join(databasesPath, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            icon TEXT
          );
        ''');
      },
    );
    return _db!;
  }

  static Future<List<Map<String, Object?>>> getAll() async {
    final db = await _open();
    return db.query(table, orderBy: 'name ASC');
  }

  static Future<int> insert({required String name, String? icon}) async {
    final db = await _open();
    return await db.insert(table, {
      'name': name,
      'icon': icon ?? 'category',
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  static Future<int> update({
    required int id,
    required String name,
    String? icon,
  }) async {
    final db = await _open();
    return await db.update(
      table,
      {'name': name, 'icon': icon},
      where: 'id = ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  static Future<int> delete(int id) async {
    final db = await _open();
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> deleteAll() async {
    final db = await _open();
    return await db.delete(table);
  }

  static Future<bool> existsByName(String name, {int? excludeId}) async {
    final db = await _open();
    final res = await db.query(
      table,
      where: excludeId == null
          ? 'LOWER(name) = LOWER(?)'
          : 'LOWER(name) = LOWER(?) AND id != ?',
      whereArgs: excludeId == null ? [name] : [name, excludeId],
      limit: 1,
    );
    return res.isNotEmpty;
  }
}
