
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/user_model.dart';
import '../models/pickup_model.dart';

class DBHelper {
  DBHelper._privateConstructor();

  static final DBHelper instance =
      DBHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'samgo.db');

    _database = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nama TEXT NOT NULL,
            email TEXT NOT NULL COLLATE NOCASE UNIQUE,
            no_hp TEXT,
            password_hash TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            foto_profil TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE pickups (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            jenis_sampah TEXT NOT NULL,
            estimasi_berat REAL NOT NULL,
            alamat TEXT NOT NULL,
            latitude REAL,
            longitude REAL,
            foto_sampah TEXT,
            tanggal TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'Menunggu',
            FOREIGN KEY (user_id)
              REFERENCES users(id)
              ON DELETE CASCADE
          )
        ''');
      },
    );

    return _database!;
  }

  // Membuat salt acak untuk password
  String _buatSalt() {
    final random = Random.secure();

    final bytes = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    );

    return base64UrlEncode(bytes);
  }

  // Hash password
  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  // =========================
  // CREATE USER / REGISTRASI
  // =========================

  Future<int> registerUser({
    required String nama,
    required String email,
    required String password,
  }) async {
    final db = await database;

    final emailBersih = email.trim().toLowerCase();

    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [emailBersih],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Email sudah terdaftar');
    }

    final salt = _buatSalt();
    final passwordHash = _hashPassword(password, salt);

    final user = UserModel(
      nama: nama.trim(),
      email: emailBersih,
      noHp: null,
      passwordHash: passwordHash,
      passwordSalt: salt,
    );

    return await db.insert('users', user.toMap());
  }

  // =========================
  // READ USER / LOGIN
  // =========================

  Future<UserModel?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    if (result.isEmpty) return null;

    final user = UserModel.fromMap(result.first);

    final inputHash = _hashPassword(
      password,
      user.passwordSalt,
    );

    if (inputHash != user.passwordHash) {
      return null;
    }

    return user;
  }

  Future<UserModel?> getUserById(int id) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return UserModel.fromMap(result.first);
  }

  // =========================
  // UPDATE USER
  // =========================

  Future<int> updateUser(UserModel user) async {
    final db = await database;

    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // =========================
  // DELETE USER
  // =========================

  Future<int> deleteUser(int id) async {
    final db = await database;

    return await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================
  // CREATE PICKUP
  // =========================

  Future<int> insertPickup(PickupModel pickup) async {
    final db = await database;

    return await db.insert(
      'pickups',
      pickup.toMap(),
    );
  }

  // =========================
  // READ PICKUP
  // =========================

  Future<List<PickupModel>> getPickupsByUser(
    int userId,
  ) async {
    final db = await database;

    final result = await db.query(
      'pickups',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );

    return result.map((map) =>
      PickupModel.fromMap(map)
    ).toList();
  }

  // =========================
  // UPDATE PICKUP
  // =========================

  Future<int> updatePickup(PickupModel pickup) async {
    final db = await database;

    return await db.update(
      'pickups',
      pickup.toMap(),
      where: 'id = ?',
      whereArgs: [pickup.id],
    );
  }

  // =========================
  // DELETE PICKUP
  // =========================

  Future<int> deletePickup(int id) async {
    final db = await database;

    return await db.delete(
      'pickups',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
