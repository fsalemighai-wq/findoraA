import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/car_position.dart';

/// Local SQLite persistence. Works fully offline.
///
/// Tables:
///  - kv(key, value): settings, calibration (stride), profile, session JSON
///  - car(id=1, map_id, slot_code, x, y, saved_at): saved car position (P0)
class StorageService {
  StorageService._(this._db);
  final Database _db;

  static const keyStride = 'stride_m';
  static const keyMapId = 'map_id';
  static const keyUserName = 'user_name';
  static const keyIntroSeen = 'intro_seen';
  static const keySession = 'pdr_session';

  /// Opens (and migrates) the database. [factory]/[path] can be overridden in
  /// tests (e.g. sqflite_common_ffi with an in-memory path).
  static Future<StorageService> open(
      {DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'findora.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) async {
          await db.execute(
              'CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          await db.execute('CREATE TABLE car ('
              'id INTEGER PRIMARY KEY CHECK (id = 1), '
              'map_id TEXT NOT NULL, slot_code TEXT NOT NULL, '
              'x REAL NOT NULL, y REAL NOT NULL, saved_at INTEGER NOT NULL)');
        },
      ),
    );
    return StorageService._(db);
  }

  Future<void> close() => _db.close();

  // ---- car position ----
  Future<void> saveCar(CarPosition c) async {
    await _db.insert('car', c.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<CarPosition?> loadCar() async {
    final rows = await _db.query('car', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    return CarPosition.fromMap(rows.first);
  }

  Future<void> clearCar() async {
    await _db.delete('car');
  }

  // ---- key/value ----
  Future<void> setString(String key, String value) async {
    await _db.insert('kv', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getString(String key) async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> remove(String key) async {
    await _db.delete('kv', where: 'key = ?', whereArgs: [key]);
  }

  // ---- calibration ----
  Future<void> saveStride(double v) => setString(keyStride, v.toString());

  Future<double> loadStride({double fallback = 0.75}) async {
    final s = await getString(keyStride);
    final v = s == null ? null : double.tryParse(s);
    if (v == null || v < 0.3 || v > 1.3) return fallback;
    return v;
  }

  // ---- PDR session ----
  Future<void> saveSession(PdrSession s) =>
      setString(keySession, jsonEncode(s.toJson()));

  Future<PdrSession?> loadSession() async {
    final s = await getString(keySession);
    if (s == null) return null;
    try {
      return PdrSession.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      await remove(keySession);
      return null;
    }
  }

  Future<void> clearSession() => remove(keySession);

  /// Deletes everything (car, calibration, profile, session).
  Future<void> wipeAll() async {
    await _db.delete('car');
    await _db.delete('kv');
  }
}
