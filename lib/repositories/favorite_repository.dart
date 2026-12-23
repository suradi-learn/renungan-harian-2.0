import '../models/devotional.dart';
import '../services/favorite_service.dart';

class FavoriteRepository {
  final FavoriteService _service;

  FavoriteRepository(this._service);

  // Menyimpan renungan sebagai favorit.
  Future<void> saveFavorite(Devotional devotional) {
    return _service.saveFavorite(devotional);
  }

  // Memeriksa status favorit berdasarkan ID renungan.
  Future<bool> isFavorite(int devotionalId) {
    return _service.isFavorite(devotionalId);
  }

  // Menghapus renungan dari daftar favorit.
  Future<void> removeFavorite(int devotionalId) {
    return _service.removeFavorite(devotionalId);
  }

  // Mendapatkan seluruh renungan favorit.
  Future<List<Devotional>> getFavorites() {
    return _service.getFavorites();
  }
}
