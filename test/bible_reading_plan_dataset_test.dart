import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const databasePath = 'assets/database/alkitab_ayt.db';

  late Database database;

  late List<BibleReadingPlan> plans;

  late List<Map<String, Object?>> databaseChapters;

  late Map<String, int> databaseVerseCounts;

  late List<BibleReadingChapter> oldTestamentChapters;

  late List<BibleReadingChapter> newTestamentChapters;

  late List<BibleReadingChapter> allPlanChapters;

  String chapterKey(int book, int chapter) {
    return '$book:$chapter';
  }

  String modelChapterKey(BibleReadingChapter chapter) {
    return chapterKey(chapter.book, chapter.chapter);
  }

  String databaseChapterKey(Map<String, Object?> row) {
    return chapterKey(row['book'] as int, row['chapter'] as int);
  }

  setUpAll(() async {
    sqfliteFfiInit();

    final file = File(databasePath);

    if (!await file.exists()) {
      throw StateError('Database Alkitab AYT tidak ditemukan.');
    }

    database = await databaseFactoryFfi.openDatabase(
      file.absolute.path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );

    databaseChapters = await database.rawQuery('''
      SELECT
        book,
        chapter,
        COUNT(*) AS verses
      FROM bible_verses
      GROUP BY book, chapter
      ORDER BY book, chapter
    ''');

    databaseVerseCounts = {
      for (final row in databaseChapters)
        databaseChapterKey(row): row['verses'] as int,
    };

    final service = BibleReadingPlanService();

    plans = await service.getAllPlans();

    oldTestamentChapters = plans.expand((plan) => plan.oldTestament).toList();

    newTestamentChapters = plans.expand((plan) => plan.newTestament).toList();

    allPlanChapters = [...oldTestamentChapters, ...newTestamentChapters];
  });

  tearDownAll(() async {
    await database.close();
  });

  group('US-06 AYT Database Integrity', () {
    test('01. Database SQLite memiliki integritas yang valid', () async {
      final result = await database.rawQuery('PRAGMA integrity_check');

      expect(result.length, 1);
      expect(result.single.values.single, 'ok');
    });

    test('02. Database mencakup tepat 66 kitab', () async {
      final result = await database.rawQuery('''
        SELECT COUNT(DISTINCT book) AS total
        FROM bible_verses
      ''');

      expect(result.single['total'], 66);
    });

    test('03. Database memiliki tepat 1189 pasal', () {
      expect(databaseChapters.length, 1189);
      expect(databaseVerseCounts.length, 1189);
    });

    test('04. Database memiliki tepat 31102 ayat', () async {
      final result = await database.rawQuery('''
        SELECT COUNT(*) AS total
        FROM bible_verses
      ''');

      expect(result.single['total'], 31102);
    });
  });

  group('US-06 Reading Plan Structure', () {
    test('05. Service menghasilkan tepat 365 sesi', () {
      expect(plans.length, 365);
    });

    test('06. Nomor hari berurutan dari 1 sampai 365', () {
      final actualDays = plans.map((plan) => plan.day).toList();

      final expectedDays = List<int>.generate(365, (index) => index + 1);

      expect(actualDays, expectedDays);
    });

    test('07. Dataset mencakup seluruh 39 kitab PL', () {
      final actualBooks = oldTestamentChapters
          .map((chapter) => chapter.book)
          .toSet();

      final expectedBooks = Set<int>.from(
        List<int>.generate(39, (index) => index + 1),
      );

      expect(actualBooks, expectedBooks);
    });

    test('08. Dataset mencakup seluruh 27 kitab PB', () {
      final actualBooks = newTestamentChapters
          .map((chapter) => chapter.book)
          .toSet();

      final expectedBooks = Set<int>.from(
        List<int>.generate(27, (index) => index + 40),
      );

      expect(actualBooks, expectedBooks);
    });

    test('09. Dataset memiliki tepat 929 pasal PL', () {
      expect(oldTestamentChapters.length, 929);
    });

    test('10. Dataset memiliki tepat 260 pasal PB', () {
      expect(newTestamentChapters.length, 260);
    });
  });

  group('US-06 Reading Plan Completeness', () {
    test('11. Tidak terdapat duplikasi referensi pasal', () {
      final keys = allPlanChapters.map(modelChapterKey).toList();

      expect(keys.length, 1189);
      expect(keys.toSet().length, keys.length);
    });

    test('12. Tidak terdapat pasal AYT yang terlewat', () {
      final actualKeys = allPlanChapters.map(modelChapterKey).toSet();

      final expectedKeys = databaseVerseCounts.keys.toSet();

      final missingChapters = expectedKeys.difference(actualKeys);

      expect(
        missingChapters,
        isEmpty,
        reason: 'Pasal terlewat: $missingChapters',
      );
    });

    test('13. Tidak terdapat pasal di luar database AYT', () {
      final actualKeys = allPlanChapters.map(modelChapterKey).toSet();

      final expectedKeys = databaseVerseCounts.keys.toSet();

      final unexpectedChapters = actualKeys.difference(expectedKeys);

      expect(
        unexpectedChapters,
        isEmpty,
        reason: 'Pasal tidak valid: $unexpectedChapters',
      );
    });

    test('14. Jumlah ayat setiap pasal sesuai database', () {
      final mismatches = <String>[];

      for (final chapter in allPlanChapters) {
        final key = modelChapterKey(chapter);

        final expectedVerses = databaseVerseCounts[key];

        if (chapter.verses != expectedVerses) {
          mismatches.add(
            '$key: dataset=${chapter.verses}, '
            'database=$expectedVerses',
          );
        }
      }

      expect(mismatches, isEmpty, reason: 'Ketidaksesuaian ayat: $mismatches');
    });

    test('15. Total ayat setiap sesi sesuai database', () {
      final mismatches = <String>[];

      for (final plan in plans) {
        final chapters = [...plan.oldTestament, ...plan.newTestament];

        int expectedVerses = 0;

        for (final chapter in chapters) {
          final key = modelChapterKey(chapter);

          final verses = databaseVerseCounts[key];

          expect(verses, isNotNull, reason: 'Pasal $key tidak ditemukan.');

          expectedVerses += verses!;
        }

        if (plan.totalVerses != expectedVerses) {
          mismatches.add(
            'Hari ${plan.day}: '
            'dataset=${plan.totalVerses}, '
            'database=$expectedVerses',
          );
        }
      }

      expect(mismatches, isEmpty, reason: 'Ketidaksesuaian sesi: $mismatches');
    });

    test('16. Total keseluruhan ayat sesuai database', () {
      final datasetTotal = plans.fold<int>(
        0,
        (total, plan) => total + plan.totalVerses,
      );

      final databaseTotal = databaseVerseCounts.values.fold<int>(
        0,
        (total, verses) => total + verses,
      );

      expect(datasetTotal, databaseTotal);
      expect(datasetTotal, 31102);
    });
  });

  group('US-06 Canonical Order', () {
    test('17. Urutan pasal PL sesuai database AYT', () {
      final actualOrder = oldTestamentChapters.map(modelChapterKey).toList();

      final expectedOrder = databaseChapters
          .where((row) => (row['book'] as int) <= 39)
          .map(databaseChapterKey)
          .toList();

      expect(actualOrder, expectedOrder);
    });

    test('18. Urutan pasal PB sesuai database AYT', () {
      final actualOrder = newTestamentChapters.map(modelChapterKey).toList();

      final expectedOrder = databaseChapters
          .where((row) => (row['book'] as int) >= 40)
          .map(databaseChapterKey)
          .toList();

      expect(actualOrder, expectedOrder);
    });
  });

  group('US-06 Reading Distribution', () {
    test('19. Seluruh 365 hari memiliki bacaan PL', () {
      final invalidDays = plans
          .where((plan) => plan.oldTestament.isEmpty)
          .map((plan) => plan.day)
          .toList();

      expect(invalidDays, isEmpty);
    });

    test('20. Hari 1 sampai 260 memiliki satu pasal PB', () {
      final invalidDays = plans
          .take(260)
          .where((plan) => plan.newTestament.length != 1)
          .map((plan) => plan.day)
          .toList();

      expect(invalidDays, isEmpty);
    });

    test('21. Hari 261 sampai 365 hanya memiliki bacaan PL', () {
      final invalidDays = plans
          .skip(260)
          .where((plan) => plan.newTestament.isNotEmpty)
          .map((plan) => plan.day)
          .toList();

      expect(invalidDays, isEmpty);
    });

    test('22. Statistik distribusi ayat sesuai dataset referensi', () {
      final dailyVerses = plans.map((plan) => plan.totalVerses).toList();

      final minimum = dailyVerses.reduce(min);

      final maximum = dailyVerses.reduce(max);

      final total = dailyVerses.fold<int>(0, (sum, verses) => sum + verses);

      final average = total / dailyVerses.length;

      expect(minimum, 44);
      expect(maximum, 197);
      expect(total, 31102);
      expect(average, closeTo(85.21, 0.01));
    });
  });
}
