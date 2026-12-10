import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validJson;

  setUpAll(() async {
    validJson = await File(BibleReadingPlanService.assetPath).readAsString();
  });

  BibleReadingPlanService createService() {
    return BibleReadingPlanService(assetLoader: (_) async => validJson);
  }

  List<Map<String, dynamic>> createDataset() {
    return (jsonDecode(validJson) as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  List<Map<String, dynamic>> oldTestament(Map<String, dynamic> day) {
    return (day['old_testament'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  List<Map<String, dynamic>> newTestament(Map<String, dynamic> day) {
    return (day['new_testament'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  void recalculateDailyVerses(Map<String, dynamic> day) {
    final chapters = [...oldTestament(day), ...newTestament(day)];

    day['total_verses'] = chapters.fold<int>(
      0,
      (total, chapter) => total + (chapter['verses'] as int),
    );
  }

  BibleReadingPlanService createModifiedService(
    void Function(List<Map<String, dynamic>>) modify,
  ) {
    final dataset = createDataset();

    modify(dataset);

    return BibleReadingPlanService(
      assetLoader: (_) async => jsonEncode(dataset),
    );
  }

  Matcher formatErrorContaining(String message) {
    return isA<FormatException>().having(
      (error) => error.message,
      'message',
      contains(message),
    );
  }

  group('US-06 Service Asset Loading', () {
    test('01. Default asset loader membaca Flutter asset', () async {
      final service = BibleReadingPlanService();

      final plans = await service.getAllPlans();

      expect(plans.length, 365);
      expect(plans.first.day, 1);
      expect(plans.last.day, 365);
    });

    test('02. Injected asset loader membaca dataset', () async {
      final service = createService();

      final plans = await service.getAllPlans();

      expect(plans, isA<List<BibleReadingPlan>>());
      expect(plans.length, 365);
    });

    test('03. Asset loader menerima path yang benar', () async {
      String? receivedPath;

      final service = BibleReadingPlanService(
        assetLoader: (path) async {
          receivedPath = path;
          return validJson;
        },
      );

      await service.getAllPlans();

      expect(receivedPath, 'assets/database/bible_reading_plan.json');
    });

    test('04. Dataset memiliki tepat 365 sesi berurutan', () async {
      final plans = await createService().getAllPlans();

      expect(plans.length, 365);

      expect(
        plans.map((plan) => plan.day).toList(),
        List<int>.generate(365, (index) => index + 1),
      );
    });
  });

  group('US-06 Service Caching', () {
    test('05. Cache mencegah pembacaan asset berulang', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;
          return validJson;
        },
      );

      final first = await service.getAllPlans();
      final second = await service.getAllPlans();

      expect(loadCount, 1);
      expect(identical(first, second), isTrue);
    });

    test('06. clearCache menyebabkan pembacaan ulang', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;
          return validJson;
        },
      );

      final first = await service.getAllPlans();

      service.clearCache();

      final second = await service.getAllPlans();

      expect(loadCount, 2);
      expect(identical(first, second), isFalse);
      expect(first.length, second.length);
    });

    test('07. Cache setiap instance bersifat independen', () async {
      int firstLoadCount = 0;
      int secondLoadCount = 0;

      final firstService = BibleReadingPlanService(
        assetLoader: (_) async {
          firstLoadCount++;
          return validJson;
        },
      );

      final secondService = BibleReadingPlanService(
        assetLoader: (_) async {
          secondLoadCount++;
          return validJson;
        },
      );

      final first = await firstService.getAllPlans();
      final second = await secondService.getAllPlans();

      expect(firstLoadCount, 1);
      expect(secondLoadCount, 1);
      expect(identical(first, second), isFalse);

      firstService.clearCache();

      await firstService.getAllPlans();
      await secondService.getAllPlans();

      expect(firstLoadCount, 2);
      expect(secondLoadCount, 1);
    });

    test('08. Cache menolak penambahan sesi', () async {
      final plans = await createService().getAllPlans();

      expect(() => plans.add(plans.first), throwsUnsupportedError);
    });

    test('09. Cache menolak penghapusan sesi', () async {
      final plans = await createService().getAllPlans();

      expect(() => plans.removeAt(0), throwsUnsupportedError);
    });

    test('10. Cache menolak penggantian sesi', () async {
      final plans = await createService().getAllPlans();

      expect(() => plans[0] = plans.last, throwsUnsupportedError);
    });
  });

  group('US-06 Service Day Lookup', () {
    test('11. Mengambil sesi hari pertama', () async {
      final plan = await createService().getPlanByDay(1);

      expect(plan.day, 1);
      expect(plan.totalVerses, 81);
      expect(plan.totalChapters, 3);
      expect(plan.hasNewTestament, isTrue);
    });

    test('12. Mengambil sesi hari terakhir', () async {
      final plan = await createService().getPlanByDay(365);

      expect(plan.day, 365);
      expect(plan.totalVerses, 55);
      expect(plan.totalChapters, 4);
      expect(plan.hasNewTestament, isFalse);
    });

    test('13. Hari ke-260 masih memiliki bacaan PB', () async {
      final plan = await createService().getPlanByDay(260);

      expect(plan.day, 260);
      expect(plan.oldTestament, isNotEmpty);
      expect(plan.newTestament.length, 1);
      expect(plan.hasNewTestament, isTrue);
    });

    test('14. Hari ke-261 tidak memiliki bacaan PB', () async {
      final plan = await createService().getPlanByDay(261);

      expect(plan.day, 261);
      expect(plan.oldTestament, isNotEmpty);
      expect(plan.newTestament, isEmpty);
      expect(plan.hasNewTestament, isFalse);
    });

    test('15. Menolak nomor hari 0', () async {
      await expectLater(
        createService().getPlanByDay(0),
        throwsA(isA<RangeError>()),
      );
    });

    test('16. Menolak nomor hari 366', () async {
      await expectLater(
        createService().getPlanByDay(366),
        throwsA(isA<RangeError>()),
      );
    });

    test('17. Invalid day tidak memanggil asset loader', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;
          return validJson;
        },
      );

      await expectLater(service.getPlanByDay(0), throwsA(isA<RangeError>()));

      expect(loadCount, 0);
    });

    test('18. Day lookup menggunakan cache yang sama', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;
          return validJson;
        },
      );

      final plans = await service.getAllPlans();

      final dayOne = await service.getPlanByDay(1);
      final dayLast = await service.getPlanByDay(365);

      expect(loadCount, 1);
      expect(identical(dayOne, plans.first), isTrue);
      expect(identical(dayLast, plans.last), isTrue);
    });
  });

  group('US-06 Service Loading and Parsing Errors', () {
    test('19. Meneruskan asset loader failure', () async {
      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          throw StateError('Asset tidak dapat dibaca.');
        },
      );

      await expectLater(service.getAllPlans(), throwsA(isA<StateError>()));
    });

    test('20. Menolak malformed JSON', () async {
      final service = BibleReadingPlanService(
        assetLoader: (_) async => '{invalid json',
      );

      await expectLater(service.getAllPlans(), throwsA(isA<FormatException>()));
    });

    test('21. Menolak JSON root yang bukan List', () async {
      final service = BibleReadingPlanService(
        assetLoader: (_) async => '{"day": 1}',
      );

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('harus berupa List')),
      );
    });

    test('22. Menolak nested JSON yang tidak valid', () async {
      final service = createModifiedService((dataset) {
        dataset.first['old_testament'] = ['invalid chapter'];
      });

      await expectLater(service.getAllPlans(), throwsA(isA<TypeError>()));
    });
  });

  group('US-06 Service Dataset Validation', () {
    test('23. Menolak dataset kosong', () async {
      final service = BibleReadingPlanService(assetLoader: (_) async => '[]');

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('tepat 365 sesi')),
      );
    });

    test('24. Menolak dataset kurang dari 365 hari', () async {
      final service = createModifiedService((dataset) {
        dataset.removeLast();
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('tepat 365 sesi')),
      );
    });

    test('25. Menolak dataset lebih dari 365 hari', () async {
      final service = createModifiedService((dataset) {
        dataset.add(dataset.last);
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('tepat 365 sesi')),
      );
    });

    test('26. Menolak urutan hari yang salah', () async {
      final service = createModifiedService((dataset) {
        dataset.first['day'] = 2;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Urutan hari tidak valid')),
      );
    });

    test('27. Menolak bacaan PL kosong', () async {
      final service = createModifiedService((dataset) {
        dataset.first['old_testament'] = [];
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Bacaan PL kosong')),
      );
    });

    test('28. Menolak bacaan PB kosong sebelum hari ke-261', () async {
      final service = createModifiedService((dataset) {
        dataset.first['new_testament'] = [];
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('harus memiliki satu pasal PB')),
      );
    });

    test('29. Menolak lebih dari satu pasal PB per hari', () async {
      final service = createModifiedService((dataset) {
        final chapters = newTestament(dataset.first);

        chapters.add({'book': 40, 'chapter': 2, 'verses': 23});
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('harus memiliki satu pasal PB')),
      );
    });

    test('30. Menolak bacaan PB setelah hari ke-260', () async {
      final service = createModifiedService((dataset) {
        dataset[260]['new_testament'] = [
          {'book': 66, 'chapter': 22, 'verses': 21},
        ];
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Bacaan PB tidak seharusnya tersedia')),
      );
    });

    test('31. Menolak ID kitab PL yang tidak valid', () async {
      final service = createModifiedService((dataset) {
        oldTestament(dataset.first).first['book'] = 40;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('ID kitab PL tidak valid')),
      );
    });

    test('32. Menolak ID kitab PB yang tidak valid', () async {
      final service = createModifiedService((dataset) {
        newTestament(dataset.first).first['book'] = 39;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('ID kitab PB tidak valid')),
      );
    });

    test('33. Menolak nomor pasal 0', () async {
      final service = createModifiedService((dataset) {
        oldTestament(dataset.first).first['chapter'] = 0;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Nomor pasal tidak valid')),
      );
    });

    test('34. Menolak nomor pasal 151', () async {
      final service = createModifiedService((dataset) {
        oldTestament(dataset.first).first['chapter'] = 151;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Nomor pasal tidak valid')),
      );
    });

    test('35. Menolak jumlah ayat 0', () async {
      final service = createModifiedService((dataset) {
        oldTestament(dataset.first).first['verses'] = 0;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Jumlah ayat tidak valid')),
      );
    });

    test('36. Menolak duplikasi pasal', () async {
      final service = createModifiedService((dataset) {
        final chapters = oldTestament(dataset.first);

        chapters[1]['chapter'] = chapters[0]['chapter'];
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Duplikasi pasal ditemukan')),
      );
    });

    test('37. Menolak urutan kanonik PL yang salah', () async {
      final service = createModifiedService((dataset) {
        final chapters = oldTestament(dataset.first);

        final first = chapters[0];

        chapters[0] = chapters[1];
        chapters[1] = first;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Urutan pasal PL tidak valid')),
      );
    });

    test('38. Menolak urutan kanonik PB yang salah', () async {
      final service = createModifiedService((dataset) {
        final first = newTestament(dataset[0]);
        final second = newTestament(dataset[1]);

        final temporary = first[0];

        first[0] = second[0];
        second[0] = temporary;

        recalculateDailyVerses(dataset[0]);
        recalculateDailyVerses(dataset[1]);
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Urutan pasal PB tidak valid')),
      );
    });

    test('39. Menolak total ayat harian yang tidak sesuai', () async {
      final service = createModifiedService((dataset) {
        dataset.first['total_verses'] = 999;
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Total ayat tidak sesuai')),
      );
    });

    test('40. Menolak dataset yang tidak mencakup 39 kitab PL', () async {
      final service = createModifiedService((dataset) {
        for (final day in dataset) {
          for (final chapter in oldTestament(day)) {
            if (chapter['book'] == 39) {
              chapter['book'] = 38;
              chapter['chapter'] = 14 + (chapter['chapter'] as int);
            }
          }
        }
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('mencakup 39 kitab PL')),
      );
    });

    test('41. Menolak dataset yang tidak mencakup 27 kitab PB', () async {
      final service = createModifiedService((dataset) {
        for (final day in dataset) {
          for (final chapter in newTestament(day)) {
            if (chapter['book'] == 66) {
              chapter['book'] = 65;
              chapter['chapter'] = 1 + (chapter['chapter'] as int);
            }
          }
        }
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('mencakup 27 kitab PB')),
      );
    });

    test('42. Menolak jumlah pasal PL yang tidak sesuai', () async {
      final service = createModifiedService((dataset) {
        oldTestament(dataset.first).removeAt(0);

        recalculateDailyVerses(dataset.first);
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Jumlah pasal PL harus tepat 929')),
      );
    });

    test('43. Menolak total keseluruhan ayat yang salah', () async {
      final service = createModifiedService((dataset) {
        final chapter = oldTestament(dataset.first).first;

        chapter['verses'] = (chapter['verses'] as int) + 1;

        recalculateDailyVerses(dataset.first);
      });

      await expectLater(
        service.getAllPlans(),
        throwsA(formatErrorContaining('Jumlah ayat harus tepat 31102')),
      );
    });
  });

  group('US-06 Service Error Recovery', () {
    test('44. Dapat retry setelah asset loading gagal', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;

          if (loadCount == 1) {
            throw StateError('Simulasi kegagalan pembacaan asset.');
          }

          return validJson;
        },
      );

      await expectLater(service.getAllPlans(), throwsA(isA<StateError>()));

      final plans = await service.getAllPlans();

      expect(plans.length, 365);
      expect(loadCount, 2);
    });

    test('45. Dataset gagal validasi tidak disimpan dalam cache', () async {
      int loadCount = 0;

      final service = BibleReadingPlanService(
        assetLoader: (_) async {
          loadCount++;

          if (loadCount == 1) {
            return '[]';
          }

          return validJson;
        },
      );

      await expectLater(service.getAllPlans(), throwsA(isA<FormatException>()));

      final plans = await service.getAllPlans();

      expect(plans.length, 365);
      expect(loadCount, 2);

      await service.getAllPlans();

      expect(loadCount, 2);
    });
  });
}
