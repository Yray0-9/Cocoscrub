import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/db_factory_stub.dart'
    if (dart.library.html) '../utils/db_factory_web.dart'
    if (dart.library.io) '../utils/db_factory_io.dart'
    as db;

class UserDb {
  static Database? _database;
  static const String _dbName = 'cocoscrub_users.db';
  static const String _defaultAdminName = 'Administrator';
  static const String _defaultAdminEmail = 'admin@cocoscrub.local';
  static const String _defaultAdminPassword = 'admin123';
  static const String _backupAdminName = 'COCOSCRUB Admin';
  static const String _backupAdminEmail = 'superadmin@cocoscrub.local';
  static const String _backupAdminPassword = 'Admin@1234';

  static Future<Database> _open() async {
    if (_database != null && _database!.isOpen) return _database!;

    await db.initDbFactory();
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _database = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE COLLATE NOCASE,
            phone TEXT NOT NULL DEFAULT '',
            password TEXT NOT NULL,
            address TEXT NOT NULL DEFAULT '',
            account_type TEXT NOT NULL DEFAULT 'customer',
            profile_image TEXT,
            member_since INTEGER NOT NULL,
            premium_status INTEGER NOT NULL DEFAULT 0
          );
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE users ADD COLUMN premium_status INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );

    await _ensureDefaultAdmin(_database!);
    return _database!;
  }

  static Future<void> _ensureDefaultAdmin(Database db) async {
    await _seedAdmin(
      db,
      name: _defaultAdminName,
      email: _defaultAdminEmail,
      password: _defaultAdminPassword,
    );
    await _seedAdmin(
      db,
      name: _backupAdminName,
      email: _backupAdminEmail,
      password: _backupAdminPassword,
    );
  }

  static Future<void> _seedAdmin(
    Database db, {
    required String name,
    required String email,
    required String password,
  }) async {
    await db.insert('users', {
      'name': name,
      'email': email,
      'phone': '',
      'password': password,
      'address': 'Local Device',
      'account_type': 'admin',
      'profile_image': null,
      'member_since': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  static Future<Map<String, dynamic>?> findByEmail(String email) async {
    final db = await _open();
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  static Future<Map<String, dynamic>?> findById(String id) async {
    final parsed = int.tryParse(id);
    if (parsed == null) return null;

    final db = await _open();
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [parsed],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  static Future<bool> emailExists(String email, {int? excludeId}) async {
    final db = await _open();
    final where = excludeId == null
        ? 'LOWER(email) = LOWER(?)'
        : 'LOWER(email) = LOWER(?) AND id != ?';
    final args = excludeId == null ? [email.trim()] : [email.trim(), excludeId];

    final rows = await db.query(
      'users',
      where: where,
      whereArgs: args,
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  static Future<int> createUser({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String address,
    String accountType = 'customer',
    String? profileImage,
    bool isPremium = false,
  }) async {
    final db = await _open();
    return db.insert('users', {
      'name': name,
      'email': email.trim(),
      'phone': phone,
      'password': password,
      'address': address,
      'account_type': accountType,
      'profile_image': profileImage,
      'member_since': DateTime.now().millisecondsSinceEpoch,
      'premium_status': isPremium ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  static Future<int> updateProfile({
    required int id,
    required String name,
    required String email,
    required String phone,
    required String address,
    String? profileImage,
  }) async {
    final db = await _open();
    return db.update(
      'users',
      {
        'name': name,
        'email': email.trim(),
        'phone': phone,
        'address': address,
        'profile_image': profileImage,
      },
      where: 'id = ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  static Future<bool> verifyPassword({
    required int id,
    required String currentPassword,
  }) async {
    final db = await _open();
    final rows = await db.query(
      'users',
      columns: ['password'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final stored = (rows.first['password'] ?? '').toString();
    return stored == currentPassword;
  }

  static Future<int> updatePassword({
    required int id,
    required String newPassword,
  }) async {
    final db = await _open();
    return db.update(
      'users',
      {'password': newPassword},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> updatePremiumStatus({
    required int id,
    required bool isPremium,
  }) async {
    final db = await _open();
    return db.update(
      'users',
      {'premium_status': isPremium ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
