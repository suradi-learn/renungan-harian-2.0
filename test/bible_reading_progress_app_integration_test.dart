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
      'bible_progress_app_integration_',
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

  Future<void> openDay(
    WidgetTester tester, {
    int day = 1,
    int periodIndex = 0,
  }) async {
    await openApplication(tester);
    await openReadingPlan(tester);
    await openPeriod(tester, periodIndex);
    await selectDay(tester, day);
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

    expect(getPlanViewModel(tester).isDayCompleted(day), completed);
  }

  Future<List<Map<String, Object?>>> readRows(
    WidgetTester tester,
    int day,
  ) async {
    final rows = await tester.runAsync(() async {
      final db = await progressService.database;

      return db.query(tableName, where: 'day = ?', whereArgs: [day]);
    });

    return rows!;
  }

  Future<void> enableDatabaseFailure(WidgetTester tester) async {
    await tester.runAsync(() async {
      final db = await progressService.database;

      await db.execute('''
        CREATE TRIGGER reject_progress_insert
        BEFORE INSERT ON $tableName
        BEGIN
          SELECT RAISE(
            ABORT,
            'Simulated progress database failure'
          );
        END
      ''');
    });
  }

  Future<void> disableDatabaseFailure(WidgetTester tester) async {
    await tester.runAsync(() async {
      final db = await progressService.database;

      await db.execute('DROP TRIGGER IF EXISTS reject_progress_insert');
    });
  }

  Future<void> attemptFailedCompletion(WidgetTester tester) async {
    final viewModel = getDailyViewModel(tester);

    await tapVisible(tester, completionButton('Tandai Selesai'));

    await waitUntil(
      tester,
      () =>
          !viewModel.isSavingProgress && viewModel.progressErrorMessage != null,
      'Penanganan kegagalan penyimpanan',
    );

    await tester.pumpAndSettle();
  }

  // ==========================================================
  // GROUP 1: PRODUCTION CONFIGURATION
  // ==========================================================

  group('US-08 Production Configuration', () {
    testWidgets('AppRoot menyediakan Progress Service aktual', (tester) async {
      await openApplication(tester);

      final context = tester.element(find.byType(DashboardScreen));

      expect(
        context.read<BibleReadingProgressService>(),
        same(progressService),
      );

      expect(progressService.databasePath, databasePath);

      expect(File(databasePath).existsSync(), isTrue);
    });

    testWidgets('Progress Repository konsisten antarhalaman', (tester) async {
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

    testWidgets('membaca status awal dari SQLite aktual', (tester) async {
      await openDay(tester);

      final viewModel = getDailyViewModel(tester);

      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.completedAt, isNull);
      expect(viewModel.isProgressLoaded, isTrue);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(await readRows(tester, 1), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 2: COMPLETION INTEGRATION
  // ==========================================================

  group('US-08 Completion Integration', () {
    testWidgets('menandai bacaan selesai melalui UI', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      expect(getDailyViewModel(tester).isCompleted, isTrue);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      final completed = await tester.runAsync(
        () => progressService.isCompleted(1),
      );

      expect(completed, isTrue);
    });

    testWidgets('data penyelesaian tersimpan dalam tabel SQLite', (
      tester,
    ) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      final rows = await readRows(tester, 1);

      expect(rows, hasLength(1));
      expect(rows.single['day'], 1);
      expect(rows.single['is_completed'], 1);
      expect(rows.single['completed_at'], isA<String>());
    });

    testWidgets('waktu penyelesaian konsisten dengan SQLite', (tester) async {
      await openDay(tester);

      final before = DateTime.now();

      await toggleCompletion(tester, 'Tandai Selesai');

      final after = DateTime.now();

      final rows = await readRows(tester, 1);

      final timestamp = DateTime.parse(rows.single['completed_at'] as String);

      expect(timestamp.isBefore(before), isFalse);
      expect(timestamp.isAfter(after), isFalse);

      expect(getDailyViewModel(tester).completedAt, timestamp);
    });

    testWidgets('membatalkan penyelesaian melalui UI', (tester) async {
      await tester.runAsync(() => progressService.markCompleted(1));

      await openDay(tester);

      await toggleCompletion(tester, 'Batalkan Selesai');

      final viewModel = getDailyViewModel(tester);

      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.completedAt, isNull);

      expect(completionButton('Tandai Selesai'), findsOneWidget);
    });

    testWidgets('pembatalan menghapus data dari SQLite', (tester) async {
      await tester.runAsync(() => progressService.markCompleted(1));

      await openDay(tester);

      expect(await readRows(tester, 1), hasLength(1));

      await toggleCompletion(tester, 'Batalkan Selesai');

      expect(await readRows(tester, 1), isEmpty);
    });
  });

  // ==========================================================
  // GROUP 3: DATA SYNCHRONIZATION AND INTEGRITY
  // ==========================================================

  group('US-08 Data Synchronization and Integrity', () {
    testWidgets('indikator sinkron dengan SQLite aktual', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, true);

      await selectDay(tester, 1);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, false);
    });

    testWidgets('status penyelesaian antarhari independen', (tester) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, true);
      await expectDayIndicator(tester, 2, false);

      await selectDay(tester, 2);

      await toggleCompletion(tester, 'Tandai Selesai');

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, true);
      await expectDayIndicator(tester, 2, true);
      await expectDayIndicator(tester, 3, false);

      final completedDays = await tester.runAsync(
        progressService.getCompletedDays,
      );

      expect(completedDays, equals({1, 2}));
    });

    testWidgets('menyelesaikan bacaan hari ke-365', (tester) async {
      await openDay(tester, day: 365, periodIndex: 11);

      expect(find.text('Perjanjian Baru'), findsNothing);

      await toggleCompletion(tester, 'Tandai Selesai');

      final rows = await readRows(tester, 365);

      expect(rows, hasLength(1));
      expect(rows.single['day'], 365);
      expect(rows.single['is_completed'], 1);

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 365, true);
    });

    testWidgets('Repository mencegah duplikasi data penyelesaian', (
      tester,
    ) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      final originalRows = await readRows(tester, 1);

      final originalTimestamp = originalRows.single['completed_at'];

      final repository = getRepository(tester, find.byType(DailyReadingScreen));

      await tester.runAsync(() async {
        await Future.wait([
          repository.markCompleted(1),
          repository.markCompleted(1),
          repository.markCompleted(1),
        ]);
      });

      final rows = await readRows(tester, 1);

      expect(rows, hasLength(1));

      expect(rows.single['completed_at'], originalTimestamp);
    });
  });

  // ==========================================================
  // GROUP 4: DATABASE ERROR HANDLING
  // ==========================================================

  group('US-08 Database Error Handling', () {
    testWidgets('menangani kegagalan penyimpanan SQLite', (tester) async {
      await openDay(tester);

      await enableDatabaseFailure(tester);

      try {
        await attemptFailedCompletion(tester);

        final viewModel = getDailyViewModel(tester);

        expect(viewModel.isSavingProgress, isFalse);
        expect(viewModel.isCompleted, isFalse);
        expect(viewModel.isProgressLoaded, isFalse);

        expect(
          viewModel.progressErrorMessage,
          'Gagal memperbarui status penyelesaian bacaan.',
        );

        expect(await readRows(tester, 1), isEmpty);

        expect(tester.takeException(), isNull);
      } finally {
        await disableDatabaseFailure(tester);
      }
    });

    testWidgets('memulihkan aplikasi setelah kegagalan SQLite', (tester) async {
      await openDay(tester);

      await enableDatabaseFailure(tester);

      try {
        await attemptFailedCompletion(tester);
      } finally {
        await disableDatabaseFailure(tester);
      }

      final viewModel = getDailyViewModel(tester);

      final retryButton = find.widgetWithText(ElevatedButton, 'Coba Lagi');

      expect(retryButton, findsOneWidget);

      await tapVisible(tester, retryButton);

      await waitUntil(
        tester,
        () => viewModel.isProgressLoaded && !viewModel.isProgressLoading,
        'Pemulihan status progress',
      );

      await tester.pumpAndSettle();

      expect(viewModel.progressErrorMessage, isNull);
      expect(viewModel.isCompleted, isFalse);

      await toggleCompletion(tester, 'Tandai Selesai');

      expect(viewModel.isCompleted, isTrue);

      expect(await readRows(tester, 1), hasLength(1));

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, true);
    });
  });

  // ==========================================================
  // GROUP 5: RESPONSIVE APPLICATION INTEGRATION
  // ==========================================================

  group('US-08 Responsive Application Integration', () {
    testWidgets('integrasi aplikasi pada layar 360 x 800', (tester) async {
      tester.view.devicePixelRatio = 1.0;

      tester.view.physicalSize = const Size(360, 800);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await openDay(tester);

      final button = completionButton('Tandai Selesai');

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();

      expect(button.hitTestable(), findsOneWidget);

      final size = tester.getSize(button);

      expect(size.width, greaterThan(0));
      expect(size.width, lessThanOrEqualTo(360));

      await toggleCompletion(tester, 'Tandai Selesai');

      expect(await readRows(tester, 1), hasLength(1));

      await goBackToReadingPlan(tester);

      await expectDayIndicator(tester, 1, true);

      expect(tester.takeException(), isNull);
    });
  });
}
