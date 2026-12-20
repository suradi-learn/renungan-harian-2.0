import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/services/bible_reading_progress_service.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

// Service untuk simulasi kegagalan penyimpanan.
class FailingProgressService extends BibleReadingProgressService {
  @override
  Future<void> markCompleted(int day) async {
    throw StateError('Simulated database failure');
  }
}

void main() {
  late FakeBibleReadingProgressService service;
  late BibleReadingProgressRepository repository;

  setUp(() {
    service = FakeBibleReadingProgressService();

    repository = BibleReadingProgressRepository(service);
  });

  // ==========================================================
  // GROUP 1: REPOSITORY INITIALIZATION
  // ==========================================================

  group('Progress Repository Initialization', () {
    test('Repository dapat diinisialisasi', () {
      expect(repository, isA<BibleReadingProgressRepository>());
    });

    test('status awal bacaan belum selesai', () async {
      final result = await repository.isCompleted(1);

      expect(result, isFalse);
    });
  });

  // ==========================================================
  // GROUP 2: COMPLETION OPERATIONS
  // ==========================================================

  group('Progress Repository Completion Operations', () {
    test('menandai bacaan selesai', () async {
      await repository.markCompleted(1);

      expect(await repository.isCompleted(1), isTrue);

      expect(await service.isCompleted(1), isTrue);
    });

    test('membatalkan status selesai', () async {
      await repository.markCompleted(1);

      await repository.markIncomplete(1);

      expect(await repository.isCompleted(1), isFalse);

      expect(await service.isCompleted(1), isFalse);
    });

    test('mengambil informasi progress', () async {
      await repository.markCompleted(10);

      final progress = await repository.getProgressByDay(10);

      expect(progress, isA<BibleReadingProgress>());
      expect(progress.day, 10);
      expect(progress.isCompleted, isTrue);
    });

    test('mengambil waktu penyelesaian', () async {
      await repository.markCompleted(20);

      final progress = await repository.getProgressByDay(20);

      final serviceProgress = await service.getProgressByDay(20);

      expect(progress.completedAt, isNotNull);

      expect(progress.completedAt, serviceProgress.completedAt);
    });
  });

  // ==========================================================
  // GROUP 3: COMPLETED DAYS
  // ==========================================================

  group('Progress Repository Completed Days', () {
    test('mengambil kumpulan hari yang selesai', () async {
      await repository.markCompleted(1);
      await repository.markCompleted(10);
      await repository.markCompleted(365);

      final completedDays = await repository.getCompletedDays();

      expect(completedDays, equals({1, 10, 365}));
    });

    test('kumpulan hari kosong ketika belum ada progress', () async {
      final completedDays = await repository.getCompletedDays();

      expect(completedDays, isEmpty);
    });

    test('mencegah duplikasi penyelesaian', () async {
      await repository.markCompleted(5);
      await repository.markCompleted(5);
      await repository.markCompleted(5);

      final completedDays = await repository.getCompletedDays();

      expect(completedDays, equals({5}));
      expect(completedDays.length, 1);
    });

    test('mempertahankan waktu penyelesaian pertama', () async {
      await repository.markCompleted(15);

      final firstProgress = await repository.getProgressByDay(15);

      await Future<void>.delayed(const Duration(milliseconds: 10));

      await repository.markCompleted(15);

      final secondProgress = await repository.getProgressByDay(15);

      expect(firstProgress.completedAt, isNotNull);

      expect(secondProgress.completedAt, firstProgress.completedAt);
    });

    test('status penyelesaian antarhari independen', () async {
      await repository.markCompleted(1);
      await repository.markCompleted(2);

      await repository.markIncomplete(1);

      expect(await repository.isCompleted(1), isFalse);

      expect(await repository.isCompleted(2), isTrue);

      expect(await repository.isCompleted(3), isFalse);

      expect(await repository.getCompletedDays(), equals({2}));
    });
  });

  // ==========================================================
  // GROUP 4: BOUNDARY TESTING
  // ==========================================================

  group('Progress Repository Boundary Testing', () {
    test('mendukung hari pertama', () async {
      await repository.markCompleted(1);

      final progress = await repository.getProgressByDay(1);

      expect(progress.day, 1);
      expect(progress.isCompleted, isTrue);
    });

    test('mendukung hari terakhir', () async {
      await repository.markCompleted(365);

      final progress = await repository.getProgressByDay(365);

      expect(progress.day, 365);
      expect(progress.isCompleted, isTrue);
    });
  });

  // ==========================================================
  // GROUP 5: ERROR HANDLING
  // ==========================================================

  group('Progress Repository Error Handling', () {
    test('meneruskan error nomor hari tidak valid', () async {
      await expectLater(
        repository.markCompleted(0),
        throwsA(isA<RangeError>()),
      );

      await expectLater(
        repository.markCompleted(366),
        throwsA(isA<RangeError>()),
      );

      await expectLater(
        repository.markIncomplete(0),
        throwsA(isA<RangeError>()),
      );

      await expectLater(
        repository.getProgressByDay(366),
        throwsA(isA<RangeError>()),
      );

      await expectLater(repository.isCompleted(-1), throwsA(isA<RangeError>()));

      expect(await repository.getCompletedDays(), isEmpty);
    });

    test('meneruskan error dari Service', () async {
      final failingRepository = BibleReadingProgressRepository(
        FailingProgressService(),
      );

      await expectLater(
        failingRepository.markCompleted(1),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Simulated database failure',
          ),
        ),
      );
    });
  });
}
