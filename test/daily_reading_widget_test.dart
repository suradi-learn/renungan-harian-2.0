import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

void main() {
  const darkGreen = Color(0xFF00513C);
  const gold = Color(0xFFE9C46A);
  const backgroundCream = Color(0xFFF8F5EE);
  const lightGreen = Color(0xFFE4EFE8);

  const genesis = BibleBook(
    id: 1,
    name: 'Kejadian',
    abbreviation: 'Kej',
    chapterCount: 50,
  );

  const matthew = BibleBook(
    id: 40,
    name: 'Matius',
    abbreviation: 'Mat',
    chapterCount: 28,
  );

  final samplePlan = BibleReadingPlan(
    day: 1,
    totalVerses: 81,
    oldTestament: const [
      BibleReadingChapter(book: 1, chapter: 1, verses: 31),
      BibleReadingChapter(book: 1, chapter: 2, verses: 25),
    ],
    newTestament: const [BibleReadingChapter(book: 40, chapter: 1, verses: 25)],
  );

  final oldTestamentOnlyPlan = BibleReadingPlan(
    day: 365,
    totalVerses: 31,
    oldTestament: const [BibleReadingChapter(book: 1, chapter: 1, verses: 31)],
    newTestament: const [],
  );

  DailyReadingViewModel createViewModel({
    BibleBooksLoader? loader,
    BibleReadingPlan? plan,
  }) {
    return DailyReadingViewModel(
      BibleRepository(booksLoader: loader ?? () async => [genesis, matthew]),
      plan: plan ?? samplePlan,
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    DailyReadingViewModel viewModel,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<DailyReadingViewModel>.value(
          value: viewModel,
          child: const DailyReadingScreen(),
        ),
      ),
    );
  }

  Future<DailyReadingViewModel> showSuccess(
    WidgetTester tester, {
    BibleReadingPlan? plan,
  }) async {
    final viewModel = createViewModel(plan: plan);

    addTearDown(viewModel.dispose);

    await viewModel.loadBooks();

    await pumpScreen(tester, viewModel);

    await tester.pumpAndSettle();

    return viewModel;
  }

  Future<DailyReadingViewModel> showEmpty(WidgetTester tester) async {
    final viewModel = createViewModel(loader: () async => []);

    addTearDown(viewModel.dispose);

    await viewModel.loadBooks();

    await pumpScreen(tester, viewModel);

    await tester.pumpAndSettle();

    return viewModel;
  }

  Future<DailyReadingViewModel> showError(WidgetTester tester) async {
    final viewModel = createViewModel(
      loader: () async => throw StateError('Database error'),
    );

    addTearDown(viewModel.dispose);

    await viewModel.loadBooks();

    await pumpScreen(tester, viewModel);

    await tester.pumpAndSettle();

    return viewModel;
  }

  group('DailyReadingScreen - Struktur dan Desain', () {
    testWidgets('menampilkan DailyReadingScreen', (tester) async {
      await showSuccess(tester);

      expect(find.byType(DailyReadingScreen), findsOneWidget);
    });

    testWidgets('menampilkan judul AppBar', (tester) async {
      await showSuccess(tester);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);
    });

    testWidgets('menggunakan background cream', (tester) async {
      await showSuccess(tester);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));

      expect(scaffold.backgroundColor, backgroundCream);
    });

    testWidgets('menggunakan background AppBar darkGreen', (tester) async {
      await showSuccess(tester);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));

      expect(appBar.backgroundColor, darkGreen);
    });

    testWidgets('menggunakan foreground AppBar putih', (tester) async {
      await showSuccess(tester);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));

      expect(appBar.foregroundColor, Colors.white);
    });
  });

  group('DailyReadingScreen - Loading State', () {
    testWidgets('menampilkan indikator pada state initial', (tester) async {
      final viewModel = createViewModel();

      addTearDown(viewModel.dispose);

      await pumpScreen(tester, viewModel);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('menampilkan indikator selama loading', (tester) async {
      final completer = Completer<List<BibleBook>>();

      final viewModel = createViewModel(loader: () => completer.future);

      addTearDown(viewModel.dispose);

      final future = viewModel.loadBooks();

      await pumpScreen(tester, viewModel);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([genesis, matthew]);

      await future;

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text('Hari ke-1'), findsOneWidget);
    });
  });

  group('DailyReadingScreen - Empty dan Error State', () {
    testWidgets('menampilkan pesan empty', (tester) async {
      await showEmpty(tester);

      expect(find.text('Daftar kitab Alkitab belum tersedia.'), findsOneWidget);
    });

    testWidgets('menampilkan tombol retry pada state empty', (tester) async {
      await showEmpty(tester);

      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('menampilkan pesan error', (tester) async {
      await showError(tester);

      expect(find.text('Gagal memuat daftar kitab Alkitab.'), findsOneWidget);
    });

    testWidgets('menampilkan tombol retry pada state error', (tester) async {
      await showError(tester);

      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('berhasil retry setelah error', (tester) async {
      var callCount = 0;

      final viewModel = createViewModel(
        loader: () async {
          callCount++;

          if (callCount == 1) {
            throw StateError('Database error');
          }

          return [genesis, matthew];
        },
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      await pumpScreen(tester, viewModel);

      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, DailyReadingState.success);
      expect(callCount, 2);
      expect(find.text('Hari ke-1'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });

    testWidgets('berhasil retry setelah empty', (tester) async {
      var callCount = 0;

      final viewModel = createViewModel(
        loader: () async {
          callCount++;

          if (callCount == 1) {
            return [];
          }

          return [genesis, matthew];
        },
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      await pumpScreen(tester, viewModel);

      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, DailyReadingState.success);
      expect(callCount, 2);
      expect(find.text('Hari ke-1'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });
  });

  group('DailyReadingScreen - Konten Bacaan', () {
    testWidgets('menampilkan judul hari bacaan', (tester) async {
      await showSuccess(tester);

      expect(find.text('Hari ke-1'), findsOneWidget);
    });

    testWidgets('menampilkan jumlah pasal dan ayat', (tester) async {
      await showSuccess(tester);

      expect(find.text('3 pasal • 81 ayat'), findsOneWidget);
    });

    testWidgets('menampilkan kelompok Perjanjian Lama', (tester) async {
      await showSuccess(tester);

      expect(find.text('Perjanjian Lama'), findsOneWidget);
    });

    testWidgets('menampilkan kelompok Perjanjian Baru', (tester) async {
      await showSuccess(tester);

      expect(find.text('Perjanjian Baru'), findsOneWidget);
    });

    testWidgets('menampilkan nama kitab dan pasal', (tester) async {
      await showSuccess(tester);

      expect(find.text('Kejadian 1'), findsOneWidget);
      expect(find.text('Kejadian 2'), findsOneWidget);
      expect(find.text('Matius 1'), findsOneWidget);
    });

    testWidgets('menampilkan jumlah ayat setiap pasal', (tester) async {
      await showSuccess(tester);

      expect(find.text('31 ayat'), findsOneWidget);
      expect(find.text('25 ayat'), findsNWidgets(2));
    });

    testWidgets('menampilkan ikon menu_book setiap pasal', (tester) async {
      await showSuccess(tester);

      expect(find.byIcon(Icons.menu_book), findsNWidgets(3));
    });

    testWidgets('menampilkan ikon chevron_right setiap pasal', (tester) async {
      await showSuccess(tester);

      expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
    });
  });

  group('DailyReadingScreen - Warna Card', () {
    testWidgets('card ringkasan menggunakan darkGreen', (tester) async {
      await showSuccess(tester);

      final card = tester.widget<Card>(
        find.ancestor(of: find.text('Hari ke-1'), matching: find.byType(Card)),
      );

      expect(card.color, darkGreen);
    });

    testWidgets('card Perjanjian Lama menggunakan lightGreen', (tester) async {
      await showSuccess(tester);

      final card = tester.widget<Card>(
        find.ancestor(
          of: find.text('Perjanjian Lama'),
          matching: find.byType(Card),
        ),
      );

      expect(card.color, lightGreen);
    });

    testWidgets('card Perjanjian Baru menggunakan gold', (tester) async {
      await showSuccess(tester);

      final card = tester.widget<Card>(
        find.ancestor(
          of: find.text('Perjanjian Baru'),
          matching: find.byType(Card),
        ),
      );

      expect(card.color, gold);
    });
  });

  group('DailyReadingScreen - Conditional Rendering', () {
    testWidgets('menyembunyikan Perjanjian Baru jika tidak tersedia', (
      tester,
    ) async {
      await showSuccess(tester, plan: oldTestamentOnlyPlan);

      expect(find.text('Bacaan Hari ke-365'), findsOneWidget);

      expect(find.text('Hari ke-365'), findsOneWidget);
      expect(find.text('Perjanjian Lama'), findsOneWidget);
      expect(find.text('Perjanjian Baru'), findsNothing);
      expect(find.text('Kejadian 1'), findsOneWidget);
      expect(find.text('Matius 1'), findsNothing);
      expect(find.byType(Card), findsNWidgets(2));
    });
  });
}
