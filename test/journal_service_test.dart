import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/services/journal_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late JournalService service;
  late String databasePath;

  final createdAt = DateTime(2026, 11, 30, 9, 0);

  // Membuat data jurnal untuk pengujian.
  JournalEntry createJournal({
    int? id,
    int? devotionalId = 708,
    String title = 'Refleksi Pengujian',
    String content = 'Saya belajar untuk bertumbuh dalam iman.',
    DateTime? date,
    DateTime? updatedAt,
  }) {
    final timestamp = date ?? createdAt;

    return JournalEntry(
      id: id,
      devotionalId: devotionalId,
      title: title,
      content: content,
      createdAt: timestamp,
      updatedAt: updatedAt ?? timestamp,
    );
  }

  // Inisialisasi SQLite FFI.
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // Membuat database baru sebelum setiap test.
  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('us04_journal_test_');

    databasePath = p.join(tempDirectory.path, 'journal_test.db');

    service = JournalService(databasePath: databasePath);
  });

  // Membersihkan database setelah setiap test.
  tearDown(() async {
    await service.closeDatabase();

    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('US-04 JournalService SQLite', () {
    // TEST 1: Database initialization.
    test('Database berhasil dibuka', () async {
      final db = await service.database;

      expect(db.isOpen, isTrue);

      expect(await File(databasePath).exists(), isTrue);
    });

    // TEST 2: Database schema.
    test('Struktur tabel journals sesuai rancangan', () async {
      final db = await service.database;

      final columns = await db.rawQuery('PRAGMA table_info(journals)');

      final columnNames = columns.map((column) => column['name']).toList();

      expect(
        columnNames,
        equals([
          'id',
          'devotional_id',
          'title',
          'content',
          'created_at',
          'updated_at',
        ]),
      );

      final idColumn = columns.firstWhere((column) => column['name'] == 'id');

      expect(idColumn['type'], 'INTEGER');

      expect(idColumn['pk'], 1);

      for (final name in ['title', 'content', 'created_at', 'updated_at']) {
        final column = columns.firstWhere((column) => column['name'] == name);

        expect(column['type'], 'TEXT');

        expect(column['notnull'], 1);
      }

      final devotionalColumn = columns.firstWhere(
        (column) => column['name'] == 'devotional_id',
      );

      expect(devotionalColumn['type'], 'INTEGER');

      expect(devotionalColumn['notnull'], 0);
    });

    // TEST 3: Empty database.
    test('Database baru tidak memiliki jurnal', () async {
      final journals = await service.getJournals();

      expect(journals, isEmpty);
    });

    // TEST 4: Create.
    test('Jurnal baru berhasil disimpan', () async {
      final journal = createJournal();

      final id = await service.saveJournal(journal);

      expect(id, greaterThan(0));

      final journals = await service.getJournals();

      expect(journals.length, 1);

      expect(journals.first.id, id);
    });

    // TEST 5: Data integrity.
    test('Seluruh atribut tersimpan dengan benar', () async {
      final journal = createJournal();

      final id = await service.saveJournal(journal);

      final savedJournal = await service.getJournalById(id);

      expect(savedJournal, isNotNull);

      expect(savedJournal!.id, id);

      expect(savedJournal.devotionalId, journal.devotionalId);

      expect(savedJournal.title, journal.title);

      expect(savedJournal.content, journal.content);

      expect(savedJournal.createdAt, journal.createdAt);

      expect(savedJournal.updatedAt, journal.updatedAt);
    });

    // TEST 6: Unique primary key.
    test('Beberapa jurnal memperoleh ID berbeda', () async {
      final firstId = await service.saveJournal(
        createJournal(title: 'Refleksi Pertama'),
      );

      final secondId = await service.saveJournal(
        createJournal(title: 'Refleksi Kedua'),
      );

      expect(firstId, greaterThan(0));

      expect(secondId, greaterThan(firstId));

      final journals = await service.getJournals();

      expect(journals.length, 2);
    });

    // TEST 7: Nullable devotionalId.
    test('Jurnal tanpa devotionalId dapat disimpan', () async {
      final id = await service.saveJournal(createJournal(devotionalId: null));

      final journal = await service.getJournalById(id);

      expect(journal, isNotNull);

      expect(journal!.devotionalId, isNull);
    });

    // TEST 8: One-to-many relationship.
    test('Beberapa jurnal dengan devotionalId sama dapat disimpan', () async {
      await service.saveJournal(
        createJournal(devotionalId: 708, title: 'Refleksi Pertama'),
      );

      await service.saveJournal(
        createJournal(devotionalId: 708, title: 'Refleksi Kedua'),
      );

      final journals = await service.getJournals();

      expect(journals.length, 2);

      expect(journals.every((journal) => journal.devotionalId == 708), isTrue);
    });

    // TEST 9: Descending order.
    test('Daftar jurnal diurutkan dari terbaru', () async {
      await service.saveJournal(
        createJournal(title: 'Refleksi Lama', date: DateTime(2026, 11, 28)),
      );

      await service.saveJournal(
        createJournal(title: 'Refleksi Terbaru', date: DateTime(2026, 11, 30)),
      );

      await service.saveJournal(
        createJournal(title: 'Refleksi Tengah', date: DateTime(2026, 11, 29)),
      );

      final journals = await service.getJournals();

      expect(
        journals.map((journal) => journal.title).toList(),
        equals(['Refleksi Terbaru', 'Refleksi Tengah', 'Refleksi Lama']),
      );
    });

    // TEST 10: Read by ID.
    test('Jurnal dapat dibaca berdasarkan ID', () async {
      await service.saveJournal(createJournal(title: 'Refleksi Pertama'));

      final secondId = await service.saveJournal(
        createJournal(title: 'Refleksi Kedua'),
      );

      final journal = await service.getJournalById(secondId);

      expect(journal, isNotNull);

      expect(journal!.id, secondId);

      expect(journal.title, 'Refleksi Kedua');
    });

    // TEST 11: Unknown ID.
    test('ID yang tidak ditemukan menghasilkan null', () async {
      final journal = await service.getJournalById(999999);

      expect(journal, isNull);
    });

    // TEST 12: Update.
    test('Judul dan isi jurnal dapat diperbarui', () async {
      final id = await service.saveJournal(createJournal());

      final affectedRows = await service.updateJournal(
        createJournal(
          id: id,
          title: 'Judul Diperbarui',
          content: 'Isi refleksi telah diperbarui.',
        ),
      );

      expect(affectedRows, 1);

      final journal = await service.getJournalById(id);

      expect(journal, isNotNull);

      expect(journal!.title, 'Judul Diperbarui');

      expect(journal.content, 'Isi refleksi telah diperbarui.');

      expect(journal.devotionalId, 708);
    });

    // TEST 13: Timestamp integrity.
    test('createdAt dipertahankan dan updatedAt diperbarui', () async {
      final originalDate = DateTime(2020, 1, 1);

      final id = await service.saveJournal(createJournal(date: originalDate));

      final beforeUpdate = DateTime.now();

      final affectedRows = await service.updateJournal(
        createJournal(
          id: id,
          title: 'Refleksi Diperbarui',
          date: DateTime(2021, 1, 1),
        ),
      );

      final afterUpdate = DateTime.now();

      expect(affectedRows, 1);

      final journal = await service.getJournalById(id);

      expect(journal, isNotNull);

      expect(journal!.createdAt, originalDate);

      expect(journal.updatedAt.isBefore(beforeUpdate), isFalse);

      expect(journal.updatedAt.isAfter(afterUpdate), isFalse);
    });

    // TEST 14: Update unknown ID.
    test('Update ID yang tidak ditemukan menghasilkan 0', () async {
      final affectedRows = await service.updateJournal(
        createJournal(id: 999999),
      );

      expect(affectedRows, 0);
    });

    // TEST 15: Update without ID.
    test('Update tanpa ID ditolak', () async {
      await expectLater(
        service.updateJournal(createJournal()),
        throwsA(isA<ArgumentError>()),
      );
    });

    // TEST 16: Empty title validation.
    test('Judul kosong ditolak', () async {
      await expectLater(
        service.saveJournal(createJournal(title: '   ')),
        throwsA(isA<ArgumentError>()),
      );

      final journals = await service.getJournals();

      expect(journals, isEmpty);
    });

    // TEST 17: Empty content validation.
    test('Isi refleksi kosong ditolak', () async {
      await expectLater(
        service.saveJournal(createJournal(content: '   ')),
        throwsA(isA<ArgumentError>()),
      );

      final journals = await service.getJournals();

      expect(journals, isEmpty);
    });

    // TEST 18: Delete.
    test('Jurnal berhasil dihapus', () async {
      final id = await service.saveJournal(createJournal());

      final affectedRows = await service.deleteJournal(id);

      expect(affectedRows, 1);

      expect(await service.getJournalById(id), isNull);

      expect(await service.getJournals(), isEmpty);
    });

    // TEST 19: Delete unknown ID.
    test('Penghapusan ID yang tidak ditemukan menghasilkan 0', () async {
      final affectedRows = await service.deleteJournal(999999);

      expect(affectedRows, 0);
    });

    // TEST 20: Database persistence.
    test(
      'Data tetap tersedia setelah database ditutup dan dibuka kembali',
      () async {
        final id = await service.saveJournal(
          createJournal(
            title: 'Pengujian Persistensi',
            content: 'Data harus tetap tersimpan.',
          ),
        );

        await service.closeDatabase();

        // Membuat instance Service baru dengan database yang sama.
        service = JournalService(databasePath: databasePath);

        final journal = await service.getJournalById(id);

        expect(journal, isNotNull);

        expect(journal!.id, id);

        expect(journal.title, 'Pengujian Persistensi');

        expect(journal.content, 'Data harus tetap tersimpan.');

        expect(journal.devotionalId, 708);
      },
    );
  });
}
