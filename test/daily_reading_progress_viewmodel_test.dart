import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

// Service untuk mengendalikan operasi asynchronous dan simulasi error.
class ControlledProgressService extends FakeBibleReadingProgressService {
  Completer<void>? loadingGate;
  Completer<void>? savingGate;

  bool failLoading = false;
  bool failSaving = false;

  int savingCalls = 0;

  @override
  Future<BibleReadingProgress> getProgressByDay(int day) async {
    final gate = loadingGate;

    if (gate != null) {
      await gate.future;
    }

    if (failLoading) {
      throw StateError('Simulated progress loading failure');
    }

    return super.getProgressByDay(day);
  }

  @override
  Future<void> markCompleted(int day) async {
    savingCalls++;

    final gate = savingGate;

    if (gate != null) {
      await gate.future;
    }

    if (failSaving) {
      throw StateError('Simulated progress saving failure');
    }

    await super.markCompleted(day);
  }

  @override
  Future<void> markIncomplete(int day) async {
    savingCalls++;

    final gate = savingGate;

    if (gate != null) {
      await gate.future;
    }

    if (failSaving) {
      throw StateError('Simulated progress saving failure');
    }

    await super.markIncomplete(day);
  }
}

void main() {
  late ControlledProgressService service;
  late BibleReadingProgressRepository repository;
  late DailyReadingViewModel viewModel;

  BibleReadingPlan createPlan(int day) {
    return BibleReadingPlan(
      day: day,
      totalVerses: 31,
      oldTestament: [
        const BibleReadingChapter(book: 1, chapter: 1, verses: 31),
      ],
      newTestament: [],
    );
  }

  DailyReadingViewModel createViewModel({
    int day = 1,
    bool withProgressRepository = true,
  }) {
    final result = DailyReadingViewModel(
      BibleRepository(booksLoader: () async => []),
      plan: createPlan(day),
      progressRepository: withProgressRepository ? repository : null,
    );

    return result;
  }

  setUp(() {
    service = ControlledProgressService();

    repository = BibleReadingProgressRepository(service);

    viewModel = createViewModel();

    addTearDown(viewModel.dispose);
  });

  // ==========================================================
  // GROUP 1: INITIAL STATE
  // ==========================================================

  group('Daily Reading Progress Initial State', () {
    test('memiliki Progress Repository', () {
      expect(viewModel.hasProgressRepository, isTrue);
      expect(viewModel.progressRepository, same(repository));
    });

    test('mendukung konfigurasi tanpa Progress Repository', () async {
      final vm = createViewModel(withProgressRepository: false);

      addTearDown(vm.dispose);

      expect(vm.hasProgressRepository, isFalse);
      expect(vm.canToggleCompletion, isFalse);

      await vm.loadProgress();

      expect(vm.isProgressLoaded, isFalse);
      expect(await vm.toggleCompletion(), isFalse);
    });

    test('status awal bacaan belum selesai', () {
      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.completedAt, isNull);
    });

    test('status awal progress belum dimuat', () {
      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isProgressLoading, isFalse);
      expect(viewModel.isSavingProgress, isFalse);
      expect(viewModel.progressErrorMessage, isNull);
    });

    test('tombol belum aktif sebelum progress dimuat', () {
      expect(viewModel.canToggleCompletion, isFalse);
    });
  });

  // ==========================================================
  // GROUP 2: LOADING PROGRESS
  // ==========================================================

  group('Daily Reading Progress Loading', () {
    test('memuat status bacaan belum selesai', () async {
      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.completedAt, isNull);
    });

    test('memuat status bacaan yang telah selesai', () async {
      await service.markCompleted(1);

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.isCompleted, isTrue);
    });

    test('memuat waktu penyelesaian', () async {
      await service.markCompleted(1);

      final progress = await service.getProgressByDay(1);

      await viewModel.loadProgress();

      expect(viewModel.completedAt, progress.completedAt);
      expect(viewModel.completedAt, isNotNull);
    });

    test('mengaktifkan status loading', () async {
      service.loadingGate = Completer<void>();

      final operation = viewModel.loadProgress();

      expect(viewModel.isProgressLoading, isTrue);
      expect(viewModel.canToggleCompletion, isFalse);

      service.loadingGate!.complete();

      await operation;
    });

    test('menonaktifkan status loading setelah selesai', () async {
      await viewModel.loadProgress();

      expect(viewModel.isProgressLoading, isFalse);
      expect(viewModel.isProgressLoaded, isTrue);
    });

    test('mengaktifkan tombol setelah progress dimuat', () async {
      await viewModel.loadProgress();

      expect(viewModel.canToggleCompletion, isTrue);
    });
  });

  // ==========================================================
  // GROUP 3: COMPLETION OPERATIONS
  // ==========================================================

  group('Daily Reading Progress Completion', () {
    test('menandai bacaan selesai', () async {
      await viewModel.loadProgress();

      final result = await viewModel.toggleCompletion();

      expect(result, isTrue);
      expect(viewModel.isCompleted, isTrue);
      expect(await service.isCompleted(1), isTrue);
    });

    test('membatalkan penyelesaian bacaan', () async {
      await service.markCompleted(1);

      await viewModel.loadProgress();

      final result = await viewModel.toggleCompletion();

      expect(result, isTrue);
      expect(viewModel.isCompleted, isFalse);
      expect(await service.isCompleted(1), isFalse);
    });

    test('menyimpan waktu penyelesaian', () async {
      await viewModel.loadProgress();

      await viewModel.toggleCompletion();

      final progress = await service.getProgressByDay(1);

      expect(viewModel.completedAt, isNotNull);
      expect(viewModel.completedAt, progress.completedAt);
    });

    test('menghapus waktu penyelesaian setelah pembatalan', () async {
      await service.markCompleted(1);

      await viewModel.loadProgress();

      await viewModel.toggleCompletion();

      expect(viewModel.completedAt, isNull);
      expect(viewModel.isCompleted, isFalse);
    });

    test('status penyelesaian antarhari independen', () async {
      final secondViewModel = createViewModel(day: 2);

      addTearDown(secondViewModel.dispose);

      await viewModel.loadProgress();
      await secondViewModel.loadProgress();

      await viewModel.toggleCompletion();

      expect(viewModel.isCompleted, isTrue);
      expect(secondViewModel.isCompleted, isFalse);
      expect(await service.isCompleted(2), isFalse);
    });
  });

  // ==========================================================
  // GROUP 4: ASYNCHRONOUS OPERATIONS
  // ==========================================================

  group('Daily Reading Progress Async Safety', () {
    test('mengaktifkan status saving', () async {
      await viewModel.loadProgress();

      service.savingGate = Completer<void>();

      final operation = viewModel.toggleCompletion();

      expect(viewModel.isSavingProgress, isTrue);
      expect(viewModel.canToggleCompletion, isFalse);

      service.savingGate!.complete();

      expect(await operation, isTrue);
      expect(viewModel.isSavingProgress, isFalse);
    });

    test('mencegah operasi penyimpanan ganda', () async {
      await viewModel.loadProgress();

      service.savingGate = Completer<void>();

      final firstOperation = viewModel.toggleCompletion();

      final secondResult = await viewModel.toggleCompletion();

      expect(secondResult, isFalse);
      expect(service.savingCalls, 1);

      service.savingGate!.complete();

      expect(await firstOperation, isTrue);
      expect(viewModel.isCompleted, isTrue);
    });

    test('menolak perubahan sebelum progress dimuat', () async {
      final result = await viewModel.toggleCompletion();

      expect(result, isFalse);
      expect(service.savingCalls, 0);
      expect(await service.isCompleted(1), isFalse);
    });

    test('memberikan notifikasi kepada listener', () async {
      final notifications = <bool>[];

      viewModel.addListener(() {
        notifications.add(viewModel.isCompleted);
      });

      await viewModel.loadProgress();

      expect(notifications, isNotEmpty);

      notifications.clear();

      await viewModel.toggleCompletion();

      expect(notifications, contains(false));
      expect(notifications.last, isTrue);
    });
  });

  // ==========================================================
  // GROUP 5: ERROR HANDLING
  // ==========================================================

  group('Daily Reading Progress Error Handling', () {
    test('menangani kegagalan loading progress', () async {
      service.failLoading = true;

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.isProgressLoading, isFalse);
      expect(viewModel.canToggleCompletion, isFalse);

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

      await viewModel.loadProgress();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.progressErrorMessage, isNull);
      expect(viewModel.canToggleCompletion, isTrue);
    });

    test('menangani kegagalan penyimpanan', () async {
      await viewModel.loadProgress();

      service.failSaving = true;

      final result = await viewModel.toggleCompletion();

      expect(result, isFalse);
      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.isSavingProgress, isFalse);
      expect(viewModel.isProgressLoaded, isFalse);
      expect(viewModel.canToggleCompletion, isFalse);

      expect(
        viewModel.progressErrorMessage,
        'Gagal memperbarui status penyelesaian bacaan.',
      );

      expect(await service.isCompleted(1), isFalse);

      service.failSaving = false;

      await viewModel.loadProgress();

      expect(viewModel.canToggleCompletion, isTrue);
      expect(await viewModel.toggleCompletion(), isTrue);
    });
  });

  // ==========================================================
  // GROUP 6: VIEWMODEL LIFECYCLE
  // ==========================================================

  group('Daily Reading Progress Lifecycle', () {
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

    test('aman ketika ViewModel di-dispose saat saving', () async {
      final vm = createViewModel();

      await vm.loadProgress();

      service.savingGate = Completer<void>();

      int notifications = 0;

      vm.addListener(() {
        notifications++;
      });

      final operation = vm.toggleCompletion();

      final beforeDispose = notifications;

      vm.dispose();

      service.savingGate!.complete();

      expect(await operation, isFalse);
      expect(notifications, beforeDispose);

      // Operasi penyimpanan yang telah dimulai tetap dapat selesai.
      expect(await service.isCompleted(1), isTrue);
    });
  });
}
