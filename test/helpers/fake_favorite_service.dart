import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/services/favorite_service.dart';

class FakeFavoriteService extends FavoriteService {
  final List<Devotional> _favorites = [];

  bool failLoading = false;
  bool failSaving = false;
  bool failRemoving = false;

  FakeFavoriteService({List<Devotional> initialFavorites = const []}) {
    _favorites.addAll(initialFavorites);
  }

  @override
  Future<void> saveFavorite(Devotional devotional) async {
    if (failSaving) {
      throw Exception('Simulasi kegagalan penyimpanan favorit');
    }

    if (!_favorites.any((item) => item.id == devotional.id)) {
      _favorites.insert(0, devotional);
    }
  }

  @override
  Future<bool> isFavorite(int devotionalId) async {
    return _favorites.any((item) => item.id == devotionalId);
  }

  @override
  Future<void> removeFavorite(int devotionalId) async {
    if (failRemoving) {
      throw Exception('Simulasi kegagalan penghapusan favorit');
    }

    _favorites.removeWhere((item) => item.id == devotionalId);
  }

  @override
  Future<List<Devotional>> getFavorites() async {
    if (failLoading) {
      throw Exception('Simulasi kegagalan pembacaan favorit');
    }

    return List<Devotional>.unmodifiable(_favorites);
  }

  @override
  Future<void> closeDatabase() async {}
}
