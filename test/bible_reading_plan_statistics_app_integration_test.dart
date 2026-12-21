import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_progress_service.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validJson;
  late Directory temporaryDirectory;
  late String databasePath;

  late BibleReadingPlanService readingPlanService;
  late BibleReadingProgressService progressService;

  const tableName = BibleReadingProgressService.tableName;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    validJson = await File(BibleReadingPlanService.assetPath).readAsString();

    await BibleDatabaseService.database;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'bible_statistics_app_integration_',
    );

    addTearDown(() async {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    databasePath = p.join(
      temporaryDirectory.path,
      BibleReadingProgressService.databaseName,
    );

    progressService = BibleReadingProgressService(databasePath: databasePath);

    addTearDown(progressService.closeDatabase);

    await progressService.database;

    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );
  });

  tearDownAll(() async {
    await BibleDatabaseService.closeDatabase();
  });

  // ==========================================================
  // APPLICATION INTEGRATION HELPERS
  // ==========================================================

  Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition,
    String description,
  ) async {
    for (var attempt = 0; attempt < 300; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));

      if (condition()) {
        return;
      }

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
    }

    fail('Kondisi tidak tercapai: $description');
  }

  Future<void> waitForText(WidgetTester tester, String text) async {
    await waitUntil(tester, () => find.text(text).evaluate().isNotEmpty, text);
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

  BibleReadingPlanViewModel getPlanViewModel(WidgetTester tester) {
    return tester
        .element(find.byType(ReadingPlanScreen))
        .read<BibleReadingPlanViewModel>();
  }

  DailyReadingViewModel getDailyViewModel(WidgetTester tester) {
    return tester
        .element(find.byType(DailyReadingScreen))
        .read<DailyReadingViewModel>();
  }

  BibleReadingProgressRepository getRepository(
    WidgetTester tester,
    Finder finder,
  ) {
    return tester.element(finder).read<BibleReadingProgressRepository>();
  }

  Future<void> openReadingPlan(WidgetTester tester) async {
    await tapVisible(tester, find.text('Baca Alkitab 365 Hari'));

    await waitForText(tester, 'Daftar Periode Bacaan');

    final viewModel = getPlanViewModel(tester);

    await waitUntil(
      tester,
      () => viewModel.isProgressLoaded,
      'Progress daftar bacaan berhasil dimuat',
    );

    await tester.pumpAndSettle();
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

    final viewModel = getDailyViewModel(tester);

    await waitUntil(
      tester,
      () => viewModel.isProgressLoaded,
      'Progress detail bacaan berhasil dimuat',
    );

    await tester.pumpAndSettle();

    expect(viewModel.day, day);
    expect(viewModel.state, DailyReadingState.success);
  }

  Finder completionButton(String label) {
    return find.widgetWithText(ElevatedButton, label);
  }

  Future<void> toggleCompletion(WidgetTester tester, String label) async {
    final viewModel = getDailyViewModel(tester);

    final expectedStatus = !viewModel.isCompleted;

    await tapVisible(tester, completionButton(label));

    await waitUntil(
      tester,
      () =>
          !viewModel.isSavingProgress &&
          viewModel.isProgressLoaded &&
          viewModel.isCompleted == expectedStatus,
      'Penyimpanan progress berhasil',
    );

    await tester.pumpAndSettle();
  }

  Future<void> goBackToReadingPlan(WidgetTester tester) async {
    await tester.pageBack();

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await waitUntil(
      tester,
      () => find.byType(ReadingPlanScreen).evaluate().isNotEmpty,
      'Kembali ke ReadingPlanScreen',
    );

    final viewModel = getPlanViewModel(tester);

    await waitUntil(
      tester,
      () => viewModel.isProgressLoaded && !viewModel.isProgressLoading,
      'Pembaruan progress daftar bacaan',
    );

    await tester.pumpAndSettle();
  }

  // ==========================================================
  // STATISTICS INTEGRATION HELPERS
  // ==========================================================

  Set<int> firstDays(int count) {
    return Set<int>.from(List<int>.generate(count, (index) => index + 1));
  }

  Future<void> seedCompletedDays(
    WidgetTester tester,
    Iterable<int> days,
  ) async {
    await tester.runAsync(() async {
      for (final day in days) {
        await progressService.markCompleted(day);
      }
    });
  }

  Future<Set<int>> readCompletedDays(WidgetTester tester) async {
    final result = await tester.runAsync(progressService.getCompletedDays);

    return result!;
  }

  Future<List<Map<String, Object?>>> readDatabaseRows(
    WidgetTester tester,
  ) async {
    final result = await tester.runAsync(() async {
      final db = await progressService.database;

      return db.query(tableName, orderBy: 'day ASC');
    });

    return result!;
  }

  Future<void> openStatistics(
    WidgetTester tester, {
    Iterable<int> completedDays = const <int>[],
  }) async {
    await seedCompletedDays(tester, completedDays);

    await openApplication(tester);
    await openReadingPlan(tester);

    final repository = getRepository(tester, find.byType(ReadingPlanScreen));

    expect(getPlanViewModel(tester).progressRepository, same(repository));
  }

  Future<void> scrollToTop(WidgetTester tester) async {
    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.pumpAndSettle();

    // Menggunakan gesture scroll seperti interaksi pengguna.
    for (var attempt = 0; attempt < 10; attempt++) {
      final position = tester.state<ScrollableState>(scrollable).position;

      if ((position.pixels - position.minScrollExtent).abs() < 0.01) {
        break;
      }

      await tester.drag(scrollable, const Offset(0, 500));

      await tester.pumpAndSettle();
    }

    final position = tester.state<ScrollableState>(scrollable).position;

    expect(
      position.pixels,
      closeTo(position.minScrollExtent, 0.01),
      reason: 'Posisi scroll harus berada di awal daftar bacaan.',
    );
  }

  Future<void> expectStatistics(WidgetTester tester, int completed) async {
    final viewModel = getPlanViewModel(tester);

    final countText = '$completed / 365 Hari';

    final percentageText =
        '${(completed / 365 * 100).toStringAsFixed(2)}% selesai';

    // Menunggu pembaruan data dari SQLite.
    await waitUntil(
      tester,
      () =>
          viewModel.isProgressLoaded &&
          !viewModel.isProgressLoading &&
          viewModel.completedCount == completed,
      'Statistik bacaan selesai diperbarui',
    );

    // Menunggu struktur ListView selesai diperbarui.
    await tester.pumpAndSettle();

    // Mengembalikan posisi scroll setelah refresh selesai.
    await scrollToTop(tester);

    final scrollable = find
        .descendant(
          of: find.byType(ReadingPlanScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    final position = tester.state<ScrollableState>(scrollable).position;

    expect(position.pixels, closeTo(position.minScrollExtent, 0.01));

    expect(viewModel.isProgressLoaded, isTrue);
    expect(viewModel.isProgressLoading, isFalse);
    expect(viewModel.completedCount, completed);
    expect(viewModel.remainingCount, 365 - completed);

    expect(find.byKey(const ValueKey('reading_progress_card')), findsOneWidget);

    expect(find.text(countText), findsOneWidget);

    expect(find.text(percentageText), findsOneWidget);

    final progressBar = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('reading_progress_bar')),
    );

    expect(progressBar.value, closeTo(completed / 365, 0.0000001));
  }

  Future<void> expectRecommendation(WidgetTester tester, int day) async {
    await scrollToTop(tester);

    expect(getPlanViewModel(tester).recommendedDay, day);

    expect(find.text('Rekomendasi: Hari ke-$day'), findsOneWidget);

    expect(find.byKey(const ValueKey('start_reading_button')), findsOneWidget);
  }

  Future<void> openRecommendedDay(WidgetTester tester, int expectedDay) async {
    await scrollToTop(tester);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('start_reading_button')),
    );

    await waitForText(tester, 'Perjanjian Lama');

    final viewModel = getDailyViewModel(tester);

    await waitUntil(
      tester,
      () => viewModel.isProgressLoaded,
      'Progress detail rekomendasi berhasil dimuat',
    );

    await tester.pumpAndSettle();

    expect(viewModel.day, expectedDay);
    expect(viewModel.state, DailyReadingState.success);

    expect(find.text('Bacaan Hari ke-$expectedDay'), findsOneWidget);
  }

  Future<void> openResetDialog(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.byKey(const ValueKey('reading_progress_menu')),
    );

    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Reset Progres'));

    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('reading_progress_reset_dialog')),
      findsOneWidget,
    );

    expect(find.text('Reset Progres Bacaan?'), findsOneWidget);
  }

  Future<void> confirmReset(
    WidgetTester tester, {
    bool expectSuccess = true,
  }) async {
    final viewModel = getPlanViewModel(tester);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('confirm_reset_progress_button')),
    );

    await waitUntil(
      tester,
      () =>
          !viewModel.isResettingProgress &&
          (expectSuccess
              ? viewModel.isProgressLoaded && viewModel.completedCount == 0
              : viewModel.progressErrorMessage != null),
      'Operasi reset progres selesai',
    );

    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('reading_progress_reset_dialog')),
      findsNothing,
    );
  }

  Future<void> enableResetFailure(WidgetTester tester) async {
    await tester.runAsync(() async {
      final db = await progressService.database;

      await db.execute('''
        CREATE TRIGGER reject_progress_delete
        BEFORE DELETE ON $tableName
        WHEN OLD.day = 2
        BEGIN
          SELECT RAISE(
            ABORT,
            'Simulated progress reset failure'
          );
        END
      ''');
    });
  }

  Future<void> disableResetFailure(WidgetTester tester) async {
    await tester.runAsync(() async {
      final db = await progressService.database;

      await db.execute('DROP TRIGGER IF EXISTS reject_progress_delete');
    });
  }

  // ==========================================================
  // GROUP 1: PROGRESS STATISTICS
  // ==========================================================

  group('US-09 Integration Progress Statistics', () {
    testWidgets('INT-01 database kosong menampilkan nol', (tester) async {
      await openStatistics(tester);

      await expectStatistics(tester, 0);

      expect(await readDatabaseRows(tester), isEmpty);
      expect(await readCompletedDays(tester), isEmpty);
    });

    testWidgets('INT-02 jumlah progres sesuai SQLite', (tester) async {
      final days = firstDays(45);

      await openStatistics(tester, completedDays: days);

      await expectStatistics(tester, 45);

      expect(await readCompletedDays(tester), equals(days));

      expect(await readDatabaseRows(tester), hasLength(45));
    });

    testWidgets('INT-03 persentase progres akurat', (tester) async {
      await openStatistics(tester, completedDays: firstDays(45));

      await expectStatistics(tester, 45);

      expect(find.text('12.33% selesai'), findsOneWidget);

      expect(
        getPlanViewModel(tester).progressPercentage,
        closeTo(45 / 365 * 100, 0.0000001),
      );
    });

    testWidgets('INT-04 progress bar sesuai SQLite', (tester) async {
      await openStatistics(tester, completedDays: firstDays(180));

      await expectStatistics(tester, 180);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('reading_progress_bar')),
      );

      expect(indicator.value, closeTo(180 / 365, 0.0000001));

      expect(await readDatabaseRows(tester), hasLength(180));
    });
  });

  // ==========================================================
  // GROUP 2: READING RECOMMENDATION
  // ==========================================================

  group('US-09 Integration Reading Recommendation', () {
    testWidgets('INT-05 rekomendasi hari pertama', (tester) async {
      await openStatistics(tester);

      await expectRecommendation(tester, 1);
    });

    testWidgets('INT-06 rekomendasi hari yang terlewat', (tester) async {
      await openStatistics(tester, completedDays: {1, 2, 4, 5, 365});

      await expectRecommendation(tester, 3);

      expect(await readCompletedDays(tester), equals({1, 2, 4, 5, 365}));
    });

    testWidgets('INT-07 membuka detail rekomendasi', (tester) async {
      await openStatistics(tester, completedDays: firstDays(10));

      await openRecommendedDay(tester, 11);

      expect(getDailyViewModel(tester).isCompleted, isFalse);

      expect(completionButton('Tandai Selesai'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 3: COMPLETION INTEGRATION
  // ==========================================================

  group('US-09 Integration Reading Completion', () {
    testWidgets('INT-08 penyelesaian tersimpan di SQLite', (tester) async {
      await openStatistics(tester);

      await openRecommendedDay(tester, 1);

      await toggleCompletion(tester, 'Tandai Selesai');

      final rows = await readDatabaseRows(tester);

      expect(rows, hasLength(1));
      expect(rows.single['day'], 1);
      expect(rows.single['is_completed'], 1);
      expect(rows.single['completed_at'], isNotNull);

      expect(getDailyViewModel(tester).isCompleted, isTrue);
    });

    testWidgets('INT-09 penyelesaian memperbarui statistik', (tester) async {
      await openStatistics(tester, completedDays: firstDays(10));

      await openRecommendedDay(tester, 11);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 11);

      expect(await readCompletedDays(tester), equals(firstDays(11)));
    });

    testWidgets('INT-10 penyelesaian memperbarui rekomendasi', (tester) async {
      await openStatistics(tester, completedDays: {1, 2, 4});

      await openRecommendedDay(tester, 3);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectRecommendation(tester, 5);

      expect(await readCompletedDays(tester), equals({1, 2, 3, 4}));
    });

    testWidgets('INT-11 penyelesaian memperbarui periode', (tester) async {
      await openStatistics(tester, completedDays: firstDays(30));

      await openRecommendedDay(tester, 31);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 31);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.getCompletedCountByPeriod(0), 31);

      expect(viewModel.getCompletedCountByPeriod(1), 0);

      await openPeriod(tester, 0);

      expect(find.text('Hari 1–31 • 31/31 selesai'), findsOneWidget);

      expect(await readCompletedDays(tester), equals(firstDays(31)));
    });
  });

  // ==========================================================
  // GROUP 4: CANCELLATION INTEGRATION
  // ==========================================================

  group('US-09 Integration Reading Cancellation', () {
    testWidgets('INT-12 pembatalan menghapus progres SQLite', (tester) async {
      await openStatistics(tester, completedDays: {1, 2, 3});

      await openPeriod(tester, 0);
      await selectDay(tester, 2);

      await toggleCompletion(tester, 'Batalkan Selesai');

      expect(await readCompletedDays(tester), equals({1, 3}));

      final rows = await readDatabaseRows(tester);

      expect(rows, hasLength(2));

      expect(rows.any((row) => row['day'] == 2), isFalse);

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 2);
    });

    testWidgets('INT-13 pembatalan memperbarui rekomendasi', (tester) async {
      await openStatistics(tester, completedDays: firstDays(5));

      await expectRecommendation(tester, 6);

      await openPeriod(tester, 0);
      await selectDay(tester, 2);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBackToReadingPlan(tester);

      await expectRecommendation(tester, 2);

      expect(await readCompletedDays(tester), equals({1, 3, 4, 5}));
    });
  });

  // ==========================================================
  // GROUP 5: ACHIEVEMENT INTEGRATION
  // ==========================================================

  group('US-09 Integration Reading Achievement', () {
    testWidgets('INT-14 pencapaian setelah 365 hari selesai', (tester) async {
      await openStatistics(tester, completedDays: firstDays(364));

      await openRecommendedDay(tester, 365);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 365);

      expect(getPlanViewModel(tester).isAllCompleted, isTrue);

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsOneWidget,
      );

      expect(find.text('Selamat!'), findsOneWidget);

      expect(find.byKey(const ValueKey('start_reading_button')), findsNothing);

      expect(await readCompletedDays(tester), equals(firstDays(365)));
    });

    testWidgets('INT-15 pembatalan menghilangkan pencapaian', (tester) async {
      await openStatistics(tester, completedDays: firstDays(365));

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsOneWidget,
      );

      await openPeriod(tester, 0);
      await selectDay(tester, 1);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 364);
      await expectRecommendation(tester, 1);

      expect(getPlanViewModel(tester).isAllCompleted, isFalse);

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsNothing,
      );

      final days = await readCompletedDays(tester);

      expect(days, hasLength(364));
      expect(days.contains(1), isFalse);
    });
  });

  // ==========================================================
  // GROUP 6: RESET PROGRESS INTEGRATION
  // ==========================================================

  group('US-09 Integration Reset Progress', () {
    testWidgets('INT-16 batal reset mempertahankan database', (tester) async {
      await openStatistics(tester, completedDays: firstDays(10));

      final before = await readDatabaseRows(tester);

      await openResetDialog(tester);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('cancel_reset_progress_button')),
      );

      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('reading_progress_reset_dialog')),
        findsNothing,
      );

      await expectStatistics(tester, 10);

      expect(await readDatabaseRows(tester), equals(before));
    });

    testWidgets('INT-17 reset menghapus seluruh progres SQLite', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: firstDays(365));

      expect(await readDatabaseRows(tester), hasLength(365));

      await openResetDialog(tester);
      await confirmReset(tester);

      await expectStatistics(tester, 0);
      await expectRecommendation(tester, 1);

      expect(await readDatabaseRows(tester), isEmpty);
      expect(await readCompletedDays(tester), isEmpty);

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsNothing,
      );
    });

    testWidgets('INT-18 reset mempertahankan jadwal dan Alkitab', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: firstDays(10));

      final plansBefore = await tester.runAsync(readingPlanService.getAllPlans);

      final versesBefore = await tester.runAsync(
        () => BibleDatabaseService.getVerses(book: 1, chapter: 1),
      );

      expect(plansBefore, hasLength(365));
      expect(versesBefore, hasLength(31));

      await openResetDialog(tester);
      await confirmReset(tester);

      final plansAfter = await tester.runAsync(readingPlanService.getAllPlans);

      final versesAfter = await tester.runAsync(
        () => BibleDatabaseService.getVerses(book: 1, chapter: 1),
      );

      expect(
        plansAfter!.map((plan) => plan.toJson()).toList(),
        equals(plansBefore!.map((plan) => plan.toJson()).toList()),
      );

      expect(versesAfter, equals(versesBefore));

      expect(await readDatabaseRows(tester), isEmpty);

      await openRecommendedDay(tester, 1);

      expect(getDailyViewModel(tester).state, DailyReadingState.success);

      expect(getDailyViewModel(tester).isCompleted, isFalse);
    });
  });

  // ==========================================================
  // GROUP 7: ERROR HANDLING AND RECOVERY
  // ==========================================================

  group('US-09 Integration Reset Error Handling', () {
    testWidgets('INT-19 kegagalan reset mempertahankan data', (tester) async {
      await openStatistics(tester, completedDays: {1, 2, 3});

      final before = await readDatabaseRows(tester);

      await enableResetFailure(tester);

      await openResetDialog(tester);

      await confirmReset(tester, expectSuccess: false);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.isProgressLoaded, isFalse);

      expect(viewModel.progressErrorMessage, 'Gagal mereset progres bacaan.');

      expect(find.byKey(const ValueKey('reading_progress_card')), findsNothing);

      expect(find.text('Gagal mereset progres bacaan.'), findsWidgets);

      expect(await readDatabaseRows(tester), equals(before));

      expect(await readCompletedDays(tester), equals({1, 2, 3}));
    });

    testWidgets('INT-20 aplikasi pulih setelah kegagalan reset', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: {1, 2, 3});

      await enableResetFailure(tester);

      await openResetDialog(tester);

      await confirmReset(tester, expectSuccess: false);

      expect(await readCompletedDays(tester), equals({1, 2, 3}));

      await disableResetFailure(tester);

      await tapVisible(tester, find.text('Coba Lagi'));

      final viewModel = getPlanViewModel(tester);

      await waitUntil(
        tester,
        () => viewModel.isProgressLoaded && !viewModel.isProgressLoading,
        'Pemulihan progres setelah kegagalan reset',
      );

      await tester.pumpAndSettle();

      await expectStatistics(tester, 3);
      await expectRecommendation(tester, 4);

      expect(viewModel.progressErrorMessage, isNull);

      await openResetDialog(tester);
      await confirmReset(tester);

      await expectStatistics(tester, 0);
      await expectRecommendation(tester, 1);

      expect(await readDatabaseRows(tester), isEmpty);

      await openRecommendedDay(tester, 1);

      await toggleCompletion(tester, 'Tandai Selesai');

      expect(await readCompletedDays(tester), equals({1}));
    });
  });
}
