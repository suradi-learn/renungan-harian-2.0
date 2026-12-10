import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_plan_repository.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';

// Fake Service untuk mengisolasi pengujian Repository.
class FakeBibleReadingPlanService extends BibleReadingPlanService {
  List<BibleReadingPlan> plans = [];

  late BibleReadingPlan planByDay;

  int getAllPlansCallCount = 0;
  int getPlanByDayCallCount = 0;

  int? lastRequestedDay;

  Object? getAllPlansError;
  Object? getPlanByDayError;

  @override
  Future<List<BibleReadingPlan>> getAllPlans() async {
    getAllPlansCallCount++;

    final error = getAllPlansError;

    if (error != null) {
      throw error;
    }

    return plans;
  }

  @override
  Future<BibleReadingPlan> getPlanByDay(int day) async {
    getPlanByDayCallCount++;

    lastRequestedDay = day;

    final error = getPlanByDayError;

    if (error != null) {
      throw error;
    }

    return planByDay;
  }
}

void main() {
  late FakeBibleReadingPlanService service;
  late BibleReadingPlanRepository repository;

  final dayOnePlan = BibleReadingPlan(
    day: 1,
    oldTestament: const [
      BibleReadingChapter(book: 1, chapter: 1, verses: 31),
      BibleReadingChapter(book: 1, chapter: 2, verses: 25),
    ],
    newTestament: const [BibleReadingChapter(book: 40, chapter: 1, verses: 25)],
    totalVerses: 81,
  );

  final dayTwoPlan = BibleReadingPlan(
    day: 2,
    oldTestament: const [
      BibleReadingChapter(book: 1, chapter: 3, verses: 24),
      BibleReadingChapter(book: 1, chapter: 4, verses: 26),
    ],
    newTestament: const [BibleReadingChapter(book: 40, chapter: 2, verses: 23)],
    totalVerses: 73,
  );

  final dayLastPlan = BibleReadingPlan(
    day: 365,
    oldTestament: const [
      BibleReadingChapter(book: 39, chapter: 1, verses: 14),
      BibleReadingChapter(book: 39, chapter: 2, verses: 17),
      BibleReadingChapter(book: 39, chapter: 3, verses: 18),
      BibleReadingChapter(book: 39, chapter: 4, verses: 6),
    ],
    newTestament: const [],
    totalVerses: 55,
  );

  setUp(() {
    service = FakeBibleReadingPlanService();

    service.plans = [dayOnePlan, dayTwoPlan, dayLastPlan];

    service.planByDay = dayOnePlan;

    repository = BibleReadingPlanRepository(service);
  });

  group('US-06 Repository Dependency Injection', () {
    // TEST 1: Dependency injection.
    test('Repository menggunakan Service yang diinjeksi', () async {
      final secondService = FakeBibleReadingPlanService();

      secondService.plans = [dayLastPlan];

      final secondRepository = BibleReadingPlanRepository(secondService);

      final result = await secondRepository.getAllPlans();

      expect(result, same(secondService.plans));
      expect(secondService.getAllPlansCallCount, 1);
      expect(service.getAllPlansCallCount, 0);
    });
  });

  group('US-06 Repository Get All Plans', () {
    // TEST 2: Method delegation.
    test('Repository memanggil getAllPlans Service satu kali', () async {
      await repository.getAllPlans();

      expect(service.getAllPlansCallCount, 1);
      expect(service.getPlanByDayCallCount, 0);
    });

    // TEST 3: Return value identity.
    test('Repository mengembalikan List yang sama dari Service', () async {
      final result = await repository.getAllPlans();

      expect(result, same(service.plans));
    });

    // TEST 4: Data ordering.
    test('Repository mempertahankan urutan sesi bacaan', () async {
      final result = await repository.getAllPlans();

      expect(result.map((plan) => plan.day).toList(), equals([1, 2, 365]));
    });

    // TEST 5: Immutable collection.
    test('Repository mempertahankan immutable List dari Service', () async {
      service.plans = List<BibleReadingPlan>.unmodifiable([
        dayOnePlan,
        dayTwoPlan,
        dayLastPlan,
      ]);

      final result = await repository.getAllPlans();

      expect(result, same(service.plans));

      expect(() => result.add(dayOnePlan), throwsUnsupportedError);
    });

    // TEST 6: Empty data propagation.
    test('Repository meneruskan daftar kosong dari Fake Service', () async {
      service.plans = [];

      final result = await repository.getAllPlans();

      expect(result, isEmpty);
      expect(service.getAllPlansCallCount, 1);
    });

    // TEST 7: Exception propagation.
    test('Repository meneruskan exception getAllPlans', () async {
      final error = Exception(
        'Simulasi kegagalan pengambilan seluruh sesi bacaan',
      );

      service.getAllPlansError = error;

      await expectLater(repository.getAllPlans(), throwsA(same(error)));

      expect(service.getAllPlansCallCount, 1);
    });
  });

  group('US-06 Repository Get Plan By Day', () {
    // TEST 8: Parameter forwarding.
    test('Repository meneruskan parameter hari kepada Service', () async {
      await repository.getPlanByDay(150);

      expect(service.lastRequestedDay, 150);
    });

    // TEST 9: Method delegation.
    test('Repository memanggil getPlanByDay Service satu kali', () async {
      await repository.getPlanByDay(1);

      expect(service.getPlanByDayCallCount, 1);
      expect(service.getAllPlansCallCount, 0);
    });

    // TEST 10: Return value identity.
    test('Repository mengembalikan objek Model yang sama', () async {
      service.planByDay = dayTwoPlan;

      final result = await repository.getPlanByDay(2);

      expect(result, same(dayTwoPlan));
    });

    // TEST 11: Lower boundary.
    test('Repository meneruskan permintaan hari pertama', () async {
      service.planByDay = dayOnePlan;

      final result = await repository.getPlanByDay(1);

      expect(service.lastRequestedDay, 1);
      expect(result.day, 1);
      expect(result.totalVerses, 81);
    });

    // TEST 12: Upper boundary.
    test('Repository meneruskan permintaan hari terakhir', () async {
      service.planByDay = dayLastPlan;

      final result = await repository.getPlanByDay(365);

      expect(service.lastRequestedDay, 365);
      expect(result.day, 365);
      expect(result.totalVerses, 55);
      expect(result.newTestament, isEmpty);
    });

    // TEST 13: RangeError propagation.
    test('Repository meneruskan RangeError dari Service', () async {
      final error = RangeError.range(366, 1, 365, 'day');

      service.getPlanByDayError = error;

      await expectLater(repository.getPlanByDay(366), throwsA(same(error)));

      expect(service.lastRequestedDay, 366);
      expect(service.getPlanByDayCallCount, 1);
    });

    // TEST 14: Exception propagation.
    test('Repository meneruskan exception getPlanByDay', () async {
      final error = Exception(
        'Simulasi kegagalan pengambilan sesi bacaan harian',
      );

      service.getPlanByDayError = error;

      await expectLater(repository.getPlanByDay(1), throwsA(same(error)));

      expect(service.getPlanByDayCallCount, 1);
    });
  });

  group('US-06 Repository Recovery', () {
    // TEST 15: Recovery after failure.
    test('Pemanggilan ulang berhasil setelah kegagalan Service', () async {
      final error = Exception('Simulasi kegagalan pertama');

      service.getAllPlansError = error;

      await expectLater(repository.getAllPlans(), throwsA(same(error)));

      service.getAllPlansError = null;

      final result = await repository.getAllPlans();

      expect(result, same(service.plans));
      expect(result.length, 3);
      expect(service.getAllPlansCallCount, 2);
    });
  });
}
