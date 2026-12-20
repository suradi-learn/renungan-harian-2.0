import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';

void main() {
  final completedAt = DateTime(2026, 12, 20, 10, 30, 45);

  // ==========================================================
  // GROUP 1: MODEL CONSTRUCTION
  // ==========================================================

  group('BibleReadingProgress Model Construction', () {
    test('membuat model bacaan belum selesai', () {
      const progress = BibleReadingProgress(day: 1, isCompleted: false);

      expect(progress.isCompleted, isFalse);
      expect(progress.completedAt, isNull);
    });

    test('membuat model bacaan selesai', () {
      final progress = BibleReadingProgress(
        day: 1,
        isCompleted: true,
        completedAt: completedAt,
      );

      expect(progress.isCompleted, isTrue);
      expect(progress.completedAt, isNotNull);
    });

    test('menyimpan nomor hari dengan benar', () {
      const progress = BibleReadingProgress(day: 150, isCompleted: false);

      expect(progress.day, 150);
    });

    test('menyimpan waktu penyelesaian dengan benar', () {
      final progress = BibleReadingProgress(
        day: 10,
        isCompleted: true,
        completedAt: completedAt,
      );

      expect(progress.completedAt, completedAt);
    });
  });

  // ==========================================================
  // GROUP 2: MODEL SERIALIZATION
  // ==========================================================

  group('BibleReadingProgress Serialization', () {
    test('status selesai dikonversi menjadi integer 1', () {
      final progress = BibleReadingProgress(
        day: 1,
        isCompleted: true,
        completedAt: completedAt,
      );

      expect(progress.toMap()['is_completed'], 1);
    });

    test('status belum selesai dikonversi menjadi integer 0', () {
      const progress = BibleReadingProgress(day: 1, isCompleted: false);

      expect(progress.toMap()['is_completed'], 0);
    });

    test('waktu penyelesaian menggunakan format ISO 8601', () {
      final progress = BibleReadingProgress(
        day: 1,
        isCompleted: true,
        completedAt: completedAt,
      );

      expect(progress.toMap()['completed_at'], completedAt.toIso8601String());
    });

    test('waktu penyelesaian null tetap null', () {
      const progress = BibleReadingProgress(day: 1, isCompleted: false);

      expect(progress.toMap()['completed_at'], isNull);
    });
  });

  // ==========================================================
  // GROUP 3: MODEL DESERIALIZATION
  // ==========================================================

  group('BibleReadingProgress Deserialization', () {
    test('membaca status selesai dari Map', () {
      final progress = BibleReadingProgress.fromMap({
        'day': 1,
        'is_completed': 1,
        'completed_at': completedAt.toIso8601String(),
      });

      expect(progress.isCompleted, isTrue);
    });

    test('membaca status belum selesai dari Map', () {
      final progress = BibleReadingProgress.fromMap({
        'day': 1,
        'is_completed': 0,
        'completed_at': null,
      });

      expect(progress.isCompleted, isFalse);
      expect(progress.completedAt, isNull);
    });

    test('membaca waktu penyelesaian dari Map', () {
      final progress = BibleReadingProgress.fromMap({
        'day': 10,
        'is_completed': 1,
        'completed_at': completedAt.toIso8601String(),
      });

      expect(progress.completedAt, completedAt);
    });
  });

  // ==========================================================
  // GROUP 4: ROUND-TRIP CONVERSION
  // ==========================================================

  group('BibleReadingProgress Round Trip', () {
    test('round-trip model bacaan selesai', () {
      final original = BibleReadingProgress(
        day: 150,
        isCompleted: true,
        completedAt: completedAt,
      );

      final restored = BibleReadingProgress.fromMap(original.toMap());

      expect(restored.day, original.day);
      expect(restored.isCompleted, original.isCompleted);
      expect(restored.completedAt, original.completedAt);
    });

    test('round-trip model bacaan belum selesai', () {
      const original = BibleReadingProgress(day: 200, isCompleted: false);

      final restored = BibleReadingProgress.fromMap(original.toMap());

      expect(restored.day, original.day);
      expect(restored.isCompleted, original.isCompleted);
      expect(restored.completedAt, isNull);
    });
  });

  // ==========================================================
  // GROUP 5: BOUNDARY DATA
  // ==========================================================

  group('BibleReadingProgress Boundary Data', () {
    test('mempertahankan nomor hari pertama', () {
      const progress = BibleReadingProgress(day: 1, isCompleted: false);

      final restored = BibleReadingProgress.fromMap(progress.toMap());

      expect(restored.day, 1);
    });

    test('mempertahankan nomor hari terakhir', () {
      final progress = BibleReadingProgress(
        day: 365,
        isCompleted: true,
        completedAt: completedAt,
      );

      final restored = BibleReadingProgress.fromMap(progress.toMap());

      expect(restored.day, 365);
      expect(restored.isCompleted, isTrue);
      expect(restored.completedAt, completedAt);
    });
  });
}
