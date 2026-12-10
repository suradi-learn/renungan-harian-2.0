import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_plan_repository.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

// ============================================================
// FAKE REPOSITORY
// ============================================================

class FakeBibleReadingPlanRepository extends BibleReadingPlanRepository {
  FakeBibleReadingPlanRepository() : super(BibleReadingPlanService());

  List<BibleReadingPlan> result = [];

  Object? error;

  Completer<List<BibleReadingPlan>>? completer;

  int getAllPlansCallCount = 0;

  int getPlanByDayCallCount = 0;

  @override
  Future<List<BibleReadingPlan>> getAllPlans() async {
    getAllPlansCallCount++;

    if (error != null) {
      throw error!;
    }

    if (completer != null) {
      return completer!.future;
    }

    return result;
  }

  @override
  Future<BibleReadingPlan> getPlanByDay(int day) async {
    getPlanByDayCallCount++;

    return result.firstWhere((plan) => plan.day == day);
  }
}

// ============================================================
// TEST DATA GENERATOR
// ============================================================

List<BibleReadingPlan> createSamplePlans({int totalDays = 365}) {
  return List.generate(totalDays, (index) {
    final day = index + 1;

    final oldTestament = [
      const BibleReadingChapter(book: 1, chapter: 1, verses: 31),
    ];

    final newTestament = [
      if (day <= 260)
        const BibleReadingChapter(book: 40, chapter: 1, verses: 25),
    ];

    return BibleReadingPlan(
      day: day,
      oldTestament: oldTestament,
      newTestament: newTestament,
      totalVerses: day <= 260 ? 56 : 31,
    );
  });
}

// ============================================================
// UNIT TESTING
// ============================================================

void main() {
  late FakeBibleReadingPlanRepository repository;

  late BibleReadingPlanViewModel viewModel;

  late List<BibleReadingPlan> samplePlans;

  late bool isDisposed;

  const expectedPeriodEnds = [
    31,
    59,
    90,
    120,
    151,
    181,
    212,
    243,
    273,
    304,
    334,
    365,
  ];

  const expectedPeriodStarts = [
    1,
    32,
    60,
    91,
    121,
    152,
    182,
    213,
    244,
    274,
    305,
    335,
  ];

  const expectedPeriodLengths = [
    31,
    28,
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31,
  ];

  setUp(() {
    samplePlans = createSamplePlans();

    repository = FakeBibleReadingPlanRepository();

    repository.result = samplePlans;

    viewModel = BibleReadingPlanViewModel(repository);

    isDisposed = false;
  });

  tearDown(() {
    if (!isDisposed) {
      viewModel.dispose();
    }
  });

  // ==========================================================
  // GROUP 1: INITIAL STATE DAN GETTERS
  // ==========================================================

  group('US-06 ViewModel Initial State', () {
    // TEST 01
    test('Kondisi awal ViewModel adalah initial', () {
      expect(viewModel.state, BibleReadingPlanState.initial);
    });

    // TEST 02
    test('Kondisi awal plans kosong', () {
      expect(viewModel.plans, isEmpty);
    });

    // TEST 03
    test('Kondisi awal errorMessage adalah null', () {
      expect(viewModel.errorMessage, isNull);
    });

    // TEST 04
    test('Kondisi awal isLoading adalah false', () {
      expect(viewModel.isLoading, isFalse);
    });

    // TEST 05
    test('Konstanta rencana bacaan sesuai rancangan', () {
      expect(viewModel.totalDays, 365);

      expect(viewModel.totalPeriods, 12);

      expect(viewModel.periodEnds, expectedPeriodEnds);
    });
  });

  // ==========================================================
  // GROUP 2: DEPENDENCY INJECTION
  // ==========================================================

  group('US-06 ViewModel Dependency Injection', () {
    // TEST 06
    test('ViewModel menggunakan Repository yang diinjeksi', () async {
      final secondRepository = FakeBibleReadingPlanRepository();

      secondRepository.result = createSamplePlans();

      final secondViewModel = BibleReadingPlanViewModel(secondRepository);

      addTearDown(secondViewModel.dispose);

      await secondViewModel.loadPlans();

      expect(secondRepository.getAllPlansCallCount, 1);

      expect(repository.getAllPlansCallCount, 0);

      expect(secondViewModel.state, BibleReadingPlanState.success);
    });

    // TEST 07
    test('Load hanya menggunakan getAllPlans Repository', () async {
      await viewModel.loadPlans();

      expect(repository.getAllPlansCallCount, 1);

      expect(repository.getPlanByDayCallCount, 0);
    });
  });

  // ==========================================================
  // GROUP 3: LOADING DAN SUCCESS STATE
  // ==========================================================

  group('US-06 ViewModel Loading and Success', () {
    // TEST 08
    test('ViewModel memasuki loading state', () async {
      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final future = viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(viewModel.isLoading, isTrue);

      completer.complete(samplePlans);

      await future;
    });

    // TEST 09
    test('Load berhasil menghasilkan success state', () async {
      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.errorMessage, isNull);
    });

    // TEST 10
    test('Load berhasil memuat tepat 365 sesi', () async {
      await viewModel.loadPlans();

      expect(viewModel.plans.length, 365);
    });

    // TEST 11
    test('Load mempertahankan urutan hari bacaan', () async {
      await viewModel.loadPlans();

      expect(
        viewModel.plans.map((plan) => plan.day).toList(),
        List.generate(365, (index) => index + 1),
      );
    });

    // TEST 12
    test('Load mempertahankan objek Model dari Repository', () async {
      await viewModel.loadPlans();

      expect(identical(viewModel.plans.first, samplePlans.first), isTrue);

      expect(identical(viewModel.plans.last, samplePlans.last), isTrue);
    });
  });

  // ==========================================================
  // GROUP 4: EMPTY DAN ERROR STATE
  // ==========================================================

  group('US-06 ViewModel Empty and Error', () {
    // TEST 13
    test('Repository kosong menghasilkan empty state', () async {
      repository.result = [];

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.empty);

      expect(viewModel.plans, isEmpty);

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.isLoading, isFalse);
    });

    // TEST 14
    test('Exception Repository menghasilkan error state', () async {
      repository.error = Exception('Simulated failure');

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.error);

      expect(viewModel.plans, isEmpty);

      expect(viewModel.isLoading, isFalse);
    });

    // TEST 15
    test('Error menghasilkan pesan yang sesuai', () async {
      repository.error = StateError('Simulated failure');

      await viewModel.loadPlans();

      expect(viewModel.errorMessage, 'Gagal memuat rencana bacaan Alkitab.');
    });

    // TEST 16
    test('Dataset kurang dari 365 sesi ditolak', () async {
      repository.result = createSamplePlans(totalDays: 364);

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.error);

      expect(viewModel.errorMessage, 'Jadwal bacaan tidak lengkap.');

      expect(viewModel.plans, isEmpty);
    });

    // TEST 17
    test('Dataset lebih dari 365 sesi ditolak', () async {
      repository.result = createSamplePlans(totalDays: 366);

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.error);

      expect(viewModel.errorMessage, 'Jadwal bacaan tidak lengkap.');

      expect(viewModel.plans, isEmpty);
    });
  });

  // ==========================================================
  // GROUP 5: STATE TRANSITION DAN LISTENER
  // ==========================================================

  group('US-06 ViewModel State Transition', () {
    // TEST 18
    test('Listener menerima loading kemudian success', () async {
      final states = <BibleReadingPlanState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadPlans();

      expect(states, [
        BibleReadingPlanState.loading,
        BibleReadingPlanState.success,
      ]);
    });

    // TEST 19
    test('Listener menerima loading kemudian empty', () async {
      repository.result = [];

      final states = <BibleReadingPlanState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadPlans();

      expect(states, [
        BibleReadingPlanState.loading,
        BibleReadingPlanState.empty,
      ]);
    });

    // TEST 20
    test('Listener menerima loading kemudian error', () async {
      repository.error = Exception('Simulated failure');

      final states = <BibleReadingPlanState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadPlans();

      expect(states, [
        BibleReadingPlanState.loading,
        BibleReadingPlanState.error,
      ]);
    });

    // TEST 21
    test('Listener success menerima data yang sudah siap', () async {
      int? receivedPlanCount;

      viewModel.addListener(() {
        if (viewModel.state == BibleReadingPlanState.success) {
          receivedPlanCount = viewModel.plans.length;
        }
      });

      await viewModel.loadPlans();

      expect(receivedPlanCount, 365);
    });
  });

  // ==========================================================
  // GROUP 6: PEMBAGIAN PERIODE
  // ==========================================================

  group('US-06 ViewModel Period Grouping', () {
    // TEST 22
    test('Hari awal seluruh periode sesuai rancangan', () {
      final actualStarts = List.generate(12, viewModel.getPeriodStartDay);

      expect(actualStarts, expectedPeriodStarts);
    });

    // TEST 23
    test('Hari akhir seluruh periode sesuai rancangan', () {
      final actualEnds = List.generate(12, viewModel.getPeriodEndDay);

      expect(actualEnds, expectedPeriodEnds);
    });

    // TEST 24
    test('Jumlah sesi setiap periode sesuai rancangan', () async {
      await viewModel.loadPlans();

      final actualLengths = List.generate(
        12,
        (index) => viewModel.getPlansByPeriod(index).length,
      );

      expect(actualLengths, expectedPeriodLengths);
    });

    // TEST 25
    test('Periode pertama berisi hari 1 sampai 31', () async {
      await viewModel.loadPlans();

      final plans = viewModel.getPlansByPeriod(0);

      expect(plans.length, 31);

      expect(plans.first.day, 1);

      expect(plans.last.day, 31);
    });

    // TEST 26
    test('Periode terakhir berisi hari 335 sampai 365', () async {
      await viewModel.loadPlans();

      final plans = viewModel.getPlansByPeriod(11);

      expect(plans.length, 31);

      expect(plans.first.day, 335);

      expect(plans.last.day, 365);
    });

    // TEST 27
    test('Seluruh periode mencakup 365 hari tanpa duplikasi', () async {
      await viewModel.loadPlans();

      final allDays = [
        for (var index = 0; index < 12; index++)
          ...viewModel.getPlansByPeriod(index).map((plan) => plan.day),
      ];

      expect(allDays.length, 365);

      expect(allDays.toSet().length, 365);

      expect(allDays, List.generate(365, (index) => index + 1));

      expect(repository.getAllPlansCallCount, 1);

      expect(repository.getPlanByDayCallCount, 0);
    });
  });

  // ==========================================================
  // GROUP 7: VALIDASI PERIOD INDEX
  // ==========================================================

  group('US-06 ViewModel Period Index Validation', () {
    // TEST 28
    test('getPeriodStartDay menolak indeks negatif', () {
      expect(() => viewModel.getPeriodStartDay(-1), throwsRangeError);
    });

    // TEST 29
    test('getPeriodStartDay menolak indeks 12', () {
      expect(() => viewModel.getPeriodStartDay(12), throwsRangeError);
    });

    // TEST 30
    test('getPeriodEndDay menolak indeks negatif', () {
      expect(() => viewModel.getPeriodEndDay(-1), throwsRangeError);
    });

    // TEST 31
    test('getPeriodEndDay menolak indeks 12', () {
      expect(() => viewModel.getPeriodEndDay(12), throwsRangeError);
    });

    // TEST 32
    test('getPlansByPeriod menolak indeks negatif', () {
      expect(() => viewModel.getPlansByPeriod(-1), throwsRangeError);
    });

    // TEST 33
    test('getPlansByPeriod menolak indeks 12', () {
      expect(() => viewModel.getPlansByPeriod(12), throwsRangeError);
    });
  });

  // ==========================================================
  // GROUP 8: IMMUTABLE COLLECTION
  // ==========================================================

  group('US-06 ViewModel Immutable Collection', () {
    // TEST 34
    test('Plans tidak dapat ditambah dari luar', () async {
      await viewModel.loadPlans();

      expect(
        () => viewModel.plans.add(samplePlans.first),
        throwsUnsupportedError,
      );
    });

    // TEST 35
    test('Plans tidak dapat dihapus dari luar', () async {
      await viewModel.loadPlans();

      expect(() => viewModel.plans.removeAt(0), throwsUnsupportedError);
    });

    // TEST 36
    test('Period ends tidak dapat dimodifikasi', () {
      expect(() => viewModel.periodEnds[0] = 99, throwsUnsupportedError);
    });

    // TEST 37
    test('Hasil pengelompokan periode bersifat immutable', () async {
      await viewModel.loadPlans();

      final plans = viewModel.getPlansByPeriod(0);

      expect(() => plans.clear(), throwsUnsupportedError);
    });

    // TEST 38
    test('ViewModel menyimpan defensive snapshot', () async {
      await viewModel.loadPlans();

      repository.result.clear();

      expect(viewModel.plans.length, 365);

      expect(viewModel.plans.first.day, 1);

      expect(viewModel.plans.last.day, 365);
    });
  });

  // ==========================================================
  // GROUP 9: RETRY DAN RECOVERY
  // ==========================================================

  group('US-06 ViewModel Retry and Recovery', () {
    // TEST 39
    test('Retry berhasil setelah exception Repository', () async {
      repository.error = Exception('First failure');

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.error);

      repository.error = null;

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.plans.length, 365);

      expect(repository.getAllPlansCallCount, 2);
    });

    // TEST 40
    test('Load ulang berhasil setelah empty state', () async {
      repository.result = [];

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.empty);

      repository.result = samplePlans;

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(viewModel.plans.length, 365);
    });

    // TEST 41
    test('Load ulang berhasil setelah dataset tidak lengkap', () async {
      repository.result = createSamplePlans(totalDays: 364);

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.error);

      repository.result = samplePlans;

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(viewModel.errorMessage, isNull);
    });

    // TEST 42
    test('Load ulang membersihkan data dan error lama', () async {
      await viewModel.loadPlans();

      expect(viewModel.plans.length, 365);

      repository.error = Exception('Reload failure');

      await viewModel.loadPlans();

      expect(viewModel.plans, isEmpty);

      expect(viewModel.errorMessage, isNotNull);

      repository.error = null;

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final future = viewModel.loadPlans();

      expect(viewModel.plans, isEmpty);

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.isLoading, isTrue);

      completer.complete(samplePlans);

      await future;

      expect(viewModel.plans.length, 365);
    });
  });

  // ==========================================================
  // GROUP 10: CONCURRENT LOADING PROTECTION
  // ==========================================================

  group('US-06 ViewModel Concurrent Loading', () {
    // TEST 43
    test('Load kedua diabaikan ketika masih loading', () async {
      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final firstFuture = viewModel.loadPlans();

      await viewModel.loadPlans();

      expect(repository.getAllPlansCallCount, 1);

      expect(viewModel.isLoading, isTrue);

      completer.complete(samplePlans);

      await firstFuture;

      expect(viewModel.state, BibleReadingPlanState.success);
    });

    // TEST 44
    test('Periode kosong sebelum data berhasil dimuat', () async {
      expect(viewModel.getPlansByPeriod(0), isEmpty);

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final future = viewModel.loadPlans();

      expect(viewModel.getPlansByPeriod(0), isEmpty);

      completer.complete([]);

      await future;

      expect(viewModel.getPlansByPeriod(0), isEmpty);

      repository.completer = null;

      repository.error = Exception('Simulated failure');

      await viewModel.loadPlans();

      expect(viewModel.getPlansByPeriod(0), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 11: DISPOSE PROTECTION
  // ==========================================================

  group('US-06 ViewModel Dispose Protection', () {
    // TEST 45
    test('Load setelah dispose tidak memanggil Repository', () async {
      viewModel.dispose();

      isDisposed = true;

      await viewModel.loadPlans();

      expect(repository.getAllPlansCallCount, 0);
    });

    // TEST 46
    test('Success setelah dispose tidak mengubah state', () async {
      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final future = viewModel.loadPlans();

      viewModel.dispose();

      isDisposed = true;

      completer.complete(samplePlans);

      await future;

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(viewModel.plans, isEmpty);
    });

    // TEST 47
    test('Exception setelah dispose tidak mengubah state', () async {
      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final future = viewModel.loadPlans();

      viewModel.dispose();

      isDisposed = true;

      completer.completeError(Exception('Delayed failure'));

      await future;

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(viewModel.errorMessage, isNull);
    });

    // TEST 48
    test('Tidak ada notifikasi tambahan setelah dispose', () async {
      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      final future = viewModel.loadPlans();

      expect(notificationCount, 1);

      viewModel.dispose();

      isDisposed = true;

      completer.complete(samplePlans);

      await future;

      expect(notificationCount, 1);
    });
  });
}
