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
      'bible_statistics_persistence_',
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

  // ==========================================================
  // APPLICATION PERSISTENCE HELPERS
  // ==========================================================

  Future<void> restartApplication(WidgetTester tester) async {
    final previousService = progressService;

    final previousViewModel = getPlanViewModel(tester);

    final previousRepository = getRepository(
      tester,
      find.byType(ReadingPlanScreen),
    );

    // Menghapus seluruh widget aplikasi dari widget tree.
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpAndSettle();

    // Menutup koneksi lama dan membuka database yang sama
    // menggunakan instance service baru.
    await tester.runAsync(() async {
      final previousDatabase = await previousService.database;

      await previousService.closeDatabase();

      expect(previousDatabase.isOpen, isFalse);

      expect(File(databasePath).existsSync(), isTrue);

      progressService = BibleReadingProgressService(databasePath: databasePath);

      addTearDown(progressService.closeDatabase);

      final reopenedDatabase = await progressService.database;

      expect(reopenedDatabase.isOpen, isTrue);

      expect(reopenedDatabase, isNot(same(previousDatabase)));
    });

    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );

    await openApplication(tester);

    await openReadingPlan(tester);

    final restoredViewModel = getPlanViewModel(tester);

    final restoredRepository = getRepository(
      tester,
      find.byType(ReadingPlanScreen),
    );

    expect(progressService, isNot(same(previousService)));

    expect(restoredViewModel, isNot(same(previousViewModel)));

    expect(restoredRepository, isNot(same(previousRepository)));

    expect(restoredViewModel.progressRepository, same(restoredRepository));

    expect(restoredViewModel.isProgressLoaded, isTrue);

    expect(tester.takeException(), isNull);
  }

  // ==========================================================
  // GROUP 1: STATISTICS PERSISTENCE
  // ==========================================================

  group('US-09 Statistics Persistence', () {
    testWidgets('PER-01 database kosong tetap nol setelah restart', (
      tester,
    ) async {
      await openStatistics(tester);

      await expectStatistics(tester, 0);

      await restartApplication(tester);

      await expectStatistics(tester, 0);

      await expectRecommendation(tester, 1);

      expect(await readDatabaseRows(tester), isEmpty);

      expect(await readCompletedDays(tester), isEmpty);

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-02 statistik parsial dan timestamp bertahan', (
      tester,
    ) async {
      final days = firstDays(45);

      await openStatistics(tester, completedDays: days);

      final originalRows = await readDatabaseRows(tester);

      await expectStatistics(tester, 45);

      await restartApplication(tester);

      await expectStatistics(tester, 45);

      expect(find.text('12.33% selesai'), findsOneWidget);

      expect(await readCompletedDays(tester), equals(days));

      expect(await readDatabaseRows(tester), equals(originalRows));

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-03 rekomendasi hari terlewat bertahan', (tester) async {
      const days = <int>{1, 2, 4, 5, 6};

      await openStatistics(tester, completedDays: days);

      await expectRecommendation(tester, 3);

      await restartApplication(tester);

      await expectStatistics(tester, 5);

      await expectRecommendation(tester, 3);

      expect(await readCompletedDays(tester), equals(days));

      await openRecommendedDay(tester, 3);

      expect(getDailyViewModel(tester).isCompleted, isFalse);

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-04 progres setiap periode bertahan', (tester) async {
      final days = <int>{...firstDays(31), 32, 33, 60, 365};

      await openStatistics(tester, completedDays: days);

      await restartApplication(tester);

      await expectStatistics(tester, 35);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.getCompletedCountByPeriod(0), 31);

      expect(viewModel.getCompletedCountByPeriod(1), 2);

      expect(viewModel.getCompletedCountByPeriod(2), 1);

      for (var period = 3; period < 11; period++) {
        expect(viewModel.getCompletedCountByPeriod(period), 0);
      }

      expect(viewModel.getCompletedCountByPeriod(11), 1);

      expect(await readCompletedDays(tester), equals(days));

      await openPeriod(tester, 0);

      expect(find.text('Hari 1–31 • 31/31 selesai'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-05 pencapaian 365 hari bertahan setelah restart', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: firstDays(365));

      await restartApplication(tester);

      await expectStatistics(tester, 365);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.isAllCompleted, isTrue);

      expect(viewModel.recommendedDay, isNull);

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsOneWidget,
      );

      expect(find.text('100.00% selesai'), findsOneWidget);

      expect(find.text('Seluruh 365 hari telah diselesaikan.'), findsOneWidget);

      expect(
        find.byKey(const ValueKey('reading_recommendation_card')),
        findsNothing,
      );

      expect(await readCompletedDays(tester), equals(firstDays(365)));

      expect(await readDatabaseRows(tester), hasLength(365));

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 2: COMPLETION CANCELLATION PERSISTENCE
  // ==========================================================

  group('US-09 Cancellation Persistence', () {
    testWidgets('PER-06 pembatalan penyelesaian bertahan setelah restart', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: firstDays(3));

      await openPeriod(tester, 0);

      await selectDay(tester, 2);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 2);

      await restartApplication(tester);

      await expectStatistics(tester, 2);

      await expectRecommendation(tester, 2);

      expect(await readCompletedDays(tester), equals(<int>{1, 3}));

      final restored = await tester.runAsync(
        () => progressService.getProgressByDay(2),
      );

      expect(restored, isNotNull);

      expect(restored!.isCompleted, isFalse);

      expect(restored.completedAt, isNull);

      await openRecommendedDay(tester, 2);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 3: RESET PERSISTENCE
  // ==========================================================

  group('US-09 Reset Persistence', () {
    testWidgets('PER-07 hasil reset bertahan setelah restart', (tester) async {
      await openStatistics(tester, completedDays: firstDays(365));

      await openResetDialog(tester);

      await confirmReset(tester);

      expect(await readDatabaseRows(tester), isEmpty);

      await restartApplication(tester);

      await expectStatistics(tester, 0);

      await expectRecommendation(tester, 1);

      expect(await readDatabaseRows(tester), isEmpty);

      expect(await readCompletedDays(tester), isEmpty);

      final viewModel = getPlanViewModel(tester);

      expect(viewModel.isAllCompleted, isFalse);

      for (var period = 0; period < 12; period++) {
        expect(viewModel.getCompletedCountByPeriod(period), 0);
      }

      expect(
        find.byKey(const ValueKey('reading_achievement_card')),
        findsNothing,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-08 pembatalan reset mempertahankan seluruh data', (
      tester,
    ) async {
      final days = firstDays(45);

      await openStatistics(tester, completedDays: days);

      final originalRows = await readDatabaseRows(tester);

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

      expect(await readDatabaseRows(tester), equals(originalRows));

      await restartApplication(tester);

      await expectStatistics(tester, 45);

      await expectRecommendation(tester, 46);

      expect(await readDatabaseRows(tester), equals(originalRows));

      expect(await readCompletedDays(tester), equals(days));

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-09 kegagalan reset tidak merusak data setelah restart', (
      tester,
    ) async {
      final days = firstDays(3);

      await openStatistics(tester, completedDays: days);

      final originalRows = await readDatabaseRows(tester);

      await enableResetFailure(tester);

      await openResetDialog(tester);

      await confirmReset(tester, expectSuccess: false);

      expect(getPlanViewModel(tester).progressErrorMessage, isNotNull);

      expect(await readDatabaseRows(tester), equals(originalRows));

      await restartApplication(tester);

      await expectStatistics(tester, 3);

      await expectRecommendation(tester, 4);

      expect(await readDatabaseRows(tester), equals(originalRows));

      expect(await readCompletedDays(tester), equals(days));

      // Menghapus simulasi kegagalan setelah database
      // berhasil dibuka kembali.
      await disableResetFailure(tester);

      await openResetDialog(tester);

      await confirmReset(tester);

      await restartApplication(tester);

      await expectStatistics(tester, 0);

      await expectRecommendation(tester, 1);

      expect(await readDatabaseRows(tester), isEmpty);

      expect(tester.takeException(), isNull);
    });

    testWidgets('PER-10 progres baru setelah reset bertahan setelah restart', (
      tester,
    ) async {
      await openStatistics(tester, completedDays: firstDays(10));

      await openResetDialog(tester);

      await confirmReset(tester);

      await restartApplication(tester);

      await expectStatistics(tester, 0);

      await expectRecommendation(tester, 1);

      await openRecommendedDay(tester, 1);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectStatistics(tester, 1);

      final newRows = await readDatabaseRows(tester);

      expect(newRows, hasLength(1));

      expect(newRows.single['day'], 1);

      expect(newRows.single['is_completed'], 1);

      expect(newRows.single['completed_at'], isNotNull);

      await restartApplication(tester);

      await expectStatistics(tester, 1);

      await expectRecommendation(tester, 2);

      expect(find.text('0.27% selesai'), findsOneWidget);

      expect(await readCompletedDays(tester), equals(<int>{1}));

      expect(await readDatabaseRows(tester), equals(newRows));

      expect(tester.takeException(), isNull);
    });
  });
}
