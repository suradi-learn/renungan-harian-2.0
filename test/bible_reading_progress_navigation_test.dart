import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/bible/bible_reader_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

class ControlledNavigationProgressService
    extends FakeBibleReadingProgressService {
  Completer<void>? savingGate;

  int savingCalls = 0;

  @override
  Future<void> markCompleted(int day) async {
    savingCalls++;

    final gate = savingGate;

    if (gate != null) {
      await gate.future;
    }

    await super.markCompleted(day);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validJson;
  late BibleReadingPlanService readingPlanService;
  late ControlledNavigationProgressService progressService;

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

    progressService = ControlledNavigationProgressService();
  });

  tearDownAll(() async {
    await BibleDatabaseService.closeDatabase();
  });

  // ==========================================================
  // NAVIGATION HELPERS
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

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    expect(finder.hitTestable(), findsOneWidget);

    await tester.tap(finder.hitTestable());
  }

  Future<void> openApplication(WidgetTester tester) async {
    await tester.pumpWidget(
      AppRoot(
        bibleReadingProgressService: progressService,
        bibleReadingPlanService: readingPlanService,
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
  }

  Future<void> openReadingPlanFromDashboard(WidgetTester tester) async {
    await tapVisible(tester, find.text('Baca Alkitab 365 Hari'));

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

    await tapVisible(tester, periodFinder);
    await tester.pumpAndSettle();
  }

  Finder dayTile(int day) {
    return find.widgetWithText(ListTile, 'Hari ke-$day');
  }

  Future<void> selectDay(WidgetTester tester, int day) async {
    final finder = dayTile(day);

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

    await waitForText(tester, 'Perjanjian Lama');

    await tester.pumpAndSettle();

    expect(find.byType(DailyReadingScreen), findsOneWidget);

    expect(find.text('Bacaan Hari ke-$day'), findsOneWidget);
  }

  Future<void> openDay(
    WidgetTester tester, {
    int day = 1,
    int periodIndex = 0,
  }) async {
    await openApplication(tester);
    await openReadingPlanFromDashboard(tester);
    await openPeriod(tester, periodIndex);
    await selectDay(tester, day);
  }

  DailyReadingViewModel getViewModel(WidgetTester tester) {
    final context = tester.element(find.byType(DailyReadingScreen));

    return context.read<DailyReadingViewModel>();
  }

  Finder completionButton(String label) {
    return find.widgetWithText(ElevatedButton, label);
  }

  Future<void> toggleCompletion(WidgetTester tester, String label) async {
    await tapVisible(tester, completionButton(label));

    await tester.pumpAndSettle();
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  Future<void> expectDayIndicator(
    WidgetTester tester,
    int day,
    bool completed,
  ) async {
    final finder = dayTile(day);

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

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    final tile = tester.widget<ListTile>(finder);

    final indicator = tile.leading as Icon;

    expect(
      indicator.icon,
      completed ? Icons.check_circle : Icons.radio_button_unchecked,
    );

    expect(indicator.color, completed ? const Color(0xFF00513C) : Colors.grey);
  }

  Future<void> openChapter(
    WidgetTester tester,
    String title,
    int verses,
  ) async {
    await tapVisible(tester, find.text(title));

    await waitForText(tester, '$title — $verses ayat');

    await tester.pumpAndSettle();

    expect(find.byType(BibleReaderScreen), findsOneWidget);
  }

  // ==========================================================
  // GROUP 1: BASIC NAVIGATION
  // ==========================================================

  group('Progress Navigation - Basic Navigation', () {
    testWidgets('Dashboard menuju daftar bacaan', (tester) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    testWidgets('daftar bacaan menuju detail harian', (tester) async {
      await openDay(tester);

      expect(find.text('Bacaan Hari ke-1'), findsOneWidget);

      expect(getViewModel(tester).day, 1);
    });

    testWidgets('detail menampilkan status belum selesai', (tester) async {
      await openDay(tester);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(getViewModel(tester).isCompleted, isFalse);
    });

    testWidgets('detail menampilkan status sudah selesai', (tester) async {
      await progressService.markCompleted(1);

      await openDay(tester);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      expect(getViewModel(tester).isCompleted, isTrue);
    });

    testWidgets('kembali tanpa perubahan status', (tester) async {
      await openDay(tester);

      await goBack(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      await expectDayIndicator(tester, 1, false);

      expect(await progressService.isCompleted(1), isFalse);
    });
  });

  // ==========================================================
  // GROUP 2: PROGRESS SYNCHRONIZATION
  // ==========================================================

  group('Progress Navigation - Synchronization', () {
    testWidgets('indikator diperbarui setelah penyelesaian', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      expect(await progressService.isCompleted(1), isTrue);

      await goBack(tester);

      await expectDayIndicator(tester, 1, true);
    });

    testWidgets('indikator diperbarui setelah pembatalan', (tester) async {
      await progressService.markCompleted(1);

      await openDay(tester);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBack(tester);

      await expectDayIndicator(tester, 1, false);

      expect(await progressService.isCompleted(1), isFalse);
    });

    testWidgets('membuka kembali detail yang selesai', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBack(tester);
      await selectDay(tester, 1);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      expect(getViewModel(tester).isCompleted, isTrue);
    });

    testWidgets('membuka kembali detail setelah pembatalan', (tester) async {
      await progressService.markCompleted(1);

      await openDay(tester);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBack(tester);
      await selectDay(tester, 1);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(getViewModel(tester).isCompleted, isFalse);
    });

    testWidgets('status penyelesaian antarhari independen', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBack(tester);

      await expectDayIndicator(tester, 1, true);
      await expectDayIndicator(tester, 2, false);

      await selectDay(tester, 2);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBack(tester);

      await expectDayIndicator(tester, 1, true);
      await expectDayIndicator(tester, 2, true);
      await expectDayIndicator(tester, 3, false);

      expect(await progressService.getCompletedDays(), equals({1, 2}));
    });
  });

  // ==========================================================
  // GROUP 3: BIBLE READER NAVIGATION
  // ==========================================================

  group('Progress Navigation - Bible Reader', () {
    testWidgets('membuka pembaca Alkitab tanpa mengubah progress', (
      tester,
    ) async {
      await openDay(tester);

      await openChapter(tester, 'Kejadian 1', 31);

      expect(find.text('Kejadian 1 — 31 ayat'), findsOneWidget);

      expect(await progressService.isCompleted(1), isFalse);
    });

    testWidgets('progress dipertahankan setelah membaca Alkitab', (
      tester,
    ) async {
      await progressService.markCompleted(1);

      await openDay(tester);

      await openChapter(tester, 'Kejadian 1', 31);

      await goBack(tester);

      expect(find.byType(DailyReadingScreen), findsOneWidget);

      expect(getViewModel(tester).isCompleted, isTrue);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      await goBack(tester);

      await expectDayIndicator(tester, 1, true);
    });
  });

  // ==========================================================
  // GROUP 4: APPLICATION NAVIGATION
  // ==========================================================

  group('Progress Navigation - Application Navigation', () {
    testWidgets('progress konsisten setelah kembali ke Dashboard', (
      tester,
    ) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBack(tester);
      await goBack(tester);

      expect(find.byType(DashboardScreen), findsOneWidget);

      await openReadingPlanFromDashboard(tester);

      // Periode mungkin dipulihkan oleh PageStorage.
      if (dayTile(1).evaluate().isEmpty) {
        await openPeriod(tester, 0);
      }

      await expectDayIndicator(tester, 1, true);

      await selectDay(tester, 1);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 5: NAVIGATION SAFETY
  // ==========================================================

  group('Progress Navigation - Safety', () {
    testWidgets('navigasi ditahan selama penyimpanan progress', (tester) async {
      await openDay(tester);

      final viewModel = getViewModel(tester);

      final gate = Completer<void>();

      progressService.savingGate = gate;

      try {
        await tapVisible(tester, completionButton('Tandai Selesai'));

        await tester.pump();

        expect(viewModel.isSavingProgress, isTrue);

        expect(progressService.savingCalls, 1);

        expect(await progressService.isCompleted(1), isFalse);

        // Simulasi tombol kembali pada AppBar.
        await tester.tap(find.byType(BackButton));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(DailyReadingScreen), findsOneWidget);

        // Simulasi navigasi kembali melalui sistem.
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(DailyReadingScreen), findsOneWidget);

        // Simulasi membuka pasal saat penyimpanan.
        final chapter = find.text('Kejadian 1');

        await tester.ensureVisible(chapter);
        await tester.pump(const Duration(milliseconds: 400));

        expect(chapter.hitTestable(), findsOneWidget);

        await tester.tap(chapter.hitTestable());
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(BibleReaderScreen), findsNothing);

        expect(find.byType(DailyReadingScreen), findsOneWidget);

        expect(viewModel.isSavingProgress, isTrue);
      } finally {
        if (!gate.isCompleted) {
          gate.complete();
        }

        await tester.pumpAndSettle();
      }

      expect(viewModel.isSavingProgress, isFalse);
      expect(viewModel.isCompleted, isTrue);

      expect(await progressService.isCompleted(1), isTrue);

      await goBack(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      await expectDayIndicator(tester, 1, true);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 6: REPEATED NAVIGATION
  // ==========================================================

  group('Progress Navigation - Repeated Navigation', () {
    testWidgets('navigasi berulang tanpa inkonsistensi dan exception', (
      tester,
    ) async {
      await openDay(tester);

      for (var cycle = 0; cycle < 3; cycle++) {
        await toggleCompletion(tester, 'Tandai Selesai');

        await goBack(tester);

        await expectDayIndicator(tester, 1, true);

        await selectDay(tester, 1);

        await toggleCompletion(tester, 'Batalkan Selesai');

        await goBack(tester);

        await expectDayIndicator(tester, 1, false);

        await selectDay(tester, 1);
      }

      expect(await progressService.getCompletedDays(), isEmpty);

      expect(progressService.savingCalls, 3);

      expect(getViewModel(tester).isCompleted, isFalse);

      expect(tester.takeException(), isNull);
    });
  });
}
