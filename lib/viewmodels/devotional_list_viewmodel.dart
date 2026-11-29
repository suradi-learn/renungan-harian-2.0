import 'package:flutter/foundation.dart';

import '../models/devotional.dart';
import '../repositories/devotional_repository.dart';

enum DevotionalListState { initial, loading, success, empty, error }

class DevotionalListViewModel extends ChangeNotifier {
  final DevotionalRepository _repository;

  DevotionalListViewModel(this._repository);

  DevotionalListState _state = DevotionalListState.initial;

  List<Devotional> _devotionals = [];

  String? _errorMessage;

  bool _isDisposed = false;

  DevotionalListState get state => _state;

  List<Devotional> get devotionals => List.unmodifiable(_devotionals);

  String? get errorMessage => _errorMessage;

  Future<void> loadPreviousDevotionals({DateTime? date}) async {
    if (_state == DevotionalListState.loading || _isDisposed) {
      return;
    }

    _state = DevotionalListState.loading;
    _errorMessage = null;
    _devotionals = [];

    notifyListeners();

    try {
      final result = await _repository.getPreviousDevotionals(date: date);

      if (_isDisposed) return;

      _devotionals = result;

      if (_devotionals.isEmpty) {
        _state = DevotionalListState.empty;
      } else {
        _state = DevotionalListState.success;
      }
    } catch (error) {
      if (_isDisposed) return;

      _errorMessage = 'Gagal mengambil daftar renungan.';
      _state = DevotionalListState.error;

      debugPrint('DevotionalListViewModel Error: $error');
    }

    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
