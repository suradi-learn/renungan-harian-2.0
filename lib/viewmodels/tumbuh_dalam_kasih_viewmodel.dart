import 'package:flutter/foundation.dart';

import '../models/tumbuh_dalam_kasih.dart';
import '../repositories/tumbuh_dalam_kasih_repository.dart';

enum TumbuhDalamKasihState { initial, loading, success, empty, error }

class TumbuhDalamKasihViewModel extends ChangeNotifier {
  final TumbuhDalamKasihRepository _repository;

  TumbuhDalamKasihViewModel(this._repository);

  TumbuhDalamKasihState _state = TumbuhDalamKasihState.initial;

  List<TumbuhDalamKasih> _postingan = [];

  String? _errorMessage;

  bool _isDisposed = false;

  TumbuhDalamKasihState get state => _state;

  List<TumbuhDalamKasih> get postingan => List.unmodifiable(_postingan);

  String? get errorMessage => _errorMessage;

  Future<void> loadPostingan() async {
    if (_isDisposed || _state == TumbuhDalamKasihState.loading) {
      return;
    }

    _state = TumbuhDalamKasihState.loading;
    _errorMessage = null;
    _postingan = [];

    notifyListeners();

    try {
      final result = await _repository.getPostingan();

      if (_isDisposed) {
        return;
      }

      _postingan = result;

      if (_postingan.isEmpty) {
        _state = TumbuhDalamKasihState.empty;
      } else {
        _state = TumbuhDalamKasihState.success;
      }
    } catch (error) {
      if (_isDisposed) {
        return;
      }

      _state = TumbuhDalamKasihState.error;
      _errorMessage = 'Gagal memuat postingan.';

      debugPrint('TumbuhDalamKasihViewModel error: $error');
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
