import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';
import 'package:renungan_harian_flutter/services/bible_reading_progress_service.dart';

/// Service pengujian tanpa ketergantungan database SQLite.
class FakeBibleReadingProgressService extends BibleReadingProgressService {
  final Map<int, DateTime> _completedDays = {};

  void _validateDay(int day) {
    if (day < 1 || day > 365) {
      throw RangeError.range(day, 1, 365, 'day');
    }
  }

  @override
  Future<void> markCompleted(int day) async {
    _validateDay(day);

    _completedDays.putIfAbsent(day, DateTime.now);
  }

  @override
  Future<void> markIncomplete(int day) async {
    _validateDay(day);

    _completedDays.remove(day);
  }

  @override
  Future<BibleReadingProgress> getProgressByDay(int day) async {
    _validateDay(day);

    final completedAt = _completedDays[day];

    return BibleReadingProgress(
      day: day,
      isCompleted: completedAt != null,
      completedAt: completedAt,
    );
  }

  @override
  Future<bool> isCompleted(int day) async {
    _validateDay(day);

    return _completedDays.containsKey(day);
  }

  @override
  Future<Set<int>> getCompletedDays() async {
    return Set<int>.unmodifiable(_completedDays.keys);
  }

  @override
  Future<void> resetAllProgress() async {
    _completedDays.clear();
  }

  @override
  Future<void> closeDatabase() async {
    // Tidak menggunakan koneksi database SQLite.
  }
}
