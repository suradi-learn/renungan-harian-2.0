import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/bible_reading_progress.dart';

class BibleReadingProgressService {
  static const String databaseName = 'bible_reading_progress.db';
  static const String tableName = 'reading_progress';

  final String? databasePath;

  Database? _database;
  Future<Database>? _openingDatabase;

  BibleReadingProgressService({this.databasePath});

  // Mendapatkan koneksi database.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    final opening = _openingDatabase ??= _initializeDatabase();

    try {
      _database = await opening;
      return _database!;
    } finally {
      if (identical(_openingDatabase, opening)) {
        _openingDatabase = null;
      }
    }
  }

  // Membuat atau membuka database SQLite.
  Future<Database> _initializeDatabase() async {
    final path = databasePath ?? join(await getDatabasesPath(), databaseName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableName (
            day INTEGER PRIMARY KEY
              CHECK(day BETWEEN 1 AND 365),

            is_completed INTEGER NOT NULL DEFAULT 0
              CHECK(is_completed IN (0, 1)),

            completed_at TEXT,

            CHECK(
              (is_completed = 1 AND completed_at IS NOT NULL)
              OR
              (is_completed = 0 AND completed_at IS NULL)
            )
          )
        ''');
      },
    );
  }

  // Memastikan nomor hari berada dalam rentang yang valid.
  void _validateDay(int day) {
    if (day < 1 || day > 365) {
      throw RangeError.range(day, 1, 365, 'day');
    }
  }

  // Menandai bacaan harian sebagai selesai.
  Future<void> markCompleted(int day) async {
    _validateDay(day);

    final db = await database;

    final progress = BibleReadingProgress(
      day: day,
      isCompleted: true,
      completedAt: DateTime.now(),
    );

    await db.transaction((txn) async {
      final existing = await txn.query(
        tableName,
        where: 'day = ?',
        whereArgs: [day],
        limit: 1,
      );

      // Mempertahankan waktu penyelesaian yang sudah tersimpan.
      if (existing.isNotEmpty && existing.first['is_completed'] == 1) {
        return;
      }

      await txn.insert(
        tableName,
        progress.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  // Membatalkan status penyelesaian bacaan.
  Future<void> markIncomplete(int day) async {
    _validateDay(day);

    final db = await database;

    await db.delete(tableName, where: 'day = ?', whereArgs: [day]);
  }

  // Membaca status penyelesaian berdasarkan nomor hari.
  Future<BibleReadingProgress> getProgressByDay(int day) async {
    _validateDay(day);

    final db = await database;

    final results = await db.query(
      tableName,
      where: 'day = ?',
      whereArgs: [day],
      limit: 1,
    );

    if (results.isEmpty) {
      return BibleReadingProgress(day: day, isCompleted: false);
    }

    return BibleReadingProgress.fromMap(results.first);
  }

  // Memeriksa apakah bacaan harian telah selesai.
  Future<bool> isCompleted(int day) async {
    final progress = await getProgressByDay(day);

    return progress.isCompleted;
  }

  // Mendapatkan seluruh nomor hari yang telah selesai.
  Future<Set<int>> getCompletedDays() async {
    final db = await database;

    final results = await db.query(
      tableName,
      columns: ['day'],
      where: 'is_completed = ?',
      whereArgs: [1],
      orderBy: 'day ASC',
    );

    return Set<int>.unmodifiable(results.map((row) => row['day'] as int));
  }

  // Menghapus seluruh status penyelesaian bacaan Alkitab.
  Future<void> resetAllProgress() async {
    final db = await database;

    await db.delete(tableName);
  }

  // Menutup koneksi database.
  Future<void> closeDatabase() async {
    final opening = _openingDatabase;

    if (opening != null) {
      await opening;
    }

    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }

    _database = null;
  }
}
