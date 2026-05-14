import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/db_factory_stub.dart'
    if (dart.library.html) '../utils/db_factory_web.dart'
    if (dart.library.io) '../utils/db_factory_io.dart'
    as db;

class OrderDb {
  static Database? _database;
  static const String _dbName = 'cocoscrub_orders.db';

  static Future<Database> _open() async {
    if (_database != null && _database!.isOpen) return _database!;

    await db.initDbFactory();
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS orders (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            customer_name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            delivery_address TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            payment_method TEXT NOT NULL DEFAULT 'cod',
            status TEXT NOT NULL DEFAULT 'pending',
            subtotal REAL NOT NULL DEFAULT 0,
            delivery_fee REAL NOT NULL DEFAULT 0,
            total REAL NOT NULL DEFAULT 0,
            items_json TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        ''');
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_orders_user_created ON orders(user_id, created_at DESC);',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);',
        );
      },
    );

    return _database!;
  }

  static Future<int> insertOrder({
    required String id,
    required String userId,
    required String customerName,
    required String phone,
    required String deliveryAddress,
    required String notes,
    required String paymentMethod,
    required String status,
    required double subtotal,
    required double deliveryFee,
    required double total,
    required String itemsJson,
    required int createdAt,
  }) async {
    final db = await _open();
    return db.insert('orders', {
      'id': id,
      'user_id': userId,
      'customer_name': customerName,
      'phone': phone,
      'delivery_address': deliveryAddress,
      'notes': notes,
      'payment_method': paymentMethod,
      'status': status,
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'total': total,
      'items_json': itemsJson,
      'created_at': createdAt,
      'updated_at': createdAt,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  static Future<List<Map<String, dynamic>>> getOrders({
    String? userId,
    String? status,
  }) async {
    final db = await _open();
    final whereParts = <String>[];
    final args = <Object?>[];

    if (userId != null && userId.isNotEmpty) {
      whereParts.add('user_id = ?');
      args.add(userId);
    }

    if (status != null && status.isNotEmpty) {
      whereParts.add('LOWER(status) = LOWER(?)');
      args.add(status);
    }

    return db.query(
      'orders',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereParts.isEmpty ? null : args,
      orderBy: 'created_at DESC',
    );
  }

  static Future<Map<String, dynamic>?> getOrderById(String id) async {
    final db = await _open();
    final rows = await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  static Future<int> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    final db = await _open();
    return db.update(
      'orders',
      {'status': status, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }
}
