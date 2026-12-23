import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/devotional.dart';

class FavoriteService {
  static const String databaseName = 'renungan_favorit.db';
  static const String tableName = 'favorites';

  final String? databasePath;

  Database? _database;
  Future<Database>? _openingDatabase;

  FavoriteService({this.databasePath});

  // Mendapatkan koneksi database favorit.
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

  // Membuat atau membuka database favorit.
  Future<Database> _initializeDatabase() async {
    final path = databasePath ?? join(await getDatabasesPath(), databaseName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableName (
            devotional_id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            verse_reference TEXT NOT NULL,
            verse_text TEXT NOT NULL,
            content TEXT NOT NULL,
            closing TEXT NOT NULL,
            month INTEGER NOT NULL,
            day INTEGER NOT NULL,
            saved_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // Menyimpan renungan ke dalam daftar favorit.
  Future<void> saveFavorite(Devotional devotional) async {
    final db = await database;

    await db.insert(tableName, {
      'devotional_id': devotional.id,
      'title': devotional.title,
      'verse_reference': devotional.verseReference,
      'verse_text': devotional.verseText,
      'content': devotional.content,
      'closing': devotional.closing,
      'month': devotional.month,
      'day': devotional.day,
      'saved_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // Memeriksa status favorit berdasarkan ID renungan.
  Future<bool> isFavorite(int devotionalId) async {
    final db = await database;

    final result = await db.query(
      tableName,
      columns: ['devotional_id'],
      where: 'devotional_id = ?',
      whereArgs: [devotionalId],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  // Menghapus renungan dari daftar favorit.
  Future<void> removeFavorite(int devotionalId) async {
    final db = await database;

    await db.delete(
      tableName,
      where: 'devotional_id = ?',
      whereArgs: [devotionalId],
    );
  }

  // Membaca seluruh renungan favorit.
  Future<List<Devotional>> getFavorites() async {
    final db = await database;

    final results = await db.query(tableName, orderBy: 'saved_at DESC');

    return List<Devotional>.unmodifiable(
      results.map(
        (row) => Devotional(
          id: row['devotional_id'] as int,
          title: row['title'] as String,
          verseReference: row['verse_reference'] as String,
          verseText: row['verse_text'] as String,
          content: row['content'] as String,
          closing: row['closing'] as String,
          month: row['month'] as int,
          day: row['day'] as int,
        ),
      ),
    );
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
