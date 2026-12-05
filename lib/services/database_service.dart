import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/vitals_models.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'cardioptt.db');

    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          )
        ''');
        await db.execute('''
          CREATE TABLE calibration_points (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            ptt_ms REAL NOT NULL,
            systolic REAL NOT NULL,
            diastolic REAL NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE calibrations (
            user_id INTEGER PRIMARY KEY,
            sys_a REAL NOT NULL,
            sys_b REAL NOT NULL,
            dia_a REAL NOT NULL,
            dia_b REAL NOT NULL,
            sys_r2 REAL NOT NULL,
            dia_r2 REAL NOT NULL,
            point_count INTEGER NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            user_name TEXT NOT NULL,
            timestamp TEXT NOT NULL,
            hr_bpm REAL,
            spo2_percent REAL,
            ptt_ms REAL,
            hrv_rmssd_ms REAL,
            systolic_mmhg REAL,
            diastolic_mmhg REAL
          )
        ''');
        await db.insert('users', {'name': 'Default User'});
      },
    );
    return _db!;
  }

  Future<List<UserProfile>> getUsers() async {
    final db = await database;
    final rows = await db.query('users', orderBy: 'id ASC');
    return rows.map(UserProfile.fromMap).toList();
  }

  Future<UserProfile> createUser(String name) async {
    final db = await database;
    final id = await db.insert('users', {'name': name.trim()});
    return UserProfile(id: id, name: name.trim());
  }

  Future<List<CalibrationPoint>> getCalibrationPoints(int userId) async {
    final db = await database;
    final rows = await db.query(
      'calibration_points',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );
    return rows.map(CalibrationPoint.fromMap).toList();
  }

  Future<void> addCalibrationPoint(CalibrationPoint point) async {
    final db = await database;
    await db.insert('calibration_points', point.toMap());
  }

  Future<void> deleteCalibrationPoint(int id) async {
    final db = await database;
    await db.delete('calibration_points', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearCalibrationForUser(int userId) async {
    final db = await database;
    await db.delete('calibration_points', where: 'user_id = ?', whereArgs: [userId]);
    await db.delete('calibrations', where: 'user_id = ?', whereArgs: [userId]);
  }

  Future<CalibrationParams?> getCalibration(int userId) async {
    final db = await database;
    final rows = await db.query(
      'calibrations',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    if (rows.isEmpty) return null;
    return CalibrationParams.fromMap(rows.first);
  }

  Future<void> saveCalibration(CalibrationParams params) async {
    final db = await database;
    await db.insert(
      'calibrations',
      params.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertSession(SessionRecord session) async {
    final db = await database;
    await db.insert('sessions', session.toMap());
  }

  Future<List<SessionRecord>> getSessions() async {
    final db = await database;
    final rows = await db.query('sessions', orderBy: 'timestamp DESC');
    return rows.map(SessionRecord.fromMap).toList();
  }

  Future<void> deleteSession(int id) async {
    final db = await database;
    await db.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }
}
