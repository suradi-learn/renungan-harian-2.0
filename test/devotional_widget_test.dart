import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:renungan_harian_flutter/repositories/favorite_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/favorite_viewmodel.dart';

import 'helpers/fake_favorite_service.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_viewmodel.dart';

import 'devotional_mvvm_test.dart' show FakeDevotionalService, sampleDevotional;

// Service untuk menguji kegagalan API dan proses retry
class RetryDevotionalService extends FakeDevotionalService {
  int requestCount = 0;

  @override
  Future<List<Devotional>> getDevotionals() async {
    requestCount++;

    if (requestCount == 1) {
      throw Exception('Simulasi kegagalan API');
    }

    final today = DateTime.now();

    return [
      Devotional(
        id: sampleDevotional.id,
        title: sampleDevotional.title,
        verseReference: sampleDevotional.verseReference,
        verseText: sampleDevotional.verseText,
        content: sampleDevotional.content,
        closing: sampleDevotional.closing,
        month: today.month,
        day: today.day,
      ),
    ];
  }
}

// Membuat widget pengujian dengan Provider
Widget buildTestApp(DevotionalViewModel viewModel) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<DevotionalViewModel>.value(value: viewModel),
      ChangeNotifierProvider<FavoriteViewModel>(
        create: (_) =>
            FavoriteViewModel(FavoriteRepository(FakeFavoriteService()))
              ..loadFavorites(),
      ),
    ],
    child: const MaterialApp(home: DevotionalScreen()),
  );
}

void main() {
  group('Devotional Consumer Widget', () {
    // TEST 1: Kondisi awal
    testWidgets('Consumer menampilkan indikator loading pada kondisi awal', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await tester.pumpWidget(buildTestApp(viewModel));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 2: Data renungan berhasil dimuat
    testWidgets(
      'Consumer menampilkan seluruh data renungan setelah berhasil dimuat',
      (tester) async {
        final viewModel = DevotionalViewModel(
          DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
        );

        addTearDown(viewModel.dispose);

        await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

        await tester.pumpWidget(buildTestApp(viewModel));

        await tester.pumpAndSettle();

        // Judul halaman
        expect(find.text('Renungan Harian'), findsOneWidget);

        // Judul renungan
        expect(find.text(sampleDevotional.title), findsOneWidget);

        // Referensi ayat
        expect(find.text(sampleDevotional.verseReference), findsOneWidget);

        // Teks ayat
        expect(find.text(sampleDevotional.verseText), findsOneWidget);

        // Judul bagian isi renungan
        expect(find.text('Renungan Hari Ini'), findsOneWidget);

        // Isi renungan
        expect(find.text(sampleDevotional.content), findsOneWidget);

        // Kalimat penutup
        expect(find.text(sampleDevotional.closing), findsOneWidget);

        // Tanggal renungan
        expect(find.text('Tanggal Renungan: 26 November'), findsOneWidget);

        // Loading sudah tidak ditampilkan
        expect(find.byType(CircularProgressIndicator), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    // TEST 3: Renungan tidak tersedia
    testWidgets('Consumer menampilkan pesan ketika renungan tidak tersedia', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Renungan hari ini belum tersedia.'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 4: Error dan retry
    testWidgets('Consumer menampilkan error dan berhasil melakukan retry', (
      tester,
    ) async {
      final service = RetryDevotionalService();

      final viewModel = DevotionalViewModel(DevotionalRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional();

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Gagal mengambil data renungan.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.ensureVisible(find.text('Coba Lagi'));

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, DevotionalState.success);

      expect(find.text(sampleDevotional.verseReference), findsOneWidget);

      expect(find.text('Coba Lagi'), findsNothing);

      expect(service.requestCount, 2);

      expect(tester.takeException(), isNull);
    });

    // TEST 5: Interaksi ikon favorit
    testWidgets('Consumer dapat menyimpan dan menghapus favorit', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      await tester.pumpWidget(buildTestApp(viewModel));
      await tester.pumpAndSettle();

      final inactiveFavorite = find.widgetWithIcon(
        IconButton,
        Icons.favorite_border_rounded,
      );

      final activeFavorite = find.widgetWithIcon(
        IconButton,
        Icons.favorite_rounded,
      );

      expect(inactiveFavorite, findsOneWidget);

      expect(tester.widget<IconButton>(inactiveFavorite).onPressed, isNotNull);

      await tester.tap(inactiveFavorite);
      await tester.pumpAndSettle();

      expect(activeFavorite, findsOneWidget);
      expect(inactiveFavorite, findsNothing);
      expect(
        find.text('Renungan berhasil disimpan ke Favorit'),
        findsOneWidget,
      );

      final favoriteViewModel = Provider.of<FavoriteViewModel>(
        tester.element(find.byType(DevotionalScreen)),
        listen: false,
      );

      expect(favoriteViewModel.isFavorite(sampleDevotional.id), isTrue);

      ScaffoldMessenger.of(tester.element(find.byType(DevotionalScreen)))
          .removeCurrentSnackBar();

      await tester.pumpAndSettle();

      await tester.tap(activeFavorite);
      await tester.pumpAndSettle();

      expect(inactiveFavorite, findsOneWidget);
      expect(activeFavorite, findsNothing);
      expect(favoriteViewModel.favorites, isEmpty);
      expect(find.text('Renungan dihapus dari Favorit'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
    // TEST 6: Tombol fitur User Story berikutnya
    testWidgets(
      'Consumer menampilkan tombol Tulis Refleksi dan Renungan Sebelumnya',
      (tester) async {
        final viewModel = DevotionalViewModel(
          DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
        );

        addTearDown(viewModel.dispose);

        await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

        await tester.pumpWidget(buildTestApp(viewModel));

        await tester.pumpAndSettle();

        final reflectionFinder = find.widgetWithText(
          ElevatedButton,
          'Tulis Refleksi',
        );

        final previousFinder = find.widgetWithText(
          ElevatedButton,
          'Renungan Sebelumnya',
        );

        expect(reflectionFinder, findsOneWidget);

        expect(previousFinder, findsOneWidget);

        final reflectionButton = tester.widget<ElevatedButton>(
          reflectionFinder,
        );

        final previousButton = tester.widget<ElevatedButton>(previousFinder);

        // Tulis Refleksi sudah diaktifkan pada US-04
        expect(reflectionButton.onPressed, isNotNull);

        // Renungan Sebelumnya sudah diaktifkan pada US-02
        expect(previousButton.onPressed, isNotNull);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
