import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';
import 'package:renungan_harian_flutter/services/bible_reading_progress_service.dart';

void main() {
  late Directory temporaryDirectory;
  late String databasePath;
  late BibleReadingProgressService service;

  const tableName = BibleReadingProgressService.tableName;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'bible_reading_progress_test_',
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
  // GROUP 1: DATABASE INITIALIZATION
  // ==========================================================

  group('Progress Database Initialization', () {
    test('database berhasil dibuka', () async {
      final db = await service.database;

      expect(db.isOpen, isTrue);
    });

    test('file database berhasil dibuat', () async {
      await service.database;

      expect(await File(databasePath).exists(), isTrue);
    });

    test('tabel reading_progress tersedia', () async {
      final db = await service.database;

      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table' AND name = ?",
        [tableName],
      );

      expect(result.length, 1);
      expect(result.first['name'], tableName);
    });

    test('struktur kolom sesuai rancangan', () async {
      final db = await service.database;

      final columns = await db.rawQuery('PRAGMA table_info($tableName)');

      final columnNames = columns.map((column) => column['name']).toList();

      expect(columnNames, equals(['day', 'is_completed', 'completed_at']));

      final dayColumn = columns.firstWhere((column) => column['name'] == 'day');

      final statusColumn = columns.firstWhere(
        (column) => column['name'] == 'is_completed',
      );

      final timestampColumn = columns.firstWhere(
        (column) => column['name'] == 'completed_at',
      );

      expect(dayColumn['type'], 'INTEGER');
      expect(dayColumn['pk'], 1);

      expect(statusColumn['type'], 'INTEGER');
      expect(statusColumn['notnull'], 1);

      expect(timestampColumn['type'], 'TEXT');
    });

    test('database version sesuai rancangan', () async {
      final db = await service.database;

      expect(await db.getVersion(), 1);
    });
  });

  // ==========================================================
  // GROUP 2: INITIAL PROGRESS
  // ==========================================================

  group('Progress Database Initial State', () {
    test('status awal bacaan belum selesai', () async {
      expect(await service.isCompleted(1), isFalse);
    });

    test('progress awal tidak memiliki waktu penyelesaian', () async {
      final progress = await service.getProgressByDay(1);

      expect(progress, isA<BibleReadingProgress>());
      expect(progress.day, 1);
      expect(progress.isCompleted, isFalse);
      expect(progress.completedAt, isNull);
    });

    test('kumpulan hari selesai awal kosong', () async {
      expect(await service.getCompletedDays(), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 3: COMPLETION OPERATIONS
  // ==========================================================

  group('Progress Database Completion Operations', () {
    test('menandai bacaan selesai', () async {
      await service.markCompleted(1);

      expect(await service.isCompleted(1), isTrue);
    });

    test('menyimpan waktu penyelesaian', () async {
      final before = DateTime.now();

      await service.markCompleted(10);

      final after = DateTime.now();

      final progress = await service.getProgressByDay(10);

      expect(progress.completedAt, isNotNull);

      expect(progress.completedAt!.isBefore(before), isFalse);

      expect(progress.completedAt!.isAfter(after), isFalse);
    });

    test('menyimpan data secara fisik dalam tabel', () async {
      await service.markCompleted(20);

      final db = await service.database;

      final rows = await db.query(tableName, where: 'day = ?', whereArgs: [20]);

      expect(rows.length, 1);
      expect(rows.first['day'], 20);
      expect(rows.first['is_completed'], 1);
      expect(rows.first['completed_at'], isA<String>());

      final timestamp = DateTime.parse(rows.first['completed_at'] as String);

      final progress = await service.getProgressByDay(20);

      expect(timestamp, progress.completedAt);
    });

    test('membatalkan status selesai', () async {
      await service.markCompleted(1);

      await service.markIncomplete(1);

      final progress = await service.getProgressByDay(1);

      expect(progress.isCompleted, isFalse);
      expect(progress.completedAt, isNull);
    });

    test('menghapus record setelah pembatalan', () async {
      await service.markCompleted(5);

      await service.markIncomplete(5);

      final db = await service.database;

      final rows = await db.query(tableName, where: 'day = ?', whereArgs: [5]);

      expect(rows, isEmpty);
    });

    test('pembatalan pada hari yang belum selesai', () async {
      await service.markIncomplete(10);

      expect(await service.isCompleted(10), isFalse);

      expect(await service.getCompletedDays(), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 4: DATA INTEGRITY
  // ==========================================================

  group('Progress Database Data Integrity', () {
    test('mengambil beberapa hari selesai', () async {
      await service.markCompleted(1);
      await service.markCompleted(50);
      await service.markCompleted(365);

      expect(await service.getCompletedDays(), equals({1, 50, 365}));
    });

    test('status penyelesaian antarhari independen', () async {
      await service.markCompleted(1);
      await service.markCompleted(2);
      await service.markCompleted(3);

      await service.markIncomplete(2);

      expect(await service.isCompleted(1), isTrue);
      expect(await service.isCompleted(2), isFalse);
      expect(await service.isCompleted(3), isTrue);

      expect(await service.getCompletedDays(), equals({1, 3}));
    });

    test('mencegah duplikasi record', () async {
      await service.markCompleted(10);
      await service.markCompleted(10);
      await service.markCompleted(10);

      final db = await service.database;

      final rows = await db.query(tableName, where: 'day = ?', whereArgs: [10]);

      expect(rows.length, 1);

      expect(await service.getCompletedDays(), equals({10}));
    });

    test('mempertahankan waktu penyelesaian pertama', () async {
      await service.markCompleted(15);

      final first = await service.getProgressByDay(15);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      await service.markCompleted(15);

      final second = await service.getProgressByDay(15);

      expect(first.completedAt, isNotNull);

      expect(second.completedAt, first.completedAt);
    });
  });

  // ==========================================================
  // GROUP 5: BOUNDARY VALIDATION
  // ==========================================================

  group('Progress Database Boundary Validation', () {
    test('mendukung hari pertama', () async {
      await service.markCompleted(1);

      final progress = await service.getProgressByDay(1);

      expect(progress.day, 1);
      expect(progress.isCompleted, isTrue);
    });

    test('mendukung hari terakhir', () async {
      await service.markCompleted(365);

      final progress = await service.getProgressByDay(365);

      expect(progress.day, 365);
      expect(progress.isCompleted, isTrue);
    });

    test('menolak nomor hari tidak valid', () async {
      for (final day in [-1, 0, 366]) {
        await expectLater(
          service.markCompleted(day),
          throwsA(isA<RangeError>()),
        );

        await expectLater(
          service.markIncomplete(day),
          throwsA(isA<RangeError>()),
        );

        await expectLater(
          service.getProgressByDay(day),
          throwsA(isA<RangeError>()),
        );

        await expectLater(service.isCompleted(day), throwsA(isA<RangeError>()));
      }

      expect(await service.getCompletedDays(), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 6: SQLITE CONSTRAINT VALIDATION
  // ==========================================================

  group('Progress Database SQL Constraints', () {
    test('database menolak nomor hari di luar batas', () async {
      final db = await service.database;

      for (final day in [0, 366]) {
        await expectLater(
          db.insert(tableName, {
            'day': day,
            'is_completed': 1,
            'completed_at': DateTime.now().toIso8601String(),
          }),
          throwsA(isA<DatabaseException>()),
        );
      }

      expect(await db.query(tableName), isEmpty);
    });

    test('database menolak status selain 0 dan 1', () async {
      final db = await service.database;

      for (final status in [-1, 2]) {
        await expectLater(
          db.insert(tableName, {
            'day': 1,
            'is_completed': status,
            'completed_at': null,
          }),
          throwsA(isA<DatabaseException>()),
        );
      }

      expect(await db.query(tableName), isEmpty);
    });

    test('database menolak ketidaksesuaian status dan waktu', () async {
      final db = await service.database;

      await expectLater(
        db.insert(tableName, {
          'day': 1,
          'is_completed': 1,
          'completed_at': null,
        }),
        throwsA(isA<DatabaseException>()),
      );

      await expectLater(
        db.insert(tableName, {
          'day': 2,
          'is_completed': 0,
          'completed_at': DateTime.now().toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );

      expect(await db.query(tableName), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 7: CONCURRENT DATABASE OPERATIONS
  // ==========================================================

  group('Progress Database Concurrent Operations', () {
    test('penyimpanan bersamaan tidak menghasilkan duplikasi', () async {
      await Future.wait<void>([
        service.markCompleted(1),
        service.markCompleted(1),
        service.markCompleted(1),
        service.markCompleted(2),
        service.markCompleted(365),
      ]);

      final db = await service.database;

      final rows = await db.query(tableName);

      expect(rows.length, 3);

      expect(await service.getCompletedDays(), equals({1, 2, 365}));

      for (final row in rows) {
        expect(row['is_completed'], 1);
        expect(row['completed_at'], isNotNull);
      }
    });
  });
}
