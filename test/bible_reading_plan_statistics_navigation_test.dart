import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

import 'bible_reading_plan_statistics_viewmodel_test.dart'
    show ControlledStatisticsProgressService;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const startReadingKey = ValueKey('start_reading_button');
  const achievementCardKey = ValueKey('reading_achievement_card');
  const recommendationCardKey = ValueKey('reading_recommendation_card');
  const progressMenuKey = ValueKey('reading_progress_menu');
  const confirmResetKey = ValueKey('confirm_reset_progress_button');
  const resetLoadingKey = ValueKey('reading_progress_reset_loading');

  late String validJson;
  late BibleReadingPlanService readingPlanService;
  late ControlledStatisticsProgressService progressService;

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

    progressService = ControlledStatisticsProgressService();
  });

  tearDownAll(() async {
    await BibleDatabaseService.closeDatabase();
  });

  // ==========================================================
  // NAVIGATION HELPERS
  // ==========================================================

  Set<int> firstDays(int count) {
    return Set<int>.from(List<int>.generate(count, (index) => index + 1));
  }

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

  BibleReadingPlanViewModel getPlanViewModel(WidgetTester tester) {
    final context = tester.element(find.byType(ReadingPlanScreen));

    return context.read<BibleReadingPlanViewModel>();
  }

  DailyReadingViewModel getDailyViewModel(WidgetTester tester) {
    final context = tester.element(find.byType(DailyReadingScreen));

    return context.read<DailyReadingViewModel>();
  }

  Future<void> openReadingPlan(
    WidgetTester tester, {
    Set<int> completedDays = const {},
  }) async {
    for (final day in completedDays) {
      await progressService.markCompleted(day);
    }

    await tester.pumpWidget(
      AppRoot(
        bibleReadingProgressService: progressService,
        bibleReadingPlanService: readingPlanService,
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);

    await tapVisible(tester, find.text('Baca Alkitab 365 Hari'));

    await waitForText(tester, 'Daftar Periode Bacaan');
    await tester.pumpAndSettle();

    expect(find.byType(ReadingPlanScreen), findsOneWidget);
    expect(getPlanViewModel(tester).isProgressLoaded, isTrue);
  }

  Future<void> expectDailyScreen(WidgetTester tester, int day) async {
    await waitForText(tester, 'Perjanjian Lama');
    await tester.pumpAndSettle();

    expect(find.byType(DailyReadingScreen), findsOneWidget);

    expect(find.text('Bacaan Hari ke-$day'), findsOneWidget);

    final viewModel = getDailyViewModel(tester);

    expect(viewModel.day, day);
    expect(viewModel.isProgressLoaded, isTrue);
  }

  Future<void> openRecommendedDay(WidgetTester tester, int expectedDay) async {
    expect(getPlanViewModel(tester).recommendedDay, expectedDay);

    await tapVisible(tester, find.byKey(startReadingKey));

    await expectDailyScreen(tester, expectedDay);
  }

  Finder periodFinder(int index) {
    return find.byKey(PageStorageKey<String>('period_$index'));
  }

  Finder dayTile(int day) {
    return find.widgetWithText(ListTile, 'Hari ke-$day');
  }

  Finder planScrollable() {
    return find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;
  }

  Future<void> showPeriod(WidgetTester tester, int index) async {
    final finder = periodFinder(index);

    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: planScrollable(),
        maxScrolls: 100,
      );
    }

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openPeriod(WidgetTester tester, int index) async {
    await showPeriod(tester, index);

    await tapVisible(tester, periodFinder(index));
    await tester.pumpAndSettle();
  }

  Future<void> showDay(WidgetTester tester, int day) async {
    final finder = dayTile(day);

    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: planScrollable(),
        maxScrolls: 100,
      );
    }

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> selectDay(WidgetTester tester, int day) async {
    await showDay(tester, day);
    await tapVisible(tester, dayTile(day));

    await expectDailyScreen(tester, day);
  }

  Future<void> toggleCompletion(
    WidgetTester tester,
    String label,
    bool expectedCompleted,
  ) async {
    await tapVisible(tester, find.widgetWithText(ElevatedButton, label));

    await tester.pumpAndSettle();

    final viewModel = getDailyViewModel(tester);

    expect(viewModel.isSavingProgress, isFalse);
    expect(viewModel.isProgressLoaded, isTrue);
    expect(viewModel.isCompleted, expectedCompleted);
  }

  Future<void> goBackToPlan(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(ReadingPlanScreen), findsOneWidget);
    expect(find.byType(DailyReadingScreen), findsNothing);
    expect(getPlanViewModel(tester).isProgressLoaded, isTrue);
  }

  Future<void> scrollToTop(WidgetTester tester) async {
    final scrollable = tester.state<ScrollableState>(planScrollable());

    scrollable.position.jumpTo(0);

    await tester.pumpAndSettle();
  }

  Future<void> startPendingReset(
    WidgetTester tester,
    Completer<void> gate,
  ) async {
    progressService.resetGate = gate;

    addTearDown(() {
      if (!gate.isCompleted) {
        gate.complete();
      }
    });

    await tapVisible(tester, find.byKey(progressMenuKey));

    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Reset Progres'));

    await tester.pumpAndSettle();

    await tester.tap(find.byKey(confirmResetKey));

    // Spinner aktif sehingga tidak menggunakan pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(getPlanViewModel(tester).isResettingProgress, isTrue);

    expect(find.byKey(resetLoadingKey), findsOneWidget);
    expect(progressService.resetCalls, 1);
  }

  // ==========================================================
  // GROUP 1: RECOMMENDATION NAVIGATION
  // ==========================================================

  group('US-09 Recommendation Navigation', () {
    testWidgets('NAV-01 membuka detail hari pertama', (tester) async {
      await openReadingPlan(tester);
      await openRecommendedDay(tester, 1);

      expect(getDailyViewModel(tester).isCompleted, isFalse);
    });

    testWidgets('NAV-02 membuka detail hari berikutnya', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(31));

      await openRecommendedDay(tester, 32);
    });

    testWidgets('NAV-03 membuka hari pertama yang terlewat', (tester) async {
      await openReadingPlan(tester, completedDays: {1, 2, 4, 5});

      await openRecommendedDay(tester, 3);

      expect(getDailyViewModel(tester).isCompleted, isFalse);
    });

    testWidgets('NAV-04 membuka detail hari ke-365', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(364));

      await openRecommendedDay(tester, 365);

      expect(getDailyViewModel(tester).hasNewTestament, isFalse);
    });

    testWidgets('NAV-05 argument bacaan sesuai rekomendasi', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(10));

      final expectedPlan = getPlanViewModel(tester).recommendedPlan!;

      await openRecommendedDay(tester, 11);

      final context = tester.element(find.byType(DailyReadingScreen));

      final arguments = ModalRoute.of(context)!.settings.arguments;

      expect(arguments, isA<BibleReadingPlan>());
      expect(arguments, same(expectedPlan));

      final viewModel = getDailyViewModel(tester);

      expect(viewModel.day, expectedPlan.day);
      expect(viewModel.totalVerses, expectedPlan.totalVerses);
      expect(viewModel.totalChapters, expectedPlan.totalChapters);
    });
  });

  // ==========================================================
  // GROUP 2: PROGRESS REFRESH AFTER NAVIGATION
  // ==========================================================

  group('US-09 Navigation Progress Refresh', () {
    testWidgets('NAV-06 kembali tanpa perubahan progres', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(10));

      await openRecommendedDay(tester, 11);
      await goBackToPlan(tester);
      await scrollToTop(tester);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.completedCount, 10);
      expect(viewModel.recommendedDay, 11);

      expect(find.text('10 / 365 Hari'), findsOneWidget);

      expect(await progressService.getCompletedDays(), firstDays(10));
    });

    testWidgets('NAV-07 penyelesaian memperbarui jumlah progres', (
      tester,
    ) async {
      await openReadingPlan(tester);
      await openRecommendedDay(tester, 1);

      await toggleCompletion(tester, 'Tandai Selesai', true);
      await goBackToPlan(tester);
      await scrollToTop(tester);

      expect(getPlanViewModel(tester).completedCount, 1);

      expect(find.text('1 / 365 Hari'), findsOneWidget);
      expect(find.text('0.27% selesai'), findsOneWidget);

      expect(await progressService.getCompletedDays(), {1});
    });

    testWidgets('NAV-08 penyelesaian memperbarui rekomendasi', (tester) async {
      await openReadingPlan(tester, completedDays: {1, 2, 4, 5});

      await openRecommendedDay(tester, 3);
      await toggleCompletion(tester, 'Tandai Selesai', true);
      await goBackToPlan(tester);

      expect(getPlanViewModel(tester).recommendedDay, 6);

      expect(find.text('Rekomendasi: Hari ke-6'), findsOneWidget);

      await openRecommendedDay(tester, 6);
    });

    testWidgets('NAV-09 penyelesaian memperbarui progres periode', (
      tester,
    ) async {
      await openReadingPlan(tester, completedDays: firstDays(30));

      await openRecommendedDay(tester, 31);
      await toggleCompletion(tester, 'Tandai Selesai', true);
      await goBackToPlan(tester);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.getCompletedCountByPeriod(0), 31);
      expect(viewModel.getCompletedCountByPeriod(1), 0);

      await showPeriod(tester, 0);

      final tile = tester.widget<ExpansionTile>(periodFinder(0));

      expect((tile.subtitle as Text).data, 'Hari 1–31 • 31/31 selesai');
    });

    testWidgets('NAV-10 pembatalan memperbarui statistik', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(3));

      await openPeriod(tester, 0);
      await selectDay(tester, 2);

      await toggleCompletion(tester, 'Batalkan Selesai', false);

      await goBackToPlan(tester);
      await scrollToTop(tester);

      expect(getPlanViewModel(tester).completedCount, 2);

      expect(find.text('2 / 365 Hari'), findsOneWidget);
      expect(find.text('0.55% selesai'), findsOneWidget);

      expect(await progressService.getCompletedDays(), {1, 3});
    });

    testWidgets('NAV-11 pembatalan memperbarui rekomendasi', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(5));

      await openPeriod(tester, 0);
      await selectDay(tester, 3);

      await toggleCompletion(tester, 'Batalkan Selesai', false);

      await goBackToPlan(tester);
      await scrollToTop(tester);

      expect(getPlanViewModel(tester).recommendedDay, 3);

      expect(find.text('Rekomendasi: Hari ke-3'), findsOneWidget);

      await openRecommendedDay(tester, 3);
    });
  });

  // ==========================================================
  // GROUP 3: ACHIEVEMENT NAVIGATION
  // ==========================================================

  group('US-09 Achievement Navigation', () {
    testWidgets('NAV-12 penyelesaian terakhir menampilkan pencapaian', (
      tester,
    ) async {
      await openReadingPlan(tester, completedDays: firstDays(364));

      await openRecommendedDay(tester, 365);
      await toggleCompletion(tester, 'Tandai Selesai', true);
      await goBackToPlan(tester);
      await scrollToTop(tester);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.completedCount, 365);
      expect(viewModel.isAllCompleted, isTrue);
      expect(viewModel.recommendedDay, isNull);

      expect(find.text('100.00% selesai'), findsOneWidget);
      expect(find.byKey(achievementCardKey), findsOneWidget);
      expect(find.byKey(recommendationCardKey), findsNothing);
      expect(find.byKey(startReadingKey), findsNothing);
    });

    testWidgets('NAV-13 pembatalan menghilangkan pencapaian', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(365));

      expect(find.byKey(achievementCardKey), findsOneWidget);

      await openPeriod(tester, 0);
      await selectDay(tester, 1);

      await toggleCompletion(tester, 'Batalkan Selesai', false);

      await goBackToPlan(tester);
      await scrollToTop(tester);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.completedCount, 364);
      expect(viewModel.isAllCompleted, isFalse);
      expect(viewModel.recommendedDay, 1);

      expect(find.byKey(achievementCardKey), findsNothing);
      expect(find.byKey(recommendationCardKey), findsOneWidget);
      expect(find.text('99.73% selesai'), findsOneWidget);

      await openRecommendedDay(tester, 1);
    });
  });

  // ==========================================================
  // GROUP 4: RESET NAVIGATION PROTECTION
  // ==========================================================

  group('US-09 Reset Navigation Protection', () {
    testWidgets('NAV-14 navigasi detail diblokir selama reset', (tester) async {
      await openReadingPlan(tester, completedDays: firstDays(3));

      await openPeriod(tester, 0);

      final gate = Completer<void>();

      await startPendingReset(tester, gate);

      expect(find.byKey(startReadingKey), findsNothing);

      final finder = dayTile(1);

      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: planScrollable(),
          maxScrolls: 100,
        );
      }

      final titleFinder = find.descendant(
        of: finder,
        matching: find.text('Hari ke-1'),
      );

      await Scrollable.ensureVisible(
        tester.element(titleFinder),
        alignment: 0.5,
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final tile = tester.widget<ListTile>(finder);

      expect(tile.onTap, isNull);
      expect(titleFinder.hitTestable(), findsOneWidget);

      await tester.tap(titleFinder.hitTestable());
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DailyReadingScreen), findsNothing);
      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      gate.complete();

      await tester.pumpAndSettle();

      expect(getPlanViewModel(tester).isResettingProgress, isFalse);

      await selectDay(tester, 1);
    });

    testWidgets('NAV-15 navigasi kembali diblokir selama reset', (
      tester,
    ) async {
      await openReadingPlan(tester, completedDays: firstDays(3));

      final gate = Completer<void>();

      await startPendingReset(tester, gate);

      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(ReadingPlanScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(getPlanViewModel(tester).isResettingProgress, isTrue);

      gate.complete();

      await tester.pumpAndSettle();

      expect(getPlanViewModel(tester).isResettingProgress, isFalse);
      expect(getPlanViewModel(tester).completedCount, 0);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(ReadingPlanScreen), findsNothing);
    });
  });
}
