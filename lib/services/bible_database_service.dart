import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/models/bible_book_names.dart';

class BibleDatabaseService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    _database = await _initializeDatabase();
    return _database!;
  }

  static Future<Database> _initializeDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(databasePath, 'alkitab_ayt.db');

    if (!await databaseExists(path)) {
      final data = await rootBundle.load('assets/database/alkitab_ayt.db');

      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      await Directory(dirname(path)).create(recursive: true);

      await File(path).writeAsBytes(bytes, flush: true);
    }

    return openDatabase(path, readOnly: true);
  }

  static Future<List<Map<String, Object?>>> getVerses({
    required int book,
    required int chapter,
  }) async {
    final db = await database;

    return db.query(
      'bible_verses',
      where: 'book = ? AND chapter = ?',
      whereArgs: [book, chapter],
      orderBy: 'verse ASC',
    );
  }

  static Future<List<BibleBook>> getBooks() async {
    final db = await database;

    final results = await db.rawQuery('''
    SELECT
      book,
      abbr,
      COUNT(DISTINCT chapter) AS total_chapters
    FROM bible_verses
    GROUP BY book, abbr
    ORDER BY book ASC
  ''');

    return results.map((row) {
      final bookId = row['book'] as int;

      return BibleBook.fromMap(row, name: BibleBookNames.getName(bookId));
    }).toList();
  }

  static Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
