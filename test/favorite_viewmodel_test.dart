import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/repositories/favorite_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/favorite_viewmodel.dart';

import 'helpers/fake_favorite_service.dart';

const devotional = Devotional(
  id: 1,
  title: 'Percaya kepada Tuhan',
  verseReference: 'Amsal 3:5',
  verseText: 'Percayalah kepada TUHAN.',
  content: 'Isi renungan pengujian.',
  closing: 'Tetap percaya kepada Tuhan.',
  month: 11,
  day: 26,
);

void main() {
  group('US-13 Favorite Error Handling', () {
    test('FT-06A Kegagalan menyimpan tidak mengubah status favorit', () async {
      final service = FakeFavoriteService();

      final viewModel = FavoriteViewModel(FavoriteRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadFavorites();

      service.failSaving = true;

      expect(await viewModel.toggleFavorite(devotional), isFalse);

      expect(viewModel.state, FavoriteState.empty);
      expect(viewModel.favorites, isEmpty);
      expect(viewModel.isFavorite(devotional.id), isFalse);
      expect(await service.isFavorite(devotional.id), isFalse);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.isUpdating, isFalse);

      service.failSaving = false;

      expect(await viewModel.toggleFavorite(devotional), isTrue);

      expect(viewModel.isFavorite(devotional.id), isTrue);
    });

    test('FT-06B Kegagalan menghapus mempertahankan data favorit', () async {
      final service = FakeFavoriteService(initialFavorites: [devotional]);

      final viewModel = FavoriteViewModel(FavoriteRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadFavorites();

      service.failRemoving = true;

      expect(await viewModel.toggleFavorite(devotional), isFalse);

      expect(viewModel.state, FavoriteState.success);
      expect(viewModel.favorites, hasLength(1));
      expect(viewModel.isFavorite(devotional.id), isTrue);
      expect(await service.isFavorite(devotional.id), isTrue);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.isUpdating, isFalse);

      service.failRemoving = false;

      expect(await viewModel.toggleFavorite(devotional), isTrue);

      expect(viewModel.favorites, isEmpty);
    });

    test('FT-07 Gagal memuat favorit dan berhasil melakukan retry', () async {
      final service = FakeFavoriteService(initialFavorites: [devotional]);

      final viewModel = FavoriteViewModel(FavoriteRepository(service));

      addTearDown(viewModel.dispose);

      service.failLoading = true;

      await viewModel.loadFavorites();

      expect(viewModel.state, FavoriteState.error);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isLoaded, isFalse);

      service.failLoading = false;

      await viewModel.loadFavorites();

      expect(viewModel.state, FavoriteState.success);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isFavorite(devotional.id), isTrue);
      expect(viewModel.favorites, hasLength(1));
    });
  });
}
