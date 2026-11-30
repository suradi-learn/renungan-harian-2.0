import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';

void main() {
  final createdAt = DateTime(2026, 11, 30, 9, 0, 0);

  final updatedAt = DateTime(2026, 11, 30, 10, 0, 0);

  final sampleJournal = JournalEntry(
    id: 1,
    devotionalId: 708,
    title: 'Belajar Mempercayai Tuhan',
    content: 'Saya belajar untuk tetap bertumbuh dalam iman.',
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  group('US-04 JournalEntry Model', () {
    // TEST 1: Constructor dengan seluruh atribut.

    test('Constructor menyimpan seluruh atribut dengan benar', () {
      expect(sampleJournal.id, 1);

      expect(sampleJournal.devotionalId, 708);

      expect(sampleJournal.title, 'Belajar Mempercayai Tuhan');

      expect(
        sampleJournal.content,
        'Saya belajar untuk tetap bertumbuh dalam iman.',
      );

      expect(sampleJournal.createdAt, createdAt);

      expect(sampleJournal.updatedAt, updatedAt);
    });

    // TEST 2: Jurnal baru belum memiliki ID.

    test('Constructor mendukung jurnal baru tanpa ID', () {
      final journal = JournalEntry(
        devotionalId: 708,
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
        createdAt: createdAt,
        updatedAt: createdAt,
      );

      expect(journal.id, isNull);

      expect(journal.devotionalId, 708);

      expect(journal.title, 'Refleksi Baru');
    });

    // TEST 3: Jurnal tanpa hubungan dengan renungan.

    test('Constructor mendukung devotionalId bernilai null', () {
      final journal = JournalEntry(
        title: 'Refleksi Pribadi',
        content: 'Catatan refleksi pribadi.',
        createdAt: createdAt,
        updatedAt: createdAt,
      );

      expect(journal.devotionalId, isNull);

      expect(journal.toMap()['devotional_id'], isNull);
    });

    // TEST 4: Konversi Model menjadi Map.

    test('toMap menghasilkan struktur data SQLite yang benar', () {
      final map = sampleJournal.toMap();

      expect(map.length, 6);

      expect(map['id'], 1);

      expect(map['devotional_id'], 708);

      expect(map['title'], 'Belajar Mempercayai Tuhan');

      expect(map['content'], 'Saya belajar untuk tetap bertumbuh dalam iman.');

      expect(map['created_at'], createdAt.toIso8601String());

      expect(map['updated_at'], updatedAt.toIso8601String());
    });

    // TEST 5: Konversi Map menjadi Model.

    test('fromMap membentuk JournalEntry dengan benar', () {
      final map = <String, dynamic>{
        'id': 2,
        'devotional_id': 709,
        'title': 'Refleksi Pengujian',
        'content': 'Isi refleksi untuk pengujian.',
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

      final journal = JournalEntry.fromMap(map);

      expect(journal.id, 2);

      expect(journal.devotionalId, 709);

      expect(journal.title, 'Refleksi Pengujian');

      expect(journal.content, 'Isi refleksi untuk pengujian.');

      expect(journal.createdAt, createdAt);

      expect(journal.updatedAt, updatedAt);
    });

    // TEST 6: Map dengan ID bernilai null.

    test('fromMap mendukung ID bernilai null', () {
      final map = <String, dynamic>{
        'id': null,
        'devotional_id': null,
        'title': 'Refleksi Baru',
        'content': 'Isi refleksi baru.',
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

      final journal = JournalEntry.fromMap(map);

      expect(journal.id, isNull);

      expect(journal.devotionalId, isNull);

      expect(journal.title, 'Refleksi Baru');
    });

    // TEST 7: Ketepatan konversi DateTime.

    test('Konversi DateTime mempertahankan waktu secara tepat', () {
      final timestamp = DateTime(2026, 11, 30, 9, 30, 45, 123, 456);

      final journal = JournalEntry(
        title: 'Pengujian Timestamp',
        content: 'Memastikan ketepatan waktu.',
        createdAt: timestamp,
        updatedAt: timestamp,
      );

      final restoredJournal = JournalEntry.fromMap(journal.toMap());

      expect(restoredJournal.createdAt, timestamp);

      expect(restoredJournal.updatedAt, timestamp);
    });

    // TEST 8: Round-trip conversion.

    test('Round-trip conversion mempertahankan seluruh data', () {
      final restoredJournal = JournalEntry.fromMap(sampleJournal.toMap());

      expect(restoredJournal.toMap(), equals(sampleJournal.toMap()));
    });
  });
}
