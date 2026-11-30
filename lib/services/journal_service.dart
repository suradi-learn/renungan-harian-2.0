import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/journal_entry.dart';

class JournalService {
  final String? databasePath;

  Database? _database;

  JournalService({this.databasePath});

  // Mendapatkan koneksi database.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    _database = await _initializeDatabase();

    return _database!;
  }

  // Membuat atau membuka database SQLite.
  Future<Database> _initializeDatabase() async {
    final path =
        databasePath ?? join(await getDatabasesPath(), 'renungan_jurnal.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE journals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            devotional_id INTEGER,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // Validasi data jurnal.
  void _validateJournal(JournalEntry journal) {
    if (journal.title.trim().isEmpty || journal.content.trim().isEmpty) {
      throw ArgumentError('Judul dan isi refleksi tidak boleh kosong.');
    }
  }

  // CREATE: Menyimpan jurnal refleksi baru.
  Future<int> saveJournal(JournalEntry journal) async {
    _validateJournal(journal);

    final db = await database;

    final data = journal.toMap();
    data.remove('id');

    return db.insert(
      'journals',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // READ: Membaca seluruh jurnal refleksi.
  Future<List<JournalEntry>> getJournals() async {
    final db = await database;

    final results = await db.query(
      'journals',
      orderBy: 'created_at DESC, id DESC',
    );

    return results.map((row) => JournalEntry.fromMap(row)).toList();
  }

  // READ: Membaca jurnal berdasarkan ID.
  Future<JournalEntry?> getJournalById(int id) async {
    final db = await database;

    final results = await db.query(
      'journals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) {
      return null;
    }

    return JournalEntry.fromMap(results.first);
  }

  // UPDATE: Memperbarui jurnal refleksi.
  Future<int> updateJournal(JournalEntry journal) async {
    if (journal.id == null) {
      throw ArgumentError('ID jurnal tidak boleh kosong.');
    }

    _validateJournal(journal);

    final db = await database;

    final data = journal.toMap();

    // ID dan tanggal pembuatan tidak boleh berubah.
    data.remove('id');
    data.remove('created_at');

    // Mencatat waktu perubahan terakhir.
    data['updated_at'] = DateTime.now().toIso8601String();

    return db.update(
      'journals',
      data,
      where: 'id = ?',
      whereArgs: [journal.id],
    );
  }

  // DELETE: Menghapus jurnal berdasarkan ID.
  Future<int> deleteJournal(int id) async {
    final db = await database;

    return db.delete('journals', where: 'id = ?', whereArgs: [id]);
  }

  // Menutup koneksi database.
  Future<void> closeDatabase() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }

    _database = null;
  }
}
