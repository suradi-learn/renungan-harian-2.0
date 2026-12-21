import 'package:flutter/foundation.dart';

import '../models/bible_reading_plan.dart';
import '../repositories/bible_reading_plan_repository.dart';
import '../repositories/bible_reading_progress_repository.dart';

enum BibleReadingPlanState { initial, loading, success, empty, error }

class BibleReadingPlanViewModel extends ChangeNotifier {
  final BibleReadingPlanRepository _repository;

  final BibleReadingProgressRepository? progressRepository;

  Set<int> _completedDays = const {};

  bool _isProgressLoaded = false;
  bool _isProgressLoading = false;
  bool _isResettingProgress = false;
  bool _progressRefreshPending = false;

  String? _progressErrorMessage;

  BibleReadingPlanViewModel(this._repository, {this.progressRepository});

  // ============================================================
  // KONSTANTA RENCANA BACAAN
  // ============================================================

  static const int _totalDays = 365;

  static const List<int> _periodEnds = [
    31,
    59,
    90,
    120,
    151,
    181,
    212,
    243,
    273,
    304,
    334,
    365,
  ];

  // ============================================================
  // PRIVATE FIELDS
  // ============================================================

  BibleReadingPlanState _state = BibleReadingPlanState.initial;

  List<BibleReadingPlan> _plans = const [];

  String? _errorMessage;

  bool _isDisposed = false;

  // ============================================================
  // PUBLIC GETTERS
  // ============================================================

  BibleReadingPlanState get state => _state;

  List<BibleReadingPlan> get plans => _plans;

  String? get errorMessage => _errorMessage;

  bool get isLoading => _state == BibleReadingPlanState.loading;

  int get totalDays => _totalDays;

  int get totalPeriods => _periodEnds.length;

  List<int> get periodEnds => _periodEnds;

  // ============================================================
  // STATE MANAGEMENT
  // ============================================================

  void _setState(BibleReadingPlanState state) {
    if (_isDisposed) return;

    _state = state;

    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;

    _setState(BibleReadingPlanState.error);
  }

  // ============================================================
  // READ: MEMUAT SELURUH SESI BACAAN
  // ============================================================

  Future<void> loadPlans() async {
    if (_isDisposed || isLoading) return;

    _errorMessage = null;

    _plans = const [];

    _setState(BibleReadingPlanState.loading);

    try {
      final result = await _repository.getAllPlans();

      if (_isDisposed) return;

      if (result.isEmpty) {
        _setState(BibleReadingPlanState.empty);

        return;
      }

      if (result.length != _totalDays) {
        _setError('Jadwal bacaan tidak lengkap.');

        return;
      }

      _plans = List<BibleReadingPlan>.unmodifiable(result);

      _setState(BibleReadingPlanState.success);
    } catch (error) {
      if (_isDisposed) return;

      debugPrint('BibleReadingPlanViewModel Load Error: $error');

      _setError('Gagal memuat rencana bacaan Alkitab.');
    }
  }

  // ============================================================
  // VALIDASI INDEKS PERIODE
  // ============================================================

  void _validatePeriodIndex(int periodIndex) {
    RangeError.checkValidIndex(periodIndex, _periodEnds, 'periodIndex');
  }

  // ============================================================
  // MENENTUKAN HARI AWAL PERIODE
  // ============================================================

  int getPeriodStartDay(int periodIndex) {
    _validatePeriodIndex(periodIndex);

    return periodIndex == 0 ? 1 : _periodEnds[periodIndex - 1] + 1;
  }

  // ============================================================
  // MENENTUKAN HARI AKHIR PERIODE
  // ============================================================

  int getPeriodEndDay(int periodIndex) {
    _validatePeriodIndex(periodIndex);

    return _periodEnds[periodIndex];
  }

  // ============================================================
  // MENGAMBIL SESI BACAAN BERDASARKAN PERIODE
  // ============================================================

  List<BibleReadingPlan> getPlansByPeriod(int periodIndex) {
    _validatePeriodIndex(periodIndex);

    if (_state != BibleReadingPlanState.success) {
      return const [];
    }

    final startDay = getPeriodStartDay(periodIndex);

    final endDay = getPeriodEndDay(periodIndex);

    return List<BibleReadingPlan>.unmodifiable(
      _plans.sublist(startDay - 1, endDay),
    );
  }

  // ============================================================
  // LIFECYCLE MANAGEMENT
  // ============================================================

  // Mengetahui ketersediaan fitur penyelesaian bacaan.
  bool get hasProgressRepository => progressRepository != null;

  // Mendapatkan kumpulan hari yang telah selesai.
  Set<int> get completedDays => _completedDays;

  // Jumlah hari bacaan yang telah selesai.
  int get completedCount => _completedDays.length;

  // Jumlah hari bacaan yang belum selesai.
  int get remainingCount => totalDays - completedCount;

  // Nilai progress dalam rentang 0.0 sampai 1.0.
  double get progressFraction => completedCount / totalDays;

  // Persentase penyelesaian seluruh bacaan.
  double get progressPercentage => progressFraction * 100;

  // Memeriksa apakah seluruh bacaan telah selesai.
  bool get isAllCompleted => _isProgressLoaded && completedCount == totalDays;

  // Menentukan hari pertama yang belum selesai.
  int? get recommendedDay {
    if (!_isProgressLoaded) {
      return null;
    }

    for (var day = 1; day <= totalDays; day++) {
      if (!_completedDays.contains(day)) {
        return day;
      }
    }

    return null;
  }

  // Mendapatkan rencana bacaan yang direkomendasikan.
  BibleReadingPlan? get recommendedPlan {
    final day = recommendedDay;

    if (day == null || _state != BibleReadingPlanState.success) {
      return null;
    }

    for (final plan in _plans) {
      if (plan.day == day) {
        return plan;
      }
    }

    return null;
  }

  // Menghitung jumlah hari selesai dalam suatu periode.
  int getCompletedCountByPeriod(int periodIndex) {
    final startDay = getPeriodStartDay(periodIndex);
    final endDay = getPeriodEndDay(periodIndex);

    return _completedDays
        .where((day) => day >= startDay && day <= endDay)
        .length;
  }

  // Status keberhasilan pembacaan progress.
  bool get isProgressLoaded => _isProgressLoaded;

  // Status proses pembacaan progress.
  bool get isProgressLoading => _isProgressLoading;

  // Status proses reset progres bacaan.
  bool get isResettingProgress => _isResettingProgress;

  // Memeriksa apakah reset progres dapat dijalankan.
  bool get canResetProgress =>
      !_isDisposed &&
      hasProgressRepository &&
      _isProgressLoaded &&
      !_isProgressLoading &&
      !_isResettingProgress;

  // Pesan kesalahan progress.
  String? get progressErrorMessage => _progressErrorMessage;

  // Memeriksa status penyelesaian berdasarkan nomor hari.
  bool isDayCompleted(int day) {
    if (day < 1 || day > 365) {
      throw RangeError.range(day, 1, 365, 'day');
    }

    return _completedDays.contains(day);
  }

  // Menghapus dan memuat kembali seluruh progres bacaan.
  Future<bool> resetAllProgress() async {
    final repository = progressRepository;

    if (repository == null || !canResetProgress) {
      return false;
    }

    _isResettingProgress = true;
    _isProgressLoaded = false;
    _progressErrorMessage = null;

    notifyListeners();

    try {
      await repository.resetAllProgress();

      if (_isDisposed) {
        return false;
      }

      final completedDays = await repository.getCompletedDays();

      if (_isDisposed) {
        return false;
      }

      if (completedDays.isNotEmpty) {
        throw StateError('Progres bacaan belum berhasil dikosongkan.');
      }

      _completedDays = Set<int>.unmodifiable(completedDays);
      _isProgressLoaded = true;

      return true;
    } catch (error) {
      if (_isDisposed) {
        return false;
      }

      _isProgressLoaded = false;
      _progressErrorMessage = 'Gagal mereset progres bacaan.';

      debugPrint('BibleReadingPlanViewModel resetAllProgress: $error');

      return false;
    } finally {
      if (!_isDisposed) {
        _isResettingProgress = false;
        notifyListeners();
      }
    }
  }

  // Memuat status penyelesaian seluruh bacaan harian.
  Future<void> loadProgress() async {
    // Mencegah konflik refresh ketika reset sedang berlangsung.
    if (_isResettingProgress) {
      return;
    }

    final repository = progressRepository;

    if (_isDisposed || repository == null) {
      return;
    }

    if (_isProgressLoading) {
      _progressRefreshPending = true;
      return;
    }

    _isProgressLoading = true;
    _isProgressLoaded = false;
    _progressErrorMessage = null;

    notifyListeners();

    try {
      final result = await repository.getCompletedDays();

      if (_isDisposed) return;

      for (final day in result) {
        if (day < 1 || day > 365) {
          throw FormatException('Nomor hari progress tidak valid: $day.');
        }
      }

      _completedDays = Set<int>.unmodifiable(result);
      _isProgressLoaded = true;
    } catch (error) {
      if (_isDisposed) return;

      _progressErrorMessage = 'Gagal memuat status penyelesaian bacaan.';

      debugPrint('BibleReadingPlanViewModel loadProgress: $error');
    } finally {
      if (!_isDisposed) {
        _isProgressLoading = false;

        if (_progressRefreshPending) {
          _progressRefreshPending = false;
          await loadProgress();
        } else {
          notifyListeners();
        }
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    super.dispose();
  }
}
