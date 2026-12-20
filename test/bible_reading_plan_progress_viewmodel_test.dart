import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_plan_repository.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

// Service untuk mengendalikan proses loading progress.
class ControlledPlanProgressService extends FakeBibleReadingProgressService {
  Completer<void>? loadingGate;

  bool failLoading = false;

  int loadingCalls = 0;

  @override
  Future<Set<int>> getCompletedDays() async {
    loadingCalls++;

    if (failLoading) {
      throw StateError('Simulated progress loading failure');
    }

    final snapshot = await super.getCompletedDays();

    final gate = loadingGate;

    if (gate != null) {
      await gate.future;
    }

    return snapshot;
  }
}

void main() {
  late ControlledPlanProgressService service;
  late BibleReadingProgressRepository repository;
  late BibleReadingPlanViewModel viewModel;

  BibleReadingPlanViewModel createViewModel({
    bool withProgressRepository = true,
  }) {
    return BibleReadingPlanViewModel(
      BibleReadingPlanRepository(BibleReadingPlanService()),
      progressRepository: withProgressRepository ? repository : null,
    );
  }

  setUp(() {
    service = ControlledPlanProgressService();

    repository = BibleReadingProgressRepository(service);

    viewModel = createViewModel();

    addTearDown(viewModel.dispose);
  });

  // ==========================================================
  // GROUP 1: INITIAL STATE
  // ==========================================================

  group('Reading Plan Progress Initial State', () {
    test('memiliki Progress Repository', () {
      expect(viewModel.hasProgressRepository, isTrue);

      expect(viewModel.progressRepository, same(repository));
    });

    test('mendukung konfigurasi tanpa Progress Repository', () async {
      final vm = createViewModel(withProgressRepository: false);

      addTearDown(vm.dispose);

      expect(vm.hasProgressRepository, isFalse);

      await vm.loadProgress();

      expect(vm.isProgressLoaded, isFalse);
      expect(vm.completedDays, isEmpty);
    });

    test('kumpulan hari selesai awal kosong', () {
      expect(viewModel.completedDays, isEmpty);
    });

    test('status awal progress belum dimuat', () {
      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isProgressLoading, isFalse);
      expect(viewModel.progressErrorMessage, isNull);
    });
  });

  // ==========================================================
  // GROUP 2: LOADING PROGRESS
  // ==========================================================

  group('Reading Plan Progress Loading', () {
    test('memuat progress kosong', () async {
      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.completedDays, isEmpty);
      expect(viewModel.isProgressLoading, isFalse);
    });

    test('memuat satu hari selesai', () async {
      await service.markCompleted(1);

      await viewModel.loadProgress();

      expect(viewModel.completedDays, equals({1}));
    });

    test('memuat beberapa hari selesai', () async {
      await service.markCompleted(1);
      await service.markCompleted(50);
      await service.markCompleted(150);
      await service.markCompleted(365);

      await viewModel.loadProgress();

      expect(viewModel.completedDays, equals({1, 50, 150, 365}));
    });

    test('mendeteksi hari yang sudah selesai', () async {
      await service.markCompleted(10);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(10), isTrue);
    });

    test('mendeteksi hari yang belum selesai', () async {
      await service.markCompleted(10);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(11), isFalse);
    });
  });

  // ==========================================================
  // GROUP 3: DATA VALIDATION
  // ==========================================================

  group('Reading Plan Progress Data Validation', () {
    test('mendukung hari pertama dan terakhir', () async {
      await service.markCompleted(1);
      await service.markCompleted(365);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(1), isTrue);
      expect(viewModel.isDayCompleted(365), isTrue);
    });

    test('menolak nomor hari tidak valid', () {
      expect(() => viewModel.isDayCompleted(0), throwsA(isA<RangeError>()));

      expect(() => viewModel.isDayCompleted(366), throwsA(isA<RangeError>()));

      expect(() => viewModel.isDayCompleted(-1), throwsA(isA<RangeError>()));
    });

    test('kumpulan progress tidak dapat dimodifikasi langsung', () async {
      await service.markCompleted(1);

      await viewModel.loadProgress();

      expect(
        () => viewModel.completedDays.add(2),
        throwsA(isA<UnsupportedError>()),
      );

      expect(
        () => viewModel.completedDays.remove(1),
        throwsA(isA<UnsupportedError>()),
      );

      expect(viewModel.completedDays, equals({1}));
    });
  });

  // ==========================================================
  // GROUP 4: PROGRESS REFRESH
  // ==========================================================

  group('Reading Plan Progress Refresh', () {
    test('mengaktifkan status loading', () async {
      service.loadingGate = Completer<void>();

      final operation = viewModel.loadProgress();

      expect(viewModel.isProgressLoading, isTrue);
      expect(viewModel.isProgressLoaded, isFalse);

      service.loadingGate!.complete();

      await operation;

      expect(viewModel.isProgressLoading, isFalse);
      expect(viewModel.isProgressLoaded, isTrue);
    });

    test('memperbarui progress setelah penyelesaian', () async {
      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(10), isFalse);

      await service.markCompleted(10);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(10), isTrue);
    });

    test('memperbarui progress setelah pembatalan', () async {
      await service.markCompleted(10);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(10), isTrue);

      await service.markIncomplete(10);

      await viewModel.loadProgress();

      expect(viewModel.isDayCompleted(10), isFalse);
    });

    test('memberikan notifikasi kepada listener', () async {
      final notifications = <bool>[];

      viewModel.addListener(() {
        notifications.add(viewModel.isProgressLoading);
      });

      await viewModel.loadProgress();

      expect(notifications, contains(true));
      expect(notifications.last, isFalse);
      expect(viewModel.isProgressLoaded, isTrue);
    });

    test('menangani permintaan refresh bersamaan', () async {
      await service.markCompleted(1);

      service.loadingGate = Completer<void>();

      final firstOperation = viewModel.loadProgress();

      // Memberikan kesempatan kepada Service mengambil snapshot awal.
      await Future<void>.delayed(Duration.zero);

      expect(service.loadingCalls, 1);

      // Data berubah ketika proses loading pertama masih berlangsung.
      await service.markCompleted(2);

      await viewModel.loadProgress();

      expect(service.loadingCalls, 1);

      service.loadingGate!.complete();

      await firstOperation;

      // Refresh berikutnya harus mengambil data terbaru.
      expect(service.loadingCalls, 2);
      expect(viewModel.completedDays, equals({1, 2}));
      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.isProgressLoading, isFalse);
    });
  });

  // ==========================================================
  // GROUP 5: ERROR HANDLING
  // ==========================================================

  group('Reading Plan Progress Error Handling', () {
    test('menangani kegagalan loading', () async {
      service.failLoading = true;

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isProgressLoading, isFalse);

      expect(
        viewModel.progressErrorMessage,
        'Gagal memuat status penyelesaian bacaan.',
      );
    });

    test('memulihkan loading setelah error', () async {
      service.failLoading = true;

      await viewModel.loadProgress();

      expect(viewModel.progressErrorMessage, isNotNull);

      service.failLoading = false;

      await service.markCompleted(5);

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.progressErrorMessage, isNull);
      expect(viewModel.completedDays, equals({5}));
    });
  });

  // ==========================================================
  // GROUP 6: VIEWMODEL LIFECYCLE
  // ==========================================================

  group('Reading Plan Progress Lifecycle', () {
    test('aman ketika ViewModel di-dispose saat loading', () async {
      final vm = createViewModel();

      service.loadingGate = Completer<void>();

      int notifications = 0;

      vm.addListener(() {
        notifications++;
      });

      final operation = vm.loadProgress();

      final beforeDispose = notifications;

      vm.dispose();

      service.loadingGate!.complete();

      await operation;

      expect(notifications, beforeDispose);
    });
  });
}
