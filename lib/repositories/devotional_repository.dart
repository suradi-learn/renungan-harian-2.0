import '../models/devotional.dart';
import '../services/devotional_service.dart';

class DevotionalRepository {
  final DevotionalService _service;

  DevotionalRepository(this._service);

  // US-01: Mengambil renungan hari ini
  Future<Devotional?> getTodayDevotional({DateTime? date}) async {
    final devotionals = await _service.getDevotionals();

    final today = date ?? DateTime.now();

    for (final devotional in devotionals) {
      if (devotional.month == today.month && devotional.day == today.day) {
        return devotional;
      }
    }

    return null;
  }

  // US-02: Mengambil daftar renungan sebelumnya
  Future<List<Devotional>> getPreviousDevotionals({DateTime? date}) async {
    final devotionals = await _service.getDevotionals();

    final today = date ?? DateTime.now();
    final todayOrder = _getDayOfYear(today.month, today.day);

    final result = devotionals.where((devotional) {
      final month = devotional.month;
      final day = devotional.day;

      if (month < 1 || month > 12) {
        return false;
      }

      if (day < 1 || day > 31) {
        return false;
      }

      final validDate = DateTime.utc(2024, month, day);

      if (validDate.month != month || validDate.day != day) {
        return false;
      }

      return !(month == today.month && day == today.day);
    }).toList();

    result.sort((a, b) {
      final orderA = _getDayOfYear(a.month, a.day);
      final orderB = _getDayOfYear(b.month, b.day);

      final distanceA = (todayOrder - orderA + 366) % 366;
      final distanceB = (todayOrder - orderB + 366) % 366;

      return distanceA.compareTo(distanceB);
    });

    return result;
  }

  // Menghitung urutan tanggal dalam kalender 366 hari
  int _getDayOfYear(int month, int day) {
    final date = DateTime.utc(2024, month, day);

    return date.difference(DateTime.utc(2024, 1, 1)).inDays + 1;
  }
}
