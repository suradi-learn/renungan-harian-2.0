import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

// Service untuk memeriksa delegasi perintah reset.
class TrackingResetProgressService extends FakeBibleReadingProgressService {
  int resetCalls = 0;

  @override
  Future<void> resetAllProgress() async {
    resetCalls++;
    await super.resetAllProgress();
  }
}

// Service untuk simulasi kegagalan reset.
class FailingResetProgressService extends FakeBibleReadingProgressService {
  @override
  Future<void> resetAllProgress() async {
    throw StateError('Simulated progress reset failure');
  }
}

void main() {
  late TrackingResetProgressService service;
  late BibleReadingProgressRepository repository;

  setUp(() {
    service = TrackingResetProgressService();
    repository = BibleReadingProgressRepository(service);
  });

  // ==========================================================
  // GROUP 1: RESET DELEGATION
  // ==========================================================

  group('US-09 Repository Reset Delegation', () {
    test('REP-01 meneruskan reset kepada Service satu kali', () async {
      expect(service.resetCalls, 0);

      await repository.resetAllProgress();

      expect(service.resetCalls, 1);
    });
  });

  // ==========================================================
  // GROUP 2: RESET OPERATIONS
  // ==========================================================

  group('US-09 Repository Reset Operations', () {
    test('REP-02 mereset satu hari yang telah selesai', () async {
      await repository.markCompleted(1);

      expect(await repository.getCompletedDays(), equals({1}));

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);
      expect(await service.getCompletedDays(), isEmpty);
    });

    test('REP-03 mereset beberapa hari yang telah selesai', () async {
      await repository.markCompleted(1);
      await repository.markCompleted(32);
      await repository.markCompleted(183);
      await repository.markCompleted(365);

      expect(await repository.getCompletedDays(), equals({1, 32, 183, 365}));

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);

      for (final day in [1, 32, 183, 365]) {
        expect(await repository.isCompleted(day), isFalse);
      }
    });

    test('REP-04 mereset seluruh 365 hari bacaan', () async {
      for (int day = 1; day <= 365; day++) {
        await repository.markCompleted(day);
      }

      final expectedDays = Set<int>.from(
        List<int>.generate(365, (index) => index + 1),
      );

      expect(await repository.getCompletedDays(), equals(expectedDays));

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);

      for (int day = 1; day <= 365; day++) {
        expect(
          await repository.isCompleted(day),
          isFalse,
          reason: 'Hari ke-$day harus kembali belum selesai.',
        );
      }
    });

    test('REP-05 mereset progres yang masih kosong', () async {
      expect(await repository.getCompletedDays(), isEmpty);

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);
      expect(service.resetCalls, 1);
    });

    test('REP-06 reset berulang menghasilkan kondisi konsisten', () async {
      await repository.markCompleted(10);
      await repository.markCompleted(20);

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);
      expect(service.resetCalls, 3);
    });
  });

  // ==========================================================
  // GROUP 3: DATA INTEGRITY
  // ==========================================================

  group('US-09 Repository Reset Data Integrity', () {
    test('REP-07 status bacaan kembali belum selesai', () async {
      await repository.markCompleted(100);

      final beforeReset = await repository.getProgressByDay(100);

      expect(beforeReset.isCompleted, isTrue);

      await repository.resetAllProgress();

      final afterReset = await repository.getProgressByDay(100);

      expect(afterReset.day, 100);
      expect(afterReset.isCompleted, isFalse);
      expect(await repository.isCompleted(100), isFalse);
    });

    test('REP-08 timestamp penyelesaian kembali kosong', () async {
      await repository.markCompleted(200);

      final beforeReset = await repository.getProgressByDay(200);

      expect(beforeReset.completedAt, isNotNull);

      await repository.resetAllProgress();

      final afterReset = await repository.getProgressByDay(200);

      expect(afterReset.completedAt, isNull);
      expect(afterReset.isCompleted, isFalse);
    });
  });

  // ==========================================================
  // GROUP 4: ERROR HANDLING
  // ==========================================================

  group('US-09 Repository Reset Error Handling', () {
    test('REP-09 meneruskan exception reset dari Service', () async {
      final failingService = FailingResetProgressService();

      final failingRepository = BibleReadingProgressRepository(failingService);

      await failingRepository.markCompleted(1);

      await expectLater(
        failingRepository.resetAllProgress(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Simulated progress reset failure',
          ),
        ),
      );

      expect(await failingRepository.getCompletedDays(), equals({1}));
    });
  });

  // ==========================================================
  // GROUP 5: POST-RESET OPERATIONS
  // ==========================================================

  group('US-09 Repository Post-Reset Operations', () {
    test('REP-10 bacaan dapat ditandai selesai kembali', () async {
      await repository.markCompleted(1);
      await repository.markCompleted(365);

      await repository.resetAllProgress();

      expect(await repository.getCompletedDays(), isEmpty);

      await repository.markCompleted(1);

      final progress = await repository.getProgressByDay(1);

      expect(progress.day, 1);
      expect(progress.isCompleted, isTrue);
      expect(progress.completedAt, isNotNull);

      expect(await repository.getCompletedDays(), equals({1}));
      expect(await repository.isCompleted(365), isFalse);
    });
  });
}
