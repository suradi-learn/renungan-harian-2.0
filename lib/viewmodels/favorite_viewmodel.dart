import 'package:flutter/foundation.dart';

import '../models/devotional.dart';
import '../repositories/favorite_repository.dart';

enum FavoriteState { initial, loading, success, empty, error }

class FavoriteViewModel extends ChangeNotifier {
  final FavoriteRepository _repository;

  FavoriteViewModel(this._repository);

  FavoriteState _state = FavoriteState.initial;

  List<Devotional> _favorites = const [];

  String? _errorMessage;

  bool _isUpdating = false;
  bool _isDisposed = false;

  FavoriteState get state => _state;

  List<Devotional> get favorites => _favorites;

  String? get errorMessage => _errorMessage;

  bool get isLoading => _state == FavoriteState.loading;

  bool get isUpdating => _isUpdating;

  bool get isBusy => isLoading || isUpdating;

  bool get isLoaded =>
      _state == FavoriteState.success || _state == FavoriteState.empty;

  // Memeriksa status favorit berdasarkan ID renungan.
  bool isFavorite(int devotionalId) {
    return _favorites.any((devotional) => devotional.id == devotionalId);
  }

  // Memuat seluruh renungan favorit dari database.
  Future<void> loadFavorites() async {
    if (_isDisposed || isBusy) {
      return;
    }

    _state = FavoriteState.loading;
    _errorMessage = null;

    notifyListeners();

    try {
      final favorites = await _repository.getFavorites();

      if (_isDisposed) {
        return;
      }

      _favorites = List<Devotional>.unmodifiable(favorites);

      _state = _favorites.isEmpty ? FavoriteState.empty : FavoriteState.success;
    } catch (error) {
      if (_isDisposed) {
        return;
      }

      _state = FavoriteState.error;
      _errorMessage = 'Gagal memuat Renungan Favorit.';

      debugPrint('FavoriteViewModel loadFavorites: $error');
    }

    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Menambahkan atau menghapus renungan dari daftar favorit.
  Future<bool> toggleFavorite(Devotional devotional) async {
    if (_isDisposed || isBusy || !isLoaded) {
      return false;
    }

    final wasFavorite = isFavorite(devotional.id);

    _isUpdating = true;
    _errorMessage = null;

    notifyListeners();

    try {
      if (wasFavorite) {
        await _repository.removeFavorite(devotional.id);
      } else {
        await _repository.saveFavorite(devotional);
      }

      if (_isDisposed) {
        return false;
      }

      if (wasFavorite) {
        _favorites = List<Devotional>.unmodifiable(
          _favorites.where((item) => item.id != devotional.id),
        );
      } else {
        _favorites = List<Devotional>.unmodifiable([devotional, ..._favorites]);
      }

      _state = _favorites.isEmpty ? FavoriteState.empty : FavoriteState.success;

      return true;
    } catch (error) {
      if (_isDisposed) {
        return false;
      }

      _errorMessage = 'Gagal memperbarui Renungan Favorit';

      debugPrint('FavoriteViewModel toggleFavorite: $error');

      return false;
    } finally {
      if (!_isDisposed) {
        _isUpdating = false;

        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    super.dispose();
  }
}
