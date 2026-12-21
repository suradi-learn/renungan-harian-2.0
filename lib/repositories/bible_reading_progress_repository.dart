import '../models/bible_reading_progress.dart';
import '../services/bible_reading_progress_service.dart';

class BibleReadingProgressRepository {
  final BibleReadingProgressService _service;

  BibleReadingProgressRepository(this._service);

  // Menandai bacaan harian sebagai selesai.
  Future<void> markCompleted(int day) {
    return _service.markCompleted(day);
  }

  // Membatalkan status penyelesaian bacaan.
  Future<void> markIncomplete(int day) {
    return _service.markIncomplete(day);
  }

  // Membaca status penyelesaian berdasarkan nomor hari.
  Future<BibleReadingProgress> getProgressByDay(int day) {
    return _service.getProgressByDay(day);
  }

  // Memeriksa apakah bacaan harian telah selesai.
  Future<bool> isCompleted(int day) {
    return _service.isCompleted(day);
  }

  // Menghapus seluruh status penyelesaian bacaan Alkitab.
  Future<void> resetAllProgress() {
    return _service.resetAllProgress();
  }

  // Mendapatkan seluruh nomor hari yang telah selesai.
  Future<Set<int>> getCompletedDays() {
    return _service.getCompletedDays();
  }
}
