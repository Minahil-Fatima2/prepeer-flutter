import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Local (on-phone) copy of the signed-in user's profile, stored with sqflite.
///
/// Firebase Auth keeps the login token itself. This keeps the profile next to
/// it so the app can still open the dashboard when the phone is offline, and
/// it is wiped on logout. It never stores the password.
class LocalProfile {
  LocalProfile._();
  static final LocalProfile instance = LocalProfile._();

  Database? _db;

  Future<Database?> _open() async {
    if (kIsWeb) return null; // sqflite does not run in the browser
    if (_db != null) return _db;
    final path = join(await getDatabasesPath(), 'prepeer_session.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE profile (id INTEGER PRIMARY KEY CHECK (id = 1), '
        'json TEXT NOT NULL, saved_at TEXT NOT NULL)',
      ),
    );
    return _db;
  }

  /// Saves (replaces) the profile of the signed-in user.
  Future<void> save(Map<String, dynamic> profile) async {
    try {
      final db = await _open();
      await db?.insert(
        'profile',
        {
          'id': 1,
          'json': jsonEncode(profile),
          'saved_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('LocalProfile.save skipped: $e');
    }
  }

  /// The saved profile, or null when nobody is stored.
  Future<Map<String, dynamic>?> load() async {
    try {
      final db = await _open();
      final rows = await db?.query('profile', where: 'id = 1', limit: 1);
      if (rows == null || rows.isEmpty) return null;
      return jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('LocalProfile.load skipped: $e');
      return null;
    }
  }

  /// Removes the stored profile (logout, delete account).
  Future<void> clear() async {
    try {
      final db = await _open();
      await db?.delete('profile');
    } catch (e) {
      debugPrint('LocalProfile.clear skipped: $e');
    }
  }
}
