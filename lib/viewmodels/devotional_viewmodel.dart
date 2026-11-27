import 'package:flutter/foundation.dart';

import '../models/devotional.dart';
import '../repositories/devotional_repository.dart';

enum DevotionalState { initial, loading, success, empty, error }

class DevotionalViewModel extends ChangeNotifier {
  final DevotionalRepository _repository;

  DevotionalViewModel(this._repository);

  DevotionalState _state = DevotionalState.initial;
  Devotional? _devotional;
  String? _errorMessage;
  bool _isFavorite = false;
  bool _isDisposed = false;

  DevotionalState get state => _state;
  Devotional? get devotional => _devotional;
  String? get errorMessage => _errorMessage;
  bool get isFavorite => _isFavorite;

  Future<void> loadTodayDevotional({DateTime? date}) async {
    if (_isDisposed || _state == DevotionalState.loading) {
      return;
    }

    _state = DevotionalState.loading;
    _errorMessage = null;
    _devotional = null;

    notifyListeners();

    try {
      final result = await _repository.getTodayDevotional(date: date);

      if (_isDisposed) return;

      _devotional = result;

      if (_devotional == null) {
        _state = DevotionalState.empty;
      } else {
        _state = DevotionalState.success;
      }
    } catch (error) {
      if (_isDisposed) return;

      _errorMessage = 'Gagal mengambil data renungan.';
      _state = DevotionalState.error;

      debugPrint('Gagal memuat renungan: $error');
    }

    notifyListeners();
  }

  void toggleFavorite() {
    if (_isDisposed) return;

    _isFavorite = !_isFavorite;

    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
