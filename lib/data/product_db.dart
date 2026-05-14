import 'dart:convert';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
// Use conditional import to pick correct database factory per platform
import '../utils/db_factory_stub.dart'
    if (dart.library.html) '../utils/db_factory_web.dart'
    if (dart.library.io) '../utils/db_factory_io.dart'
    as db;

class ProductDB {
  static Database? _db;

  static Future<Database> _open() async {
    if (_db != null && _db!.isOpen) return _db!;
    // Initialize platform-specific databaseFactory
    await db.initDbFactory();
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'cocoscrub_products.db');
    _db = await openDatabase(path);
    await _migrate(_db!);
    return _db!;
  }

  static Future<Database> _reopen() async {
    try {
      await _db?.close();
    } catch (_) {}
    _db = null;
    return _open();
  }

  static Future<void> _migrate(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        price REAL NOT NULL,
        stock INTEGER NOT NULL,
        unit TEXT NOT NULL,
        min_stock INTEGER NOT NULL,
        category TEXT NOT NULL,
        is_active INTEGER NOT NULL,
        is_featured INTEGER NOT NULL,
        is_organic INTEGER NOT NULL,
        images_json TEXT NOT NULL,
        created_at INTEGER NOT NULL
      );
    ''');
  }

  static Future<void> insertProduct({
    required String id,
    required String name,
    required String description,
    required double price,
    required int stock,
    required String unit,
    required int minStock,
    required String category,
    required bool isActive,
    required bool isFeatured,
    required bool isOrganic,
    required List<Uint8List> imagesBytes,
    required int createdAt,
  }) async {
    final imagesBase64 = imagesBytes.map((b) => base64Encode(b)).toList();
    Future<void> doInsert(DatabaseExecutor db) async {
      await db.insert('products', {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'stock': stock,
        'unit': unit,
        'min_stock': minStock,
        'category': category,
        'is_active': isActive ? 1 : 0,
        'is_featured': isFeatured ? 1 : 0,
        'is_organic': isOrganic ? 1 : 0,
        'images_json': jsonEncode(imagesBase64),
        'created_at': createdAt,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    try {
      final db = await _open();
      await db.transaction((txn) async => await doInsert(txn));
    } on DatabaseException catch (e) {
      if (e.isOpenFailedError() ||
          (e.toString().toLowerCase().contains('invalid transaction'))) {
        final db = await _reopen();
        await db.transaction((txn) async => await doInsert(txn));
      } else {
        rethrow;
      }
    }
  }

  static Future<List<Map<String, dynamic>>> getAll() async {
    try {
      final db = await _open();
      return db.query('products', orderBy: 'created_at DESC');
    } on DatabaseException catch (e) {
      if (e.isOpenFailedError() ||
          (e.toString().toLowerCase().contains('invalid transaction'))) {
        final db = await _reopen();
        return db.query('products', orderBy: 'created_at DESC');
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getById(String id) async {
    try {
      final db = await _open();
      final rows = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return rows.first;
    } on DatabaseException catch (e) {
      if (e.isOpenFailedError() ||
          (e.toString().toLowerCase().contains('invalid transaction'))) {
        final db = await _reopen();
        final rows = await db.query(
          'products',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) return null;
        return rows.first;
      }
      rethrow;
    }
  }

  static Future<int> updateProduct({
    required String id,
    String? name,
    String? description,
    double? price,
    int? stock,
    String? unit,
    int? minStock,
    String? category,
    bool? isActive,
    bool? isFeatured,
    bool? isOrganic,
    List<String>? imagesDataUrls,
  }) async {
    Future<int> doUpdate(DatabaseExecutor db) async {
      final Map<String, Object?> data = {};
      if (name != null) data['name'] = name;
      if (description != null) data['description'] = description;
      if (price != null) data['price'] = price;
      if (stock != null) data['stock'] = stock;
      if (unit != null) data['unit'] = unit;
      if (minStock != null) data['min_stock'] = minStock;
      if (category != null) data['category'] = category;
      if (isActive != null) data['is_active'] = isActive ? 1 : 0;
      if (isFeatured != null) data['is_featured'] = isFeatured ? 1 : 0;
      if (isOrganic != null) data['is_organic'] = isOrganic ? 1 : 0;
      if (imagesDataUrls != null) {
        final List<String> stored = imagesDataUrls.map((s) {
          if (s.startsWith('data:image')) {
            final idx = s.indexOf(',');
            return idx != -1 ? s.substring(idx + 1) : s;
          }
          return s;
        }).toList();
        data['images_json'] = jsonEncode(stored);
      }
      if (data.isEmpty) return 0;
      return db.update('products', data, where: 'id = ?', whereArgs: [id]);
    }

    try {
      final db = await _open();
      return await db.transaction((txn) async => await doUpdate(txn));
    } on DatabaseException catch (e) {
      if (e.isOpenFailedError() ||
          (e.toString().toLowerCase().contains('invalid transaction'))) {
        final db = await _reopen();
        return await db.transaction((txn) async => await doUpdate(txn));
      }
      rethrow;
    }
  }

  static Future<int> deleteProduct(String id) async {
    try {
      final db = await _open();
      return db.delete('products', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (e) {
      if (e.isOpenFailedError() ||
          (e.toString().toLowerCase().contains('invalid transaction'))) {
        final db = await _reopen();
        return db.delete('products', where: 'id = ?', whereArgs: [id]);
      }
      rethrow;
    }
  }
}
