import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:renungan_harian_flutter/repositories/favorite_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/favorite_viewmodel.dart';

import 'helpers/fake_favorite_service.dart';

import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_screen.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_list_screen.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_detail_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_viewmodel.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_list_viewmodel.dart';

import 'devotional_mvvm_test.dart' show FakeDevotionalService;
import 'devotional_list_mvvm_test.dart'
    show createDevotional, RetryListDevotionalService;

// Membuat aplikasi pengujian dengan Provider
Widget withFavoriteProvider(Widget child) {
  return ChangeNotifierProvider<FavoriteViewModel>(
    create: (_) =>
        FavoriteViewModel(FavoriteRepository(FakeFavoriteService()))
          ..loadFavorites(),
    child: child,
  );
}

Widget buildListTestApp(DevotionalListViewModel viewModel) {
  return withFavoriteProvider(
    MaterialApp(
      home: ChangeNotifierProvider<DevotionalListViewModel>.value(
        value: viewModel,
        child: const DevotionalListScreen(),
      ),
    ),
  );
}

void main() {
  final testDate = DateTime(2026, 11, 28);

  final today = createDevotional(id: 1, month: 11, day: 28);

  final yesterday = createDevotional(id: 2, month: 11, day: 27);

  final twoDaysAgo = createDevotional(id: 3, month: 11, day: 26);

  group('US-02 Devotional List Widget', () {
    // TEST 1: Kondisi awal
    testWidgets('Menampilkan loading indicator pada kondisi awal', (
      tester,
    ) async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await tester.pumpWidget(buildListTestApp(viewModel));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 2: Data berhasil dimuat
    testWidgets('Menampilkan daftar renungan secara berurutan', (tester) async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(
          FakeDevotionalService(data: [twoDaysAgo, today, yesterday]),
        ),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      await tester.pumpWidget(buildListTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Renungan Sebelumnya'), findsOneWidget);

      expect(find.text(yesterday.title), findsOneWidget);

      expect(find.text(twoDaysAgo.title), findsOneWidget);

      expect(find.text(today.title), findsNothing);

      expect(find.text('27 November'), findsOneWidget);

      expect(find.text('26 November'), findsOneWidget);

      // Memastikan renungan terbaru berada di atas
      final firstPosition = tester.getTopLeft(find.text(yesterday.title));

      final secondPosition = tester.getTopLeft(find.text(twoDaysAgo.title));

      expect(firstPosition.dy, lessThan(secondPosition.dy));

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(tester.takeException(), isNull);
    });

    // TEST 3: Data kosong
    testWidgets('Menampilkan pesan ketika daftar renungan kosong', (
      tester,
    ) async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      await tester.pumpWidget(buildListTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Belum ada renungan sebelumnya.'), findsOneWidget);

      expect(find.byType(ListTile), findsNothing);

      expect(tester.takeException(), isNull);
    });

    // TEST 4: Error dan retry
    testWidgets('Menampilkan error dan berhasil melakukan retry', (
      tester,
    ) async {
      final now = DateTime.now();

      final previousDate = now.subtract(const Duration(days: 1));

      final previousDevotional = createDevotional(
        id: 10,
        month: previousDate.month,
        day: previousDate.day,
      );

      final service = RetryListDevotionalService(data: [previousDevotional]);

      final viewModel = DevotionalListViewModel(DevotionalRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals();

      await tester.pumpWidget(buildListTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Gagal mengambil daftar renungan.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, DevotionalListState.success);

      expect(find.text(previousDevotional.title), findsOneWidget);

      expect(find.text('Coba Lagi'), findsNothing);

      expect(service.requestCount, 2);

      expect(tester.takeException(), isNull);
    });

    // TEST 5: Navigasi dari daftar ke detail
    testWidgets('Membuka detail renungan ketika kartu dipilih', (tester) async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService(data: [yesterday])),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      await tester.pumpWidget(buildListTestApp(viewModel));

      await tester.pumpAndSettle();

      await tester.tap(find.text(yesterday.title));

      await tester.pumpAndSettle();

      expect(find.byType(DevotionalDetailScreen), findsOneWidget);

      expect(find.text('Detail Renungan'), findsOneWidget);

      expect(find.text(yesterday.title), findsOneWidget);

      expect(find.text(yesterday.verseReference), findsOneWidget);

      expect(find.text(yesterday.verseText), findsOneWidget);

      expect(find.text(yesterday.content), findsOneWidget);

      expect(find.text(yesterday.closing), findsOneWidget);

      expect(find.text('Tanggal Renungan: 27 November'), findsOneWidget);

      // Kembali ke halaman daftar
      await tester.pageBack();

      await tester.pumpAndSettle();

      expect(find.byType(DevotionalListScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 6: Navigasi dari Renungan Harian
    testWidgets('Tombol Renungan Sebelumnya membuka halaman daftar', (
      tester,
    ) async {
      final repository = DevotionalRepository(
        FakeDevotionalService(data: [today, yesterday, twoDaysAgo]),
      );

      final todayViewModel = DevotionalViewModel(repository);

      final listViewModel = DevotionalListViewModel(repository);

      addTearDown(todayViewModel.dispose);
      addTearDown(listViewModel.dispose);

      await todayViewModel.loadTodayDevotional(date: testDate);

      await listViewModel.loadPreviousDevotionals(date: testDate);

      await tester.pumpWidget(
        withFavoriteProvider(
          MaterialApp(
            home: ChangeNotifierProvider<DevotionalViewModel>.value(
              value: todayViewModel,
              child: const DevotionalScreen(),
            ),
            routes: {
              '/renungan-sebelumnya': (context) {
                return ChangeNotifierProvider<DevotionalListViewModel>.value(
                  value: listViewModel,
                  child: const DevotionalListScreen(),
                );
              },
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      final previousButton = find.widgetWithText(
        ElevatedButton,
        'Renungan Sebelumnya',
      );

      expect(previousButton, findsOneWidget);

      await tester.ensureVisible(previousButton);

      await tester.tap(previousButton);

      await tester.pumpAndSettle();

      expect(find.byType(DevotionalListScreen), findsOneWidget);

      expect(find.text(yesterday.title), findsOneWidget);

      expect(find.text(twoDaysAgo.title), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
