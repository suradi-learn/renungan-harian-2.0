import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/services/bible_reading_progress_service.dart';

void main() {
  late Directory temporaryDirectory;
  late String databasePath;
  late BibleReadingProgressService service;

  const tableName = BibleReadingProgressService.tableName;

  Iterable<int> firstDays(int count) {
    return List<int>.generate(count, (index) => index + 1);
  }

  Future<void> completeDays(Iterable<int> days) async {
    for (final day in days) {
      await service.markCompleted(day);
    }
  }

  Future<int> countRows() async {
    final db = await service.database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM $tableName',
    );

    return result.single['total'] as int;
  }

  Future<void> createDeleteFailureTrigger() async {
    final db = await service.database;

    await db.execute('''
      CREATE TRIGGER reject_progress_delete
      BEFORE DELETE ON $tableName
      WHEN OLD.day = 2
      BEGIN
        SELECT RAISE(ABORT, 'Simulated progress reset failure');
      END
    ''');
  }

  Future<void> removeDeleteFailureTrigger() async {
    final db = await service.database;

    await db.execute('DROP TRIGGER IF EXISTS reject_progress_delete');
  }

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'bible_reading_progress_reset_test_',
    );

    addTearDown(() async {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    databasePath = p.join(
      temporaryDirectory.path,
      BibleReadingProgressService.databaseName,
    );

    service = BibleReadingProgressService(databasePath: databasePath);

    addTearDown(service.closeDatabase);
  });

  // ==========================================================
  // GROUP 1: DATABASE RESET OPERATION
  // ==========================================================

  group('US-09 Database Reset Operation', () {
    test('DB-01 reset database dengan progres kosong', () async {
      expect(await service.getCompletedDays(), isEmpty);

      await service.resetAllProgress();

      expect(await service.getCompletedDays(), isEmpty);
      expect(await countRows(), 0);
    });

    test('DB-02 reset satu hari yang telah selesai', () async {
      await service.markCompleted(10);

      expect(await countRows(), 1);

      await service.resetAllProgress();

      expect(await service.isCompleted(10), isFalse);
      expect(await countRows(), 0);
    });

    test('DB-03 reset beberapa hari yang telah selesai', () async {
      await completeDays([1, 10, 31, 100, 365]);

      expect(await service.getCompletedDays(), equals({1, 10, 31, 100, 365}));

      await service.resetAllProgress();

      expect(await service.getCompletedDays(), isEmpty);
      expect(await countRows(), 0);
    });

    test('DB-04 reset seluruh 365 hari bacaan', () async {
      await completeDays(firstDays(365));

      expect(await countRows(), 365);
      expect((await service.getCompletedDays()).length, 365);

      await service.resetAllProgress();

      expect(await countRows(), 0);
      expect(await service.getCompletedDays(), isEmpty);
    });

    test('DB-05 reset berulang tetap konsisten', () async {
      await completeDays([1, 2, 3]);

      for (var index = 0; index < 3; index++) {
        await service.resetAllProgress();

        expect(await countRows(), 0);
        expect(await service.getCompletedDays(), isEmpty);
      }
    });
  });

  // ==========================================================
  // GROUP 2: DATA INTEGRITY
  // ==========================================================

  group('US-09 Database Reset Data Integrity', () {
    test('DB-06 seluruh record benar-benar terhapus', () async {
      await completeDays([1, 2, 3]);

      final db = await service.database;

      // Menambahkan record belum selesai yang valid.
      await db.insert(tableName, {
        'day': 4,
        'is_completed': 0,
        'completed_at': null,
      });

      expect(await countRows(), 4);
      expect(await service.getCompletedDays(), equals({1, 2, 3}));

      await service.resetAllProgress();

      expect(await db.query(tableName), isEmpty);
      expect(await countRows(), 0);
    });

    test('DB-07 status penyelesaian kembali false', () async {
      const days = [1, 32, 183, 260, 365];

      await completeDays(days);

      await service.resetAllProgress();

      for (final day in days) {
        final progress = await service.getProgressByDay(day);

        expect(progress.day, day);
        expect(progress.isCompleted, isFalse);
        expect(await service.isCompleted(day), isFalse);
      }
    });

    test('DB-08 timestamp penyelesaian kembali null', () async {
      await service.markCompleted(100);

      final before = await service.getProgressByDay(100);

      expect(before.completedAt, isNotNull);

      await service.resetAllProgress();

      final after = await service.getProgressByDay(100);

      expect(after.completedAt, isNull);
      expect(after.isCompleted, isFalse);
    });

    test('DB-09 kumpulan hari selesai kembali kosong', () async {
      await completeDays([5, 15, 25, 35, 45]);

      final before = await service.getCompletedDays();

      expect(before.length, 5);

      await service.resetAllProgress();

      final after = await service.getCompletedDays();

      expect(after, isEmpty);

      // Snapshot lama tidak ikut berubah.
      expect(before, equals({5, 15, 25, 35, 45}));
    });

    test('DB-10 hari pertama dan terakhir berhasil direset', () async {
      await completeDays([1, 365]);

      expect(await service.isCompleted(1), isTrue);
      expect(await service.isCompleted(365), isTrue);

      await service.resetAllProgress();

      expect(await service.isCompleted(1), isFalse);
      expect(await service.isCompleted(365), isFalse);
      expect(await countRows(), 0);
    });
  });

  // ==========================================================
  // GROUP 3: DATABASE SCHEMA PRESERVATION
  // ==========================================================

  group('US-09 Database Schema Preservation', () {
    test('DB-11 tabel tetap tersedia setelah reset', () async {
      await service.markCompleted(1);

      await service.resetAllProgress();

      final db = await service.database;

      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table' AND name = ?",
        [tableName],
      );

      expect(result.length, 1);
      expect(result.single['name'], tableName);
      expect(await File(databasePath).exists(), isTrue);
      expect(db.isOpen, isTrue);
    });

    test('DB-12 struktur kolom database tidak berubah', () async {
      final db = await service.database;

      final before = await db.rawQuery('PRAGMA table_info($tableName)');

      final schemaBefore = await db.rawQuery(
        "SELECT sql FROM sqlite_master "
        "WHERE type = 'table' AND name = ?",
        [tableName],
      );

      await service.markCompleted(1);
      await service.resetAllProgress();

      final after = await db.rawQuery('PRAGMA table_info($tableName)');

      final schemaAfter = await db.rawQuery(
        "SELECT sql FROM sqlite_master "
        "WHERE type = 'table' AND name = ?",
        [tableName],
      );

      expect(before.length, 3);

      expect(
        before.map((column) => column['name']).toList(),
        equals(['day', 'is_completed', 'completed_at']),
      );

      expect(after, equals(before));
      expect(schemaAfter, equals(schemaBefore));
    });

    test('DB-13 versi database tidak berubah', () async {
      final db = await service.database;

      final versionBefore = await db.getVersion();

      await service.markCompleted(1);
      await service.resetAllProgress();

      final versionAfter = await db.getVersion();

      expect(versionBefore, 1);
      expect(versionAfter, versionBefore);
    });

    test('DB-14 SQLite constraints tetap berlaku', () async {
      await service.markCompleted(1);
      await service.resetAllProgress();

      final db = await service.database;

      final invalidRows = <Map<String, Object?>>[
        {'day': 0, 'is_completed': 1, 'completed_at': '2026-01-01T10:00:00'},
        {'day': 366, 'is_completed': 1, 'completed_at': '2026-01-01T10:00:00'},
        {'day': 1, 'is_completed': 2, 'completed_at': null},
        {'day': 1, 'is_completed': 1, 'completed_at': null},
        {'day': 1, 'is_completed': 0, 'completed_at': '2026-01-01T10:00:00'},
      ];

      for (final row in invalidRows) {
        await expectLater(
          db.insert(tableName, row),
          throwsA(isA<DatabaseException>()),
        );
      }

      expect(await countRows(), 0);
    });

    test('DB-15 data tabel lain tidak ikut terhapus', () async {
      final db = await service.database;

      await db.execute('''
        CREATE TABLE reset_test_metadata (
          id INTEGER PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');

      await db.insert('reset_test_metadata', {
        'id': 1,
        'value': 'Data harus tetap tersedia',
      });

      final before = await db.query('reset_test_metadata');

      await completeDays([1, 2, 3]);

      await service.resetAllProgress();

      final after = await db.query('reset_test_metadata');

      expect(await countRows(), 0);
      expect(after, equals(before));
      expect(after.single['value'], 'Data harus tetap tersedia');
    });
  });

  // ==========================================================
  // GROUP 4: RECOVERY AND RELIABILITY
  // ==========================================================

  group('US-09 Database Recovery and Reliability', () {
    test('DB-16 dapat menandai bacaan selesai kembali', () async {
      await completeDays([1, 2, 3]);

      await service.resetAllProgress();

      await service.markCompleted(2);

      expect(await service.getCompletedDays(), equals({2}));
      expect(await service.isCompleted(2), isTrue);
      expect(await service.isCompleted(1), isFalse);
      expect(await service.isCompleted(3), isFalse);
      expect(await countRows(), 1);
    });

    test('DB-17 timestamp baru tersimpan setelah reset', () async {
      final db = await service.database;

      const oldTimestamp = '2000-01-01T10:00:00';

      await db.insert(tableName, {
        'day': 10,
        'is_completed': 1,
        'completed_at': oldTimestamp,
      });

      final oldProgress = await service.getProgressByDay(10);

      expect(oldProgress.completedAt, DateTime.parse(oldTimestamp));

      await service.resetAllProgress();

      final before = DateTime.now();

      await service.markCompleted(10);

      final after = DateTime.now();

      final newProgress = await service.getProgressByDay(10);

      expect(newProgress.isCompleted, isTrue);
      expect(newProgress.completedAt, isNotNull);

      expect(newProgress.completedAt, isNot(oldProgress.completedAt));

      expect(newProgress.completedAt!.isBefore(before), isFalse);

      expect(newProgress.completedAt!.isAfter(after), isFalse);
    });

    test('DB-18 reset tersimpan setelah database dibuka ulang', () async {
      await completeDays([1, 100, 365]);

      expect(await countRows(), 3);

      await service.resetAllProgress();
      await service.closeDatabase();

      final reopenedService = BibleReadingProgressService(
        databasePath: databasePath,
      );

      addTearDown(reopenedService.closeDatabase);

      expect(await reopenedService.getCompletedDays(), isEmpty);

      final db = await reopenedService.database;

      expect(await db.query(tableName), isEmpty);
      expect(await db.getVersion(), 1);

      await reopenedService.markCompleted(1);

      expect(await reopenedService.getCompletedDays(), equals({1}));
    });

    test('DB-19 menangani kegagalan DELETE secara atomik', () async {
      await completeDays([1, 2, 3]);

      final db = await service.database;

      final before = await db.query(tableName, orderBy: 'day ASC');

      await createDeleteFailureTrigger();

      await expectLater(
        service.resetAllProgress(),
        throwsA(isA<DatabaseException>()),
      );

      final after = await db.query(tableName, orderBy: 'day ASC');

      // Operasi DELETE yang gagal tidak menghapus sebagian data.
      expect(after, equals(before));
      expect(await countRows(), 3);

      expect(await service.getCompletedDays(), equals({1, 2, 3}));
    });

    test('DB-20 reset dapat dipulihkan setelah kegagalan', () async {
      await completeDays([1, 2, 3]);

      await createDeleteFailureTrigger();

      await expectLater(
        service.resetAllProgress(),
        throwsA(isA<DatabaseException>()),
      );

      expect(await countRows(), 3);

      await removeDeleteFailureTrigger();

      await service.resetAllProgress();

      expect(await countRows(), 0);
      expect(await service.getCompletedDays(), isEmpty);

      await service.markCompleted(365);

      expect(await service.getCompletedDays(), equals({365}));

      expect(await countRows(), 1);
    });
  });
}
