import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';

void main() {
  const genesis1 = BibleReadingChapter(book: 1, chapter: 1, verses: 31);

  const genesis2 = BibleReadingChapter(book: 1, chapter: 2, verses: 25);

  const matthew1 = BibleReadingChapter(book: 40, chapter: 1, verses: 25);

  Map<String, dynamic> createDayOneJson() {
    return {
      'day': 1,
      'old_testament': [
        {'book': 1, 'chapter': 1, 'verses': 31},
        {'book': 1, 'chapter': 2, 'verses': 25},
      ],
      'new_testament': [
        {'book': 40, 'chapter': 1, 'verses': 25},
      ],
      'total_verses': 81,
    };
  }

  Map<String, dynamic> createDay365Json() {
    return {
      'day': 365,
      'old_testament': [
        {'book': 39, 'chapter': 1, 'verses': 14},
        {'book': 39, 'chapter': 2, 'verses': 17},
        {'book': 39, 'chapter': 3, 'verses': 18},
        {'book': 39, 'chapter': 4, 'verses': 6},
      ],
      'new_testament': [],
      'total_verses': 55,
    };
  }

  BibleReadingPlan createDayOnePlan() {
    return BibleReadingPlan(
      day: 1,
      totalVerses: 81,
      oldTestament: [genesis1, genesis2],
      newTestament: [matthew1],
    );
  }

  group('US-06 BibleReadingChapter Model', () {
    test('01. Constructor menyimpan seluruh property', () {
      expect(genesis1.book, 1);
      expect(genesis1.chapter, 1);
      expect(genesis1.verses, 31);
    });

    test('02. fromJson menghasilkan object Chapter', () {
      final chapter = BibleReadingChapter.fromJson({
        'book': 40,
        'chapter': 1,
        'verses': 25,
      });

      expect(chapter.book, 40);
      expect(chapter.chapter, 1);
      expect(chapter.verses, 25);
    });

    test('03. toJson menghasilkan struktur JSON yang benar', () {
      expect(genesis1.toJson(), {'book': 1, 'chapter': 1, 'verses': 31});
    });

    test('04. Round-trip Chapter mempertahankan data', () {
      final restored = BibleReadingChapter.fromJson(genesis1.toJson());

      expect(restored.book, genesis1.book);
      expect(restored.chapter, genesis1.chapter);
      expect(restored.verses, genesis1.verses);
    });

    test('05. fromJson menolak tipe data tidak valid', () {
      expect(
        () => BibleReadingChapter.fromJson({
          'book': '1',
          'chapter': 1,
          'verses': 31,
        }),
        throwsA(isA<TypeError>()),
      );
    });

    test('06. fromJson menolak property yang tidak tersedia', () {
      expect(
        () => BibleReadingChapter.fromJson({'book': 1, 'chapter': 1}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('US-06 BibleReadingPlan Model', () {
    test('07. Constructor menyimpan seluruh property', () {
      final plan = createDayOnePlan();

      expect(plan.day, 1);
      expect(plan.totalVerses, 81);
      expect(plan.oldTestament.length, 2);
      expect(plan.newTestament.length, 1);
    });

    test('08. fromJson membaca sesi PL dan PB', () {
      final plan = BibleReadingPlan.fromJson(createDayOneJson());

      expect(plan.day, 1);
      expect(plan.totalVerses, 81);

      expect(plan.oldTestament.length, 2);
      expect(plan.oldTestament.first.book, 1);
      expect(plan.oldTestament.first.chapter, 1);
      expect(plan.oldTestament.first.verses, 31);

      expect(plan.oldTestament.last.chapter, 2);
      expect(plan.oldTestament.last.verses, 25);

      expect(plan.newTestament.length, 1);
      expect(plan.newTestament.first.book, 40);
      expect(plan.newTestament.first.chapter, 1);
      expect(plan.newTestament.first.verses, 25);
    });

    test('09. fromJson membaca sesi PL tanpa PB', () {
      final plan = BibleReadingPlan.fromJson(createDay365Json());

      expect(plan.day, 365);
      expect(plan.totalVerses, 55);
      expect(plan.oldTestament.length, 4);
      expect(plan.newTestament, isEmpty);
    });

    test('10. toJson menghasilkan struktur JSON lengkap', () {
      final plan = createDayOnePlan();

      expect(plan.toJson(), createDayOneJson());
    });

    test('11. Round-trip Plan mempertahankan seluruh data', () {
      final original = createDayOnePlan();

      final restored = BibleReadingPlan.fromJson(original.toJson());

      expect(restored.toJson(), original.toJson());
    });

    test('12. JSON encode dan decode mempertahankan data', () {
      final original = createDayOnePlan();

      final encoded = jsonEncode(original.toJson());

      final decoded = jsonDecode(encoded) as Map<String, dynamic>;

      final restored = BibleReadingPlan.fromJson(decoded);

      expect(restored.toJson(), original.toJson());
    });

    test('13. totalChapters menghitung pasal PL dan PB', () {
      final plan = createDayOnePlan();

      expect(plan.totalChapters, 3);
    });

    test('14. totalChapters menghitung sesi PL saja', () {
      final plan = BibleReadingPlan.fromJson(createDay365Json());

      expect(plan.totalChapters, 4);
    });

    test('15. hasNewTestament bernilai true jika PB tersedia', () {
      final plan = createDayOnePlan();

      expect(plan.hasNewTestament, isTrue);
    });

    test('16. hasNewTestament bernilai false jika PB kosong', () {
      final plan = BibleReadingPlan.fromJson(createDay365Json());

      expect(plan.hasNewTestament, isFalse);
    });
  });

  group('US-06 BibleReadingPlan Immutability', () {
    test('17. List PL menolak penambahan element', () {
      final plan = createDayOnePlan();

      expect(() => plan.oldTestament.add(genesis1), throwsUnsupportedError);
    });

    test('18. List PB menolak penambahan element', () {
      final plan = createDayOnePlan();

      expect(() => plan.newTestament.add(matthew1), throwsUnsupportedError);
    });

    test('19. List PL menolak penghapusan element', () {
      final plan = createDayOnePlan();

      expect(() => plan.oldTestament.removeAt(0), throwsUnsupportedError);
    });

    test('20. List PB menolak penggantian element', () {
      final plan = createDayOnePlan();

      expect(() => plan.newTestament[0] = genesis1, throwsUnsupportedError);
    });

    test('21. Perubahan List sumber PL tidak mengubah Model', () {
      final originalList = [genesis1, genesis2];

      final plan = BibleReadingPlan(
        day: 1,
        totalVerses: 81,
        oldTestament: originalList,
        newTestament: [matthew1],
      );

      originalList.clear();

      expect(originalList, isEmpty);
      expect(plan.oldTestament.length, 2);
      expect(plan.oldTestament.first.chapter, 1);
    });

    test('22. Perubahan List sumber PB tidak mengubah Model', () {
      final originalList = [matthew1];

      final plan = BibleReadingPlan(
        day: 1,
        totalVerses: 81,
        oldTestament: [genesis1, genesis2],
        newTestament: originalList,
      );

      originalList.clear();

      expect(originalList, isEmpty);
      expect(plan.newTestament.length, 1);
      expect(plan.newTestament.first.book, 40);
    });
  });

  group('US-06 BibleReadingPlan Invalid Data', () {
    test('23. fromJson menolak tipe data day tidak valid', () {
      final json = createDayOneJson();

      json['day'] = '1';

      expect(() => BibleReadingPlan.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('24. fromJson menolak nested JSON tidak valid', () {
      final json = createDayOneJson();

      json['old_testament'] = ['invalid chapter'];

      expect(() => BibleReadingPlan.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('25. fromJson menolak property yang tidak tersedia', () {
      final json = createDayOneJson();

      json.remove('total_verses');

      expect(() => BibleReadingPlan.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('26. Perubahan hasil toJson tidak mengubah Model', () {
      final plan = createDayOnePlan();

      final json = plan.toJson();

      json['day'] = 99;
      json['total_verses'] = 0;

      final oldTestament = json['old_testament'] as List<dynamic>;

      final firstChapter = oldTestament.first as Map<String, dynamic>;

      firstChapter['verses'] = 0;

      oldTestament.clear();

      expect(plan.day, 1);
      expect(plan.totalVerses, 81);
      expect(plan.oldTestament.length, 2);
      expect(plan.oldTestament.first.verses, 31);
      expect(plan.totalChapters, 3);
    });
  });
}
