import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

import 'bible_reading_plan_viewmodel_test.dart'
    show FakeBibleReadingPlanRepository, createSamplePlans;

import 'helpers/fake_bible_reading_progress_service.dart';

// Service untuk mengendalikan proses reset dan pembacaan progres.
class ControlledStatisticsProgressService
    extends FakeBibleReadingProgressService {
  Completer<void>? resetGate;

  bool failReset = false;
  bool failLoading = false;
  bool skipReset = false;

  int resetCalls = 0;
  int loadingCalls = 0;

  @override
  Future<void> resetAllProgress() async {
    resetCalls++;

    final gate = resetGate;

    if (gate != null) {
      await gate.future;
    }

    if (failReset) {
      throw StateError('Simulated reset failure');
    }

    if (!skipReset) {
      await super.resetAllProgress();
    }
  }

  @override
  Future<Set<int>> getCompletedDays() async {
    loadingCalls++;

    if (failLoading) {
      throw StateError('Simulated progress reading failure');
    }

    return super.getCompletedDays();
  }
}

void main() {
  late ControlledStatisticsProgressService service;
  late BibleReadingProgressRepository progressRepository;
  late FakeBibleReadingPlanRepository planRepository;
  late BibleReadingPlanViewModel viewModel;
  late bool isDisposed;

  Iterable<int> firstDays(int count) {
    return List<int>.generate(count, (index) => index + 1);
  }

  Future<void> completeDays(Iterable<int> days) async {
    for (final day in days) {
      await service.markCompleted(day);
    }

    await viewModel.loadProgress();
  }

  setUp(() {
    service = ControlledStatisticsProgressService();

    progressRepository = BibleReadingProgressRepository(service);

    planRepository = FakeBibleReadingPlanRepository()
      ..result = createSamplePlans();

    viewModel = BibleReadingPlanViewModel(
      planRepository,
      progressRepository: progressRepository,
    );

    isDisposed = false;
  });

  tearDown(() {
    if (!isDisposed) {
      viewModel.dispose();
    }
  });

  // ==========================================================
  // GROUP 1: COMPLETION STATISTICS
  // ==========================================================

  group('US-09 Completion Statistics', () {
    test('VM-01 jumlah hari selesai pada kondisi awal', () {
      expect(viewModel.completedCount, 0);
      expect(viewModel.isProgressLoaded, isFalse);
    });

    test('VM-02 jumlah hari tersisa pada kondisi awal', () {
      expect(viewModel.remainingCount, 365);
    });

    test('VM-03 menghitung jumlah hari selesai sebagian', () async {
      await completeDays([1, 10, 32, 183, 365]);

      expect(viewModel.completedCount, 5);
      expect(viewModel.isProgressLoaded, isTrue);
    });

    test('VM-04 menghitung jumlah hari tersisa sebagian', () async {
      await completeDays(firstDays(100));

      expect(viewModel.completedCount, 100);
      expect(viewModel.remainingCount, 265);
    });

    test('VM-05 menghitung statistik seluruh 365 hari', () async {
      await completeDays(firstDays(365));

      expect(viewModel.completedCount, 365);
      expect(viewModel.remainingCount, 0);
    });
  });

  // ==========================================================
  // GROUP 2: PROGRESS CALCULATION
  // ==========================================================

  group('US-09 Progress Calculation', () {
    test('VM-06 progress fraction pada kondisi kosong', () async {
      await viewModel.loadProgress();

      expect(viewModel.progressFraction, 0.0);
      expect(viewModel.progressPercentage, 0.0);
    });

    test('VM-07 progress fraction setelah satu hari selesai', () async {
      await completeDays([1]);

      expect(viewModel.progressFraction, closeTo(1 / 365, 0.0000001));

      expect(viewModel.progressPercentage.toStringAsFixed(2), '0.27');
    });

    test('VM-08 menghitung persentase progres sebagian', () async {
      const expectedPercentages = <int, String>{
        31: '8.49',
        182: '49.86',
        183: '50.14',
        260: '71.23',
      };

      for (final entry in expectedPercentages.entries) {
        await completeDays(firstDays(entry.key));

        expect(
          viewModel.progressPercentage.toStringAsFixed(2),
          entry.value,
          reason: 'Persentase untuk ${entry.key} hari selesai.',
        );
      }
    });

    test('VM-09 persentase ketika 364 hari selesai', () async {
      await completeDays(firstDays(364));

      expect(viewModel.progressPercentage.toStringAsFixed(2), '99.73');

      expect(viewModel.progressFraction, lessThan(1.0));
    });

    test('VM-10 progres mencapai 100 persen', () async {
      await completeDays(firstDays(365));

      expect(viewModel.progressFraction, 1.0);
      expect(viewModel.progressPercentage, 100.0);

      expect(viewModel.progressPercentage.toStringAsFixed(2), '100.00');
    });
  });

  // ==========================================================
  // GROUP 3: READING RECOMMENDATION
  // ==========================================================

  group('US-09 Reading Recommendation', () {
    test('VM-11 rekomendasi belum tersedia sebelum loading', () {
      expect(viewModel.recommendedDay, isNull);
      expect(viewModel.recommendedPlan, isNull);
    });

    test('VM-12 rekomendasi Hari ke-1 pada progres kosong', () async {
      await viewModel.loadProgress();

      expect(viewModel.recommendedDay, 1);
    });

    test('VM-13 rekomendasi setelah hari berurutan selesai', () async {
      await completeDays(firstDays(30));

      expect(viewModel.recommendedDay, 31);
    });

    test('VM-14 merekomendasikan hari pertama yang terlewat', () async {
      await completeDays([1, 2, 4, 5, 100, 365]);

      expect(viewModel.recommendedDay, 3);
    });

    test('VM-15 rekomendasi Hari ke-365', () async {
      await completeDays(firstDays(364));

      expect(viewModel.recommendedDay, 365);
    });

    test('VM-16 rekomendasi kosong ketika semua selesai', () async {
      await viewModel.loadPlans();
      await completeDays(firstDays(365));

      expect(viewModel.recommendedDay, isNull);
      expect(viewModel.recommendedPlan, isNull);
    });

    test('VM-17 recommendedPlan sesuai hari rekomendasi', () async {
      await completeDays([1, 2, 4]);

      expect(viewModel.recommendedDay, 3);
      expect(viewModel.recommendedPlan, isNull);

      await viewModel.loadPlans();

      expect(viewModel.state, BibleReadingPlanState.success);
      expect(viewModel.recommendedPlan, isNotNull);
      expect(viewModel.recommendedPlan!.day, 3);

      expect(viewModel.recommendedPlan, same(viewModel.plans[2]));
    });
  });

  // ==========================================================
  // GROUP 4: PERIOD PROGRESS
  // ==========================================================

  group('US-09 Period Progress', () {
    test('VM-18 seluruh periode kosong pada kondisi awal', () async {
      await viewModel.loadProgress();

      for (var period = 0; period < 12; period++) {
        expect(viewModel.getCompletedCountByPeriod(period), 0);
      }
    });

    test('VM-19 menghitung progres sebagian Periode 1', () async {
      await completeDays([1, 10, 20, 31]);

      expect(viewModel.getCompletedCountByPeriod(0), 4);
      expect(viewModel.getCompletedCountByPeriod(1), 0);
    });

    test('VM-20 menghitung progres penuh Periode 1', () async {
      await completeDays(firstDays(31));

      expect(viewModel.getCompletedCountByPeriod(0), 31);
      expect(viewModel.getCompletedCountByPeriod(1), 0);
    });

    test('VM-21 menghitung batas antarperiode', () async {
      await completeDays([31, 32, 59, 60]);

      expect(viewModel.getCompletedCountByPeriod(0), 1);
      expect(viewModel.getCompletedCountByPeriod(1), 2);
      expect(viewModel.getCompletedCountByPeriod(2), 1);
    });

    test('VM-22 menghitung progres Periode 12', () async {
      await completeDays([334, 335, 350, 365]);

      expect(viewModel.getCompletedCountByPeriod(10), 1);
      expect(viewModel.getCompletedCountByPeriod(11), 3);
    });

    test('VM-23 konsistensi seluruh 12 periode', () async {
      await completeDays(firstDays(365));

      const expectedCounts = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

      var total = 0;

      for (var period = 0; period < 12; period++) {
        final count = viewModel.getCompletedCountByPeriod(period);

        expect(count, expectedCounts[period]);

        total += count;
      }

      expect(total, 365);
      expect(total, viewModel.completedCount);

      expect(
        () => viewModel.getCompletedCountByPeriod(-1),
        throwsA(isA<RangeError>()),
      );

      expect(
        () => viewModel.getCompletedCountByPeriod(12),
        throwsA(isA<RangeError>()),
      );
    });
  });

  // ==========================================================
  // GROUP 5: READING ACHIEVEMENT
  // ==========================================================

  group('US-09 Reading Achievement', () {
    test('VM-24 pencapaian belum aktif sebelum loading', () {
      expect(viewModel.isAllCompleted, isFalse);
    });

    test('VM-25 pencapaian belum aktif pada 364 hari', () async {
      await completeDays(firstDays(364));

      expect(viewModel.isAllCompleted, isFalse);
    });

    test('VM-26 pencapaian aktif dan dapat kembali nonaktif', () async {
      await completeDays(firstDays(365));

      expect(viewModel.isAllCompleted, isTrue);

      await service.markIncomplete(183);
      await viewModel.loadProgress();

      expect(viewModel.isAllCompleted, isFalse);
      expect(viewModel.completedCount, 364);
      expect(viewModel.recommendedDay, 183);
    });
  });

  // ==========================================================
  // GROUP 6: RESET PROGRESS STATE MANAGEMENT
  // ==========================================================

  group('US-09 Reset Progress State Management', () {
    test('VM-27 reset ditolak tanpa Progress Repository', () async {
      final vm = BibleReadingPlanViewModel(planRepository);

      addTearDown(vm.dispose);

      expect(vm.canResetProgress, isFalse);
      expect(await vm.resetAllProgress(), isFalse);
      expect(service.resetCalls, 0);
    });

    test('VM-28 reset ditolak sebelum progres dimuat', () async {
      expect(viewModel.canResetProgress, isFalse);
      expect(await viewModel.resetAllProgress(), isFalse);
      expect(service.resetCalls, 0);
    });

    test('VM-29 reset tersedia setelah progres dimuat', () async {
      await viewModel.loadProgress();

      expect(viewModel.canResetProgress, isTrue);
      expect(viewModel.isResettingProgress, isFalse);
    });

    test('VM-30 reset mengembalikan statistik ke nol', () async {
      await completeDays(firstDays(100));

      final notifications = <bool>[];

      viewModel.addListener(() {
        notifications.add(viewModel.isResettingProgress);
      });

      expect(await viewModel.resetAllProgress(), isTrue);

      expect(viewModel.completedCount, 0);
      expect(viewModel.remainingCount, 365);
      expect(viewModel.progressFraction, 0.0);
      expect(viewModel.progressPercentage, 0.0);
      expect(viewModel.completedDays, isEmpty);
      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.canResetProgress, isTrue);
      expect(viewModel.progressErrorMessage, isNull);

      expect(notifications, equals([true, false]));
    });

    test('VM-31 reset mengembalikan rekomendasi Hari ke-1', () async {
      await viewModel.loadPlans();
      await completeDays(firstDays(100));

      expect(viewModel.recommendedDay, 101);

      expect(await viewModel.resetAllProgress(), isTrue);

      expect(viewModel.recommendedDay, 1);
      expect(viewModel.recommendedPlan!.day, 1);
      expect(viewModel.plans.length, 365);
    });

    test('VM-32 reset mengosongkan seluruh progres periode', () async {
      await completeDays(firstDays(365));

      expect(await viewModel.resetAllProgress(), isTrue);

      for (var period = 0; period < 12; period++) {
        expect(viewModel.getCompletedCountByPeriod(period), 0);
      }
    });

    test('VM-33 reset menonaktifkan pencapaian 365 hari', () async {
      await completeDays(firstDays(365));

      expect(viewModel.isAllCompleted, isTrue);

      expect(await viewModel.resetAllProgress(), isTrue);

      expect(viewModel.isAllCompleted, isFalse);
      expect(viewModel.recommendedDay, 1);
    });

    test('VM-34 mencegah reset berulang secara bersamaan', () async {
      await completeDays([1, 2, 3]);

      final gate = Completer<void>();
      service.resetGate = gate;

      final operation = viewModel.resetAllProgress();

      try {
        expect(viewModel.isResettingProgress, isTrue);
        expect(viewModel.isProgressLoaded, isFalse);
        expect(viewModel.canResetProgress, isFalse);

        expect(await viewModel.resetAllProgress(), isFalse);
        expect(service.resetCalls, 1);
      } finally {
        gate.complete();
        await operation;
      }

      expect(await operation, isTrue);
      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.canResetProgress, isTrue);
      expect(viewModel.completedDays, isEmpty);
    });
  });

  // ==========================================================
  // GROUP 7: ERROR HANDLING AND RECOVERY
  // ==========================================================

  group('US-09 Error Handling and Recovery', () {
    test('VM-35 menangani kegagalan reset', () async {
      await completeDays([1, 2, 3]);

      service.failReset = true;

      expect(await viewModel.resetAllProgress(), isFalse);

      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.canResetProgress, isFalse);
      expect(viewModel.recommendedDay, isNull);

      expect(viewModel.progressErrorMessage, 'Gagal mereset progres bacaan.');

      expect(await service.getCompletedDays(), equals({1, 2, 3}));
    });

    test('VM-36 menangani kegagalan pembacaan ulang', () async {
      await completeDays([1, 2, 3]);

      service.failLoading = true;

      expect(await viewModel.resetAllProgress(), isFalse);

      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.canResetProgress, isFalse);

      expect(viewModel.progressErrorMessage, 'Gagal mereset progres bacaan.');

      service.failLoading = false;

      // Penghapusan berhasil, tetapi verifikasi awal gagal.
      expect(await service.getCompletedDays(), isEmpty);

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.completedCount, 0);
      expect(viewModel.recommendedDay, 1);
      expect(viewModel.progressErrorMessage, isNull);
    });

    test('VM-37 memulihkan progres setelah kegagalan reset', () async {
      await completeDays([1, 2, 3]);

      service.failReset = true;

      expect(await viewModel.resetAllProgress(), isFalse);
      expect(viewModel.progressErrorMessage, isNotNull);

      service.failReset = false;

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.completedCount, 3);
      expect(viewModel.recommendedDay, 4);
      expect(viewModel.progressErrorMessage, isNull);
      expect(viewModel.canResetProgress, isTrue);

      expect(await viewModel.resetAllProgress(), isTrue);
      expect(viewModel.completedCount, 0);
    });

    test('VM-38 mendeteksi data belum kosong setelah reset', () async {
      await completeDays([1, 2, 3]);

      service.skipReset = true;

      expect(await viewModel.resetAllProgress(), isFalse);

      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.canResetProgress, isFalse);

      expect(viewModel.progressErrorMessage, 'Gagal mereset progres bacaan.');

      expect(await service.getCompletedDays(), equals({1, 2, 3}));
    });
  });

  // ==========================================================
  // GROUP 8: ASYNCHRONOUS LIFECYCLE
  // ==========================================================

  group('US-09 Asynchronous Lifecycle', () {
    test('VM-39 mencegah refresh selama reset berlangsung', () async {
      await completeDays([1, 2, 3]);

      final initialLoadingCalls = service.loadingCalls;

      final gate = Completer<void>();
      service.resetGate = gate;

      final operation = viewModel.resetAllProgress();

      try {
        expect(viewModel.isResettingProgress, isTrue);

        await viewModel.loadProgress();

        expect(service.loadingCalls, initialLoadingCalls);
        expect(viewModel.isProgressLoading, isFalse);
      } finally {
        gate.complete();
        await operation;
      }

      expect(await operation, isTrue);

      // Satu pembacaan tambahan untuk verifikasi hasil reset.
      expect(service.loadingCalls, initialLoadingCalls + 1);
      expect(viewModel.completedDays, isEmpty);
      expect(viewModel.isProgressLoaded, isTrue);
    });

    test('VM-40 aman ketika dispose selama reset', () async {
      await completeDays([1, 2, 3]);

      var notifications = 0;

      viewModel.addListener(() {
        notifications++;
      });

      final gate = Completer<void>();
      service.resetGate = gate;

      final operation = viewModel.resetAllProgress();

      final beforeDispose = notifications;

      viewModel.dispose();
      isDisposed = true;

      gate.complete();

      expect(await operation, isFalse);
      expect(notifications, beforeDispose);
      expect(viewModel.canResetProgress, isFalse);
    });
  });
}
