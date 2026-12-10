import '../models/bible_reading_plan.dart';
import '../services/bible_reading_plan_service.dart';

class BibleReadingPlanRepository {
  final BibleReadingPlanService _service;

  BibleReadingPlanRepository(this._service);

  // READ: Mengambil seluruh 365 sesi bacaan Alkitab.
  Future<List<BibleReadingPlan>> getAllPlans() {
    return _service.getAllPlans();
  }

  // READ: Mengambil sesi bacaan berdasarkan nomor hari.
  Future<BibleReadingPlan> getPlanByDay(int day) {
    return _service.getPlanByDay(day);
  }
}
