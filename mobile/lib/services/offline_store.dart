import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class OfflineStore {
  Database? _db;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'bahola_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE offline_scans (
            id TEXT PRIMARY KEY,
            exam_id INTEGER NOT NULL,
            student_id INTEGER,
            roll_number TEXT,
            payload TEXT NOT NULL,
            image_path TEXT,
            synced INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> saveScan({
    required String id,
    required int examId,
    required Map<String, dynamic> payload,
    String? imagePath,
    int? studentId,
    String? rollNumber,
  }) async {
    await _db!.insert(
      'offline_scans',
      {
        'id': id,
        'exam_id': examId,
        'student_id': studentId,
        'roll_number': rollNumber,
        'payload': jsonEncode(payload),
        'image_path': imagePath,
        'synced': 0,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> unsyncedPayloads() async {
    final rows = await _db!
        .query('offline_scans', where: 'synced = 0', orderBy: 'created_at ASC');
    return rows
        .map((row) =>
            jsonDecode(row['payload'] as String) as Map<String, dynamic>)
        .toList();
  }

  Future<int> unsyncedCount() async {
    final rows = await _db!.rawQuery(
        'SELECT COUNT(*) AS count FROM offline_scans WHERE synced = 0');
    return (rows.first['count'] as int?) ?? 0;
  }

  Future<void> markSynced(Iterable<String> ids) async {
    for (final id in ids) {
      await _db!.update('offline_scans', {'synced': 1},
          where: 'id = ?', whereArgs: [id]);
    }
  }
}
