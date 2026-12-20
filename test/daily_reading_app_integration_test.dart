import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/bible/bible_reader_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validJson;
  late List<BibleBook> actualBooks;
  late BibleReadingPlanService readingPlanService;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    validJson = await File(BibleReadingPlanService.assetPath).readAsString();

    actualBooks = await BibleDatabaseService.getBooks();

    expect(actualBooks, hasLength(66));
  });

  setUp(() {
    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );
  });

  tearDownAll(() async {
    await BibleDatabaseService.closeDatabase();
  });

  // ==========================================================
  // APPLICATION TEST HELPERS
  // ==========================================================

  Future<void> waitForText(WidgetTester tester, String text) async {
    for (var attempt = 0; attempt < 200; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));

      if (find.text(text).evaluate().isNotEmpty) {
        return;
      }

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
    }

    fail('Teks tidak ditemukan: $text');
  }

  Future<void> openApplication(
    WidgetTester tester, {
    BibleRepository? repository,
  }) async {
    await tester.pumpWidget(
      AppRoot(
        bibleReadingProgressService: FakeBibleReadingProgressService(),
        bibleReadingPlanService: readingPlanService,
        bibleRepository: repository,
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    expect(finder.hitTestable(), findsOneWidget);

    await tester.tap(finder.hitTestable());
  }

  Future<void> openReadingPlan(WidgetTester tester) async {
    await tapVisible(tester, find.text('Baca Alkitab 365 Hari'));

    await waitForText(tester, 'Daftar Periode Bacaan');

    await tester.pumpAndSettle();

    expect(find.byType(ReadingPlanScreen), findsOneWidget);
  }

  Future<void> openPeriod(WidgetTester tester, int periodIndex) async {
    final finder = find.byKey(PageStorageKey<String>('period_$periodIndex'));

    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: scrollable,
      maxScrolls: 100,
    );

    await tapVisible(tester, finder);
    await tester.pumpAndSettle();
  }

  Future<void> selectDay(
    WidgetTester tester,
    int day, {
    bool waitForSuccess = true,
  }) async {
    final finder = find.text('Hari ke-$day');

    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: scrollable,
      maxScrolls: 100,
    );

    await tapVisible(tester, finder);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(DailyReadingScreen), findsOneWidget);

    if (waitForSuccess) {
      await waitForText(tester, 'Perjanjian Lama');

      await tester.pumpAndSettle();
    }
  }

  Future<void> openDay(
    WidgetTester tester, {
    int day = 1,
    int periodIndex = 0,
    BibleRepository? repository,
    bool waitForSuccess = true,
  }) async {
    await openApplication(tester, repository: repository);

    await openReadingPlan(tester);
    await openPeriod(tester, periodIndex);

    await selectDay(tester, day, waitForSuccess: waitForSuccess);
  }

  DailyReadingViewModel getViewModel(WidgetTester tester) {
    return tester
        .element(find.byType(DailyReadingScreen))
        .read<DailyReadingViewModel>();
  }

  BibleRepository getRepository(WidgetTester tester, Finder finder) {
    return tester.element(finder).read<BibleRepository>();
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  Future<void> openFirstChapter(WidgetTester tester) async {
    await tapVisible(tester, find.text('Kejadian 1'));

    await waitForText(tester, 'Kejadian 1 — 31 ayat');

    await tester.pumpAndSettle();
  }

  // ==========================================================
  // GROUP 1: PRODUCTION CONFIGURATION
  // ==========================================================

  group('US-07 Production Configuration', () {
    testWidgets('AppRoot menyediakan BibleRepository default', (tester) async {
      await openApplication(tester);

      final repository = getRepository(tester, find.byType(DashboardScreen));

      expect(repository, isA<BibleRepository>());
    });

    testWidgets('AppRoot mendukung dependency injection', (tester) async {
      final repository = BibleRepository(booksLoader: () async => actualBooks);

      await openApplication(tester, repository: repository);

      expect(
        getRepository(tester, find.byType(DashboardScreen)),
        same(repository),
      );
    });

    testWidgets('Repository konsisten antarhalaman', (tester) async {
      await openApplication(tester);

      final repository = getRepository(tester, find.byType(DashboardScreen));

      await openReadingPlan(tester);

      expect(
        getRepository(tester, find.byType(ReadingPlanScreen)),
        same(repository),
      );

      await openPeriod(tester, 0);
      await selectDay(tester, 1);

      expect(
        getRepository(tester, find.byType(DailyReadingScreen)),
        same(repository),
      );
    });
  });

  // ==========================================================
  // GROUP 2: APPLICATION WORKFLOW
  // ==========================================================

  group('US-07 Application Workflow', () {
    testWidgets('membuka ReadingPlanScreen melalui Dashboard', (tester) async {
      await openApplication(tester);
      await openReadingPlan(tester);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    testWidgets('integrasi Dashboard hingga DailyReadingScreen', (
      tester,
    ) async {
      await openDay(tester);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);

      expect(getViewModel(tester).state, DailyReadingState.success);
    });

    testWidgets('integrasi Dashboard hingga BibleReaderScreen', (tester) async {
      await openDay(tester);
      await openFirstChapter(tester);

      expect(find.byType(BibleReaderScreen), findsOneWidget);

      expect(find.textContaining('Pada mulanya'), findsWidgets);
    });
  });

  // ==========================================================
  // GROUP 3: ACTUAL DATA INTEGRATION
  // ==========================================================

  group('US-07 Actual Data Integration', () {
    testWidgets('validasi data aktual hari pertama', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      expect(viewModel.day, 1);
      expect(viewModel.totalChapters, 3);
      expect(viewModel.totalVerses, 81);
      expect(viewModel.oldTestament, hasLength(2));
      expect(viewModel.newTestament, hasLength(1));
      expect(viewModel.books, hasLength(66));
    });

    testWidgets('validasi data aktual hari ke-365', (tester) async {
      await openDay(tester, day: 365, periodIndex: 11);

      final viewModel = getViewModel(tester);

      expect(viewModel.day, 365);
      expect(viewModel.totalChapters, 4);
      expect(viewModel.totalVerses, 55);
      expect(viewModel.hasNewTestament, isFalse);
      expect(viewModel.newTestament, isEmpty);
    });

    testWidgets('hari ke-260 masih memiliki bacaan PB', (tester) async {
      await openDay(tester, day: 260, periodIndex: 8);

      final viewModel = getViewModel(tester);

      expect(viewModel.day, 260);
      expect(viewModel.hasNewTestament, isTrue);
      expect(viewModel.newTestament, hasLength(1));
      expect(viewModel.newTestament.first.book, 66);
      expect(viewModel.newTestament.first.chapter, 22);
    });

    testWidgets('hari ke-261 tidak memiliki bacaan PB', (tester) async {
      await openDay(tester, day: 261, periodIndex: 8);

      final viewModel = getViewModel(tester);

      expect(viewModel.day, 261);
      expect(viewModel.hasNewTestament, isFalse);
      expect(viewModel.newTestament, isEmpty);

      expect(find.text('Perjanjian Baru'), findsNothing);
    });

    testWidgets('jumlah ayat sesuai database SQLite aktual', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      final readings = [...viewModel.oldTestament, ...viewModel.newTestament];

      final actualTotal = await tester.runAsync(() async {
        var total = 0;

        for (final reading in readings) {
          final verses = await BibleDatabaseService.getVerses(
            book: reading.book,
            chapter: reading.chapter,
          );

          expect(verses.length, reading.verses);

          total += verses.length;
        }

        return total;
      });

      expect(actualTotal, viewModel.totalVerses);
    });
  });

  // ==========================================================
  // GROUP 4: VIEWMODEL LIFECYCLE
  // ==========================================================

  group('US-07 ViewModel Lifecycle', () {
    testWidgets('ViewModel dibuat ketika halaman dibuka', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      expect(viewModel, isA<DailyReadingViewModel>());
      expect(viewModel.state, DailyReadingState.success);
      expect(viewModel.day, 1);
    });

    testWidgets('membuat instance ViewModel baru saat dibuka kembali', (
      tester,
    ) async {
      await openDay(tester);

      final first = getViewModel(tester);

      await goBack(tester);
      await selectDay(tester, 1);

      final second = getViewModel(tester);

      expect(second, isNot(same(first)));
      expect(second.day, first.day);
    });

    testWidgets('ViewModel antarhari bersifat independen', (tester) async {
      await openDay(tester);

      final first = getViewModel(tester);

      await goBack(tester);
      await selectDay(tester, 2);

      final second = getViewModel(tester);

      expect(first.day, 1);
      expect(second.day, 2);
      expect(second, isNot(same(first)));
    });

    testWidgets('ViewModel di-dispose ketika halaman ditutup', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      await goBack(tester);

      expect(() => viewModel.addListener(() {}), throwsFlutterError);

      expect(find.byType(DailyReadingScreen), findsNothing);
    });

    testWidgets('aman ketika halaman ditutup saat loading', (tester) async {
      final completer = Completer<List<BibleBook>>();

      final repository = BibleRepository(booksLoader: () => completer.future);

      await openDay(tester, repository: repository, waitForSuccess: false);

      final viewModel = getViewModel(tester);

      expect(viewModel.state, DailyReadingState.loading);

      Navigator.of(tester.element(find.byType(DailyReadingScreen))).pop();

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      completer.complete(actualBooks);

      await tester.pumpAndSettle();

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.byType(DailyReadingScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 5: ERROR HANDLING AND RECOVERY
  // ==========================================================

  group('US-07 Error Handling and Recovery', () {
    testWidgets('menangani kegagalan Repository', (tester) async {
      final repository = BibleRepository(
        booksLoader: () async {
          throw StateError('Database error');
        },
      );

      await openDay(tester, repository: repository, waitForSuccess: false);

      await waitForText(tester, 'Gagal memuat daftar kitab Alkitab.');

      await tester.pumpAndSettle();

      expect(getViewModel(tester).state, DailyReadingState.error);

      expect(find.text('Coba Lagi'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('memulihkan aplikasi melalui tombol Coba Lagi', (tester) async {
      var callCount = 0;

      final repository = BibleRepository(
        booksLoader: () async {
          callCount++;

          if (callCount == 1) {
            throw StateError('Database error');
          }

          return actualBooks;
        },
      );

      await openDay(tester, repository: repository, waitForSuccess: false);

      await waitForText(tester, 'Gagal memuat daftar kitab Alkitab.');

      await tester.pumpAndSettle();

      await tester.tap(find.text('Coba Lagi'));

      await waitForText(tester, 'Perjanjian Lama');

      await tester.pumpAndSettle();

      expect(callCount, 2);

      expect(getViewModel(tester).state, DailyReadingState.success);

      expect(find.text('Coba Lagi'), findsNothing);
    });
  });

  // ==========================================================
  // GROUP 6: RESPONSIVE UI AND COMPLETE NAVIGATION
  // ==========================================================

  group('US-07 Responsive UI and Navigation', () {
    testWidgets('berjalan pada ukuran layar smartphone', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await openDay(tester);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);

      expect(find.text('3 pasal • 81 ayat'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('navigasi kembali hingga Dashboard', (tester) async {
      await openDay(tester);
      await openFirstChapter(tester);

      await goBack(tester);

      expect(find.byType(DailyReadingScreen), findsOneWidget);

      await goBack(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      await goBack(tester);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
