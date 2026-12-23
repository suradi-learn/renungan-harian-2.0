import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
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
  late BibleReadingPlanService readingPlanService;

  setUpAll(() async {
    validJson = await File(BibleReadingPlanService.assetPath).readAsString();

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    await BibleDatabaseService.database;
  });

  setUp(() {
    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );
  });

  tearDownAll(() async {
    await BibleDatabaseService.closeDatabase();
  });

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

  Future<void> openApplication(WidgetTester tester) async {
    await tester.pumpWidget(
      AppRoot(
        bibleReadingProgressService: FakeBibleReadingProgressService(),
        bibleReadingPlanService: readingPlanService,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openReadingPlan(WidgetTester tester) async {
    await openApplication(tester);

    final context = tester.element(find.byType(DashboardScreen));

    Navigator.of(context).pushNamed('/baca-alkitab-365-hari');

    await waitForText(tester, 'Daftar Periode Bacaan');

    await tester.pumpAndSettle();

    expect(find.byType(ReadingPlanScreen), findsOneWidget);
  }

  Future<void> openPeriod(WidgetTester tester, int periodIndex) async {
    final periodFinder = find.byKey(
      PageStorageKey<String>('period_$periodIndex'),
    );

    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(periodFinder, 300, scrollable: scrollable);

    await tester.ensureVisible(periodFinder);
    await tester.pumpAndSettle();

    expect(periodFinder.hitTestable(), findsOneWidget);

    await tester.tap(periodFinder.hitTestable());

    await tester.pumpAndSettle();
  }

  Future<void> selectDay(WidgetTester tester, int day) async {
    final dayFinder = find.text('Hari ke-$day');

    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      dayFinder,
      300,
      scrollable: scrollable,
      maxScrolls: 100,
    );

    // Memastikan widget hari bacaan berada dalam area layar.
    await tester.ensureVisible(dayFinder);
    await tester.pumpAndSettle();

    // Memastikan widget dapat menerima interaksi pengguna.
    expect(dayFinder.hitTestable(), findsOneWidget);

    await tester.tap(dayFinder.hitTestable());

    await waitForText(tester, 'Perjanjian Lama');

    await tester.pumpAndSettle();

    expect(find.byType(DailyReadingScreen), findsOneWidget);
  }

  Future<void> openDay(
    WidgetTester tester, {
    int day = 1,
    int periodIndex = 0,
  }) async {
    await openReadingPlan(tester);
    await openPeriod(tester, periodIndex);
    await selectDay(tester, day);
  }

  DailyReadingViewModel getViewModel(WidgetTester tester) {
    final context = tester.element(find.byType(DailyReadingScreen));

    return context.read<DailyReadingViewModel>();
  }

  Future<void> openChapter(
    WidgetTester tester,
    String title,
    int verses,
  ) async {
    final chapterFinder = find.text(title);

    await tester.ensureVisible(chapterFinder);
    await tester.tap(chapterFinder);

    await waitForText(tester, '$title — $verses ayat');

    await tester.pumpAndSettle();

    expect(find.byType(BibleReaderScreen), findsOneWidget);
  }

  BibleReaderScreen getReader(WidgetTester tester) {
    return tester.widget<BibleReaderScreen>(find.byType(BibleReaderScreen));
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  group('Daily Reading Navigation - Detail Bacaan', () {
    testWidgets('membuka detail bacaan hari pertama', (tester) async {
      await openDay(tester);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);
    });

    testWidgets('membuka detail bacaan hari kedua', (tester) async {
      await openDay(tester, day: 2);

      expect(find.text('Bacaan Hari ke-2'), findsOneWidget);
    });

    testWidgets('membuka detail bacaan hari ke-365', (tester) async {
      await openDay(tester, day: 365, periodIndex: 11);

      expect(find.text('Bacaan Hari ke-365'), findsOneWidget);

      expect(find.text('Perjanjian Baru'), findsNothing);
    });

    testWidgets('mengirim argument hari bacaan yang tepat', (tester) async {
      await openDay(tester, day: 2);

      final viewModel = getViewModel(tester);

      expect(viewModel.plan, isA<BibleReadingPlan>());
      expect(viewModel.day, 2);
      expect(viewModel.state, DailyReadingState.success);
    });

    testWidgets('menampilkan jumlah pasal dan ayat yang tepat', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      expect(viewModel.totalChapters, 3);
      expect(viewModel.totalVerses, 81);

      expect(find.text('3 pasal • 81 ayat'), findsOneWidget);
    });

    testWidgets('kembali ke daftar periode bacaan', (tester) async {
      await openDay(tester);
      await goBack(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.byType(DailyReadingScreen), findsNothing);
    });

    testWidgets('mempertahankan periode yang telah dibuka', (tester) async {
      await openDay(tester);
      await goBack(tester);

      expect(find.text('Hari ke-1'), findsOneWidget);

      expect(find.text('Hari ke-2'), findsOneWidget);
    });
  });

  group('Daily Reading Navigation - Bible Reader', () {
    testWidgets('membuka pasal Perjanjian Lama', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 1', 31);

      expect(find.text('Kejadian 1 — 31 ayat'), findsOneWidget);
    });

    testWidgets('membuka pasal Perjanjian Baru', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Matius 1', 25);

      expect(find.text('Matius 1 — 25 ayat'), findsOneWidget);
    });

    testWidgets('mengirim ID kitab yang tepat', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Matius 1', 25);

      final reader = getReader(tester);

      expect(reader.book.id, 40);
      expect(reader.book.name, 'Matius');
      expect(reader.book.chapterCount, 28);
    });

    testWidgets('mengirim nomor pasal yang tepat', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 2', 25);

      final reader = getReader(tester);

      expect(reader.book.id, 1);
      expect(reader.chapter, 2);
    });

    testWidgets('menampilkan ayat dari database aktual', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 1', 31);

      expect(find.textContaining('Pada mulanya'), findsWidgets);

      expect(find.text('Ayat tidak ditemukan.'), findsNothing);
    });

    testWidgets('kembali dari BibleReaderScreen', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 1', 31);

      await goBack(tester);

      expect(find.byType(DailyReadingScreen), findsOneWidget);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);
    });
  });

  group('Daily Reading Navigation - Navigasi Antarpasal', () {
    testWidgets('membuka pasal berikutnya', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 1', 31);

      await tester.tap(
        find.widgetWithIcon(OutlinedButton, Icons.arrow_forward),
      );

      await waitForText(tester, 'Kejadian 2 — 25 ayat');

      await tester.pumpAndSettle();

      expect(getReader(tester).chapter, 2);
    });

    testWidgets('membuka pasal sebelumnya', (tester) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 2', 25);

      await tester.tap(find.widgetWithIcon(OutlinedButton, Icons.arrow_back));

      await waitForText(tester, 'Kejadian 1 — 31 ayat');

      await tester.pumpAndSettle();

      expect(getReader(tester).chapter, 1);
    });

    testWidgets('menonaktifkan tombol sebelumnya pada pasal pertama', (
      tester,
    ) async {
      await openDay(tester);
      await openChapter(tester, 'Kejadian 1', 31);

      final buttonFinder = find.ancestor(
        of: find.byIcon(Icons.arrow_back),
        matching: find.byType(OutlinedButton),
      );

      final button = tester.widget<OutlinedButton>(buttonFinder);

      expect(button.onPressed, isNull);
    });
  });

  group('Daily Reading Navigation - Repeated Navigation', () {
    testWidgets('mendukung navigasi berulang antarhari', (tester) async {
      await openDay(tester);

      expect(getViewModel(tester).day, 1);

      await goBack(tester);
      await selectDay(tester, 2);

      expect(getViewModel(tester).day, 2);

      await goBack(tester);
      await selectDay(tester, 1);

      expect(getViewModel(tester).day, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mendukung navigasi berulang antarpasal', (tester) async {
      await openDay(tester);

      await openChapter(tester, 'Kejadian 1', 31);
      expect(getReader(tester).chapter, 1);

      await goBack(tester);

      await openChapter(tester, 'Kejadian 2', 25);
      expect(getReader(tester).chapter, 2);

      await goBack(tester);

      await openChapter(tester, 'Matius 1', 25);
      expect(getReader(tester).book.id, 40);

      await goBack(tester);

      expect(find.byType(DailyReadingScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  group('Daily Reading Navigation - Route Validation', () {
    testWidgets('menangani route tanpa argument', (tester) async {
      await openApplication(tester);

      final context = tester.element(find.byType(DashboardScreen));

      Navigator.of(context).pushNamed('/detail-bacaan-harian');

      await tester.pumpAndSettle();

      expect(find.text('Data bacaan harian tidak valid.'), findsOneWidget);

      expect(find.byType(DailyReadingScreen), findsNothing);
    });

    testWidgets('menangani route dengan argument tidak valid', (tester) async {
      await openApplication(tester);

      final context = tester.element(find.byType(DashboardScreen));

      Navigator.of(context)
          .pushNamed('/detail-bacaan-harian', arguments: 'invalid argument');

      await tester.pumpAndSettle();

      expect(find.text('Data bacaan harian tidak valid.'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
