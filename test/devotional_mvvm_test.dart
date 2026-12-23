import 'package:flutter_test/flutter_test.dart';
import 'package:renungan_harian_flutter/repositories/favorite_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/favorite_viewmodel.dart';

import 'helpers/fake_favorite_service.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/services/devotional_service.dart';
import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_viewmodel.dart';

// Data renungan untuk pengujian
const sampleDevotional = Devotional(
  id: 1,
  title: 'Percaya kepada Tuhan',
  verseReference: 'Amsal 3:5',
  verseText: 'Percayalah kepada TUHAN dengan segenap hatimu.',
  content: 'Renungan untuk pengujian.',
  closing: 'Tetap percaya kepada Tuhan.',
  month: 11,
  day: 26,
);

// Service pengganti untuk pengujian tanpa internet
class FakeDevotionalService extends DevotionalService {
  final List<Devotional> data;
  final bool shouldFail;

  FakeDevotionalService({this.data = const [], this.shouldFail = false});

  @override
  Future<List<Devotional>> getDevotionals() async {
    if (shouldFail) {
      throw Exception('Simulasi kegagalan API');
    }

    return data;
  }
}

void main() {
  group('Devotional Entity', () {
    test('Konversi JSON menjadi objek Devotional', () {
      final devotional = Devotional.fromJson(sampleDevotional.toJson());

      expect(devotional.id, sampleDevotional.id);
      expect(devotional.title, sampleDevotional.title);
      expect(devotional.verseReference, sampleDevotional.verseReference);
      expect(devotional.verseText, sampleDevotional.verseText);
      expect(devotional.content, sampleDevotional.content);
      expect(devotional.closing, sampleDevotional.closing);
      expect(devotional.month, 11);
      expect(devotional.day, 26);
    });
  });

  group('Devotional Repository', () {
    test('Menemukan renungan berdasarkan tanggal', () async {
      final service = FakeDevotionalService(data: [sampleDevotional]);

      final repository = DevotionalRepository(service);

      final result = await repository.getTodayDevotional(
        date: DateTime(2026, 11, 26),
      );

      expect(result, isNotNull);
      expect(result?.title, 'Percaya kepada Tuhan');
    });

    test('Mengembalikan null jika renungan tidak ditemukan', () async {
      final service = FakeDevotionalService(data: [sampleDevotional]);

      final repository = DevotionalRepository(service);

      final result = await repository.getTodayDevotional(
        date: DateTime(2026, 11, 27),
      );

      expect(result, isNull);
    });
  });

  group('Devotional ViewModel', () {
    test('State awal adalah initial', () {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      expect(viewModel.state, DevotionalState.initial);
      expect(viewModel.devotional, isNull);
    });

    test('State berubah dari loading menjadi success', () async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
      );

      addTearDown(viewModel.dispose);

      final states = <DevotionalState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      expect(states, [DevotionalState.loading, DevotionalState.success]);

      expect(viewModel.devotional?.title, 'Percaya kepada Tuhan');
    });

    test('State berubah menjadi empty jika data tidak tersedia', () async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      expect(viewModel.state, DevotionalState.empty);
      expect(viewModel.devotional, isNull);
    });

    test('State berubah menjadi error jika Service gagal', () async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService(shouldFail: true)),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      expect(viewModel.state, DevotionalState.error);
      expect(viewModel.errorMessage, isNotNull);
    });

    test('FavoriteViewModel menyimpan dan menghapus favorit', () async {
      final service = FakeFavoriteService();

      final viewModel = FavoriteViewModel(FavoriteRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadFavorites();

      expect(viewModel.state, FavoriteState.empty);
      expect(viewModel.isFavorite(sampleDevotional.id), isFalse);

      expect(await viewModel.toggleFavorite(sampleDevotional), isTrue);

      expect(viewModel.state, FavoriteState.success);
      expect(viewModel.isFavorite(sampleDevotional.id), isTrue);
      expect(viewModel.favorites.single.id, sampleDevotional.id);
      expect(await service.isFavorite(sampleDevotional.id), isTrue);

      expect(await viewModel.toggleFavorite(sampleDevotional), isTrue);

      expect(viewModel.state, FavoriteState.empty);
      expect(viewModel.isFavorite(sampleDevotional.id), isFalse);
      expect(viewModel.favorites, isEmpty);
      expect(await service.isFavorite(sampleDevotional.id), isFalse);
    });
  });
}
