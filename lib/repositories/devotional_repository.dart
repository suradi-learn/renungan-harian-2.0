import '../models/devotional.dart';
import '../services/devotional_service.dart';

class DevotionalRepository {
  final DevotionalService _service;

  DevotionalRepository(this._service);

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
}
