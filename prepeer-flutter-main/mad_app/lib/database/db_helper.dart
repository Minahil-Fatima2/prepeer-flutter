import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppUser {
  final int id;
  final String name;
  final String email;
  final String role; // 'student' or 'admin' (mentor is a mode, not a role)
  final bool isVerified;
  final String dept;
  final String semester;
  final String roll;
  final String lastMode; // 'student' | 'mentor'
  final String mentorStatus; // 'none' | 'pending' | 'approved' | 'rejected'
  final int openIn; // 0 last used, 1 student, 2 mentor

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isVerified,
    this.dept = '',
    this.semester = '',
    this.roll = '',
    this.lastMode = 'student',
    this.mentorStatus = 'none',
    this.openIn = 0,
  });

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
    id: m['id'] as int,
    name: m['name'] as String,
    email: m['email'] as String,
    role: m['role'] as String,
    isVerified: (m['is_verified'] as int) == 1,
    dept: (m['dept'] as String?) ?? '',
    semester: (m['semester'] as String?) ?? '',
    roll: (m['roll'] as String?) ?? '',
    lastMode: (m['last_mode'] as String?) ?? 'student',
    mentorStatus: (m['mentor_status'] as String?) ?? 'none',
    openIn: (m['open_in'] as int?) ?? 0,
  );
}

enum LoginStatus { success, noAccount, wrongPassword, wrongRole, notVerified }

class LoginResult {
  final LoginStatus status;
  final AppUser? user;
  const LoginResult(this.status, [this.user]);
}

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  Database? _db;
  Future<Database>? _opening;

  // Opens the database only once, even if two calls happen together.
  Future<Database> get _database async {
    if (_db != null) return _db!;
    _opening ??= _open();
    try {
      _db = await _opening!;
    } finally {
      _opening = null;
    }
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = join(dir, 'prepeer.db');
    debugPrint('PrePeer DB path: $path');
    return openDatabase(
      path,
      version: 2,
      onOpen: (db) async => _seedAdmin(db),
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          await db.execute("ALTER TABLE users ADD COLUMN dept TEXT NOT NULL DEFAULT ''");
          await db.execute("ALTER TABLE users ADD COLUMN semester TEXT NOT NULL DEFAULT ''");
          await db.execute("ALTER TABLE users ADD COLUMN roll TEXT NOT NULL DEFAULT ''");
          await db.execute("ALTER TABLE users ADD COLUMN last_mode TEXT NOT NULL DEFAULT 'student'");
          await db.execute("ALTER TABLE users ADD COLUMN mentor_status TEXT NOT NULL DEFAULT 'none'");
          await db.execute('ALTER TABLE users ADD COLUMN open_in INTEGER NOT NULL DEFAULT 0');
          await db.execute("UPDATE users SET mentor_status = 'approved', last_mode = 'mentor' WHERE role = 'mentor'");
          await db.execute("UPDATE users SET role = 'student' WHERE role = 'mentor'");
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            role TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            salt TEXT NOT NULL,
            is_verified INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            dept TEXT NOT NULL DEFAULT '',
            semester TEXT NOT NULL DEFAULT '',
            roll TEXT NOT NULL DEFAULT '',
            last_mode TEXT NOT NULL DEFAULT 'student',
            mentor_status TEXT NOT NULL DEFAULT 'none',
            open_in INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            user_id INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // ---------- demo admin ----------
  /// Demo admin account for testing. Admins cannot sign up in the app. When
  /// Firebase is connected, create admin accounts there and delete this.
  static const adminEmail = 'admin@prepeer.app';
  static const adminPassword = 'Admin@1234';

  Future<void> _seedAdmin(Database db) async {
    final rows = await db.query('users',
        columns: ['id'], where: 'email = ?', whereArgs: [adminEmail], limit: 1);
    if (rows.isNotEmpty) return;
    final salt = _newSalt();
    await db.insert('users', {
      'name': 'PrePeer Admin',
      'email': adminEmail,
      'role': 'admin',
      'password_hash': _hash(adminPassword, salt),
      'salt': salt,
      'is_verified': 1,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---------- helpers ----------
  String _normalize(String email) => email.trim().toLowerCase();

  String _newSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt$password')).toString();

  // ---------- sign up ----------
  Future<bool> emailExists(String email) async {
    final db = await _database;
    final rows = await db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [_normalize(email)],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> registerUser({
    required String name,
    required String email,
    required String password,
    required String role, // 'student' or 'mentor' (chosen on "Start as")
    String dept = '',
    String semester = '',
    String roll = '',
  }) async {
    final db = await _database;
    final salt = _newSalt();
    await db.insert('users', {
      'name': name.trim(),
      'email': _normalize(email),
      'role': 'student',
      'password_hash': _hash(password, salt),
      'salt': salt,
      'is_verified': 0,
      'created_at': DateTime.now().toIso8601String(),
      'dept': dept,
      'semester': semester,
      'roll': roll,
      'mentor_status': role == 'mentor' ? 'pending' : 'none',
    });
  }

  // ---------- verify ----------
  /// Returns how many accounts were updated (0 = account not found).
  Future<int> markVerified(String email) async {
    final db = await _database;
    return db.update(
      'users',
      {'is_verified': 1},
      where: 'email = ?',
      whereArgs: [_normalize(email)],
    );
  }

  // ---------- login ----------
  Future<LoginResult> login({
    required String email,
    required String password,
    String? role, // no longer used: one account, two modes
  }) async {
    final db = await _database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [_normalize(email)],
      limit: 1,
    );
    if (rows.isEmpty) return const LoginResult(LoginStatus.noAccount);

    final row = rows.first;
    final salt = row['salt'] as String;
    if (_hash(password, salt) != row['password_hash']) {
      return const LoginResult(LoginStatus.wrongPassword);
    }

    final user = AppUser.fromMap(row);
    if (!user.isVerified) return LoginResult(LoginStatus.notVerified, user);

    await saveSession(user.id);
    return LoginResult(LoginStatus.success, user);
  }

  // ---------- session (for auto-login later) ----------
  Future<void> saveSession(int userId) async {
    final db = await _database;
    await db.insert(
      'session',
      {'id': 1, 'user_id': userId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<AppUser?> getSessionUser() async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT u.* FROM users u JOIN session s ON s.user_id = u.id '
          'WHERE s.id = 1 LIMIT 1',
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<void> clearSession() async {
    final db = await _database;
    await db.delete('session');
  }

  // ---------- account settings ----------
  /// Changes the password after checking the current one. Returns false when
  /// the current password is wrong.
  Future<bool> changePassword({
    required int userId,
    required String current,
    required String next,
  }) async {
    final db = await _database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return false;
    final salt = rows.first['salt'] as String;
    if (_hash(current, salt) != rows.first['password_hash']) return false;
    final newSalt = _newSalt();
    await db.update(
      'users',
      {'password_hash': _hash(next, newSalt), 'salt': newSalt},
      where: 'id = ?',
      whereArgs: [userId],
    );
    return true;
  }

  /// Deletes the account and the saved session.
  Future<void> deleteUser(int userId) async {
    final db = await _database;
    await db.delete('session', where: 'user_id = ?', whereArgs: [userId]);
    await db.delete('users', where: 'id = ?', whereArgs: [userId]);
  }

  // ---------- profile, mode, reset ----------
  Future<AppUser?> getUser(int id) async {
    final db = await _database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser?> getUserByEmail(String email) async {
    final db = await _database;
    final rows = await db.query('users',
        where: 'email = ?', whereArgs: [_normalize(email)], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<void> updateProfile({
    required int userId,
    required String name,
    required String dept,
    required String semester,
  }) async {
    final db = await _database;
    await db.update('users', {'name': name.trim(), 'dept': dept, 'semester': semester},
        where: 'id = ?', whereArgs: [userId]);
  }

  Future<void> setLastMode(int userId, String mode) async {
    final db = await _database;
    await db.update('users', {'last_mode': mode}, where: 'id = ?', whereArgs: [userId]);
  }

  Future<void> setMentorStatus(int userId, String status) async {
    final db = await _database;
    await db.update('users', {'mentor_status': status}, where: 'id = ?', whereArgs: [userId]);
  }

  Future<void> setOpenIn(int userId, int value) async {
    final db = await _database;
    await db.update('users', {'open_in': value}, where: 'id = ?', whereArgs: [userId]);
  }

  /// Forgot-password flow. Returns false if no account has this email.
  Future<bool> resetPassword({required String email, required String newPassword}) async {
    final db = await _database;
    final salt = _newSalt();
    final n = await db.update(
      'users',
      {'password_hash': _hash(newPassword, salt), 'salt': salt},
      where: 'email = ?',
      whereArgs: [_normalize(email)],
    );
    return n > 0;
  }

  // ---------- developer check (remove before the expo) ----------
  Future<String> debugDump() async {
    final db = await _database;
    final rows = await db.query('users', columns: ['email', 'is_verified']);
    final list = rows
        .map((r) => '${r['email']} (verified=${r['is_verified']})')
        .join('\n');
    return 'Users saved: ${rows.length}\n$list';
  }
}