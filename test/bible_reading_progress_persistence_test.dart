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

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    validJson = await File(BibleReadingPlanService.assetPath).readAsString();

    await BibleDatabaseService.database;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'bible_progress_persistence_',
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

  // ==========================================================
  // PERSISTENCE TESTING HELPERS
  // ==========================================================

  Future<void> reopenDatabase() async {
    await progressService.closeDatabase();

    progressService = BibleReadingProgressService(databasePath: databasePath);

    addTearDown(progressService.closeDatabase);

    await progressService.database;
  }

  Future<void> restartApplication(WidgetTester tester) async {
    // Melepaskan seluruh widget dan Provider aplikasi.
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpAndSettle();

    // Menutup koneksi lama dan membuat Service baru.
    await tester.runAsync(() async {
      await reopenDatabase();
    });

    // Membuat instance Reading Plan Service baru.
    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );

    // Membuat ulang aplikasi.
    await openApplication(tester);
  }

  Future<void> reopenDay(
    WidgetTester tester, {
    int day = 1,
    int periodIndex = 0,
  }) async {
    await restartApplication(tester);

    await openReadingPlan(tester);

    await openPeriod(tester, periodIndex);

    await selectDay(tester, day);
  }

  // ==========================================================
  // GROUP 1: DATABASE PERSISTENCE
  // ==========================================================

  group('US-08 Database Persistence', () {
    test('status penyelesaian bertahan setelah database ditutup', () async {
      await progressService.markCompleted(1);

      final previousService = progressService;

      final previousDatabase = await progressService.database;

      await reopenDatabase();

      expect(previousDatabase.isOpen, isFalse);

      expect(progressService, isNot(same(previousService)));

      expect(File(databasePath).existsSync(), isTrue);

      expect(await progressService.isCompleted(1), isTrue);
    });

    test(
      'waktu penyelesaian bertahan setelah database dibuka kembali',
      () async {
        await progressService.markCompleted(1);

        final original = await progressService.getProgressByDay(1);

        expect(original.completedAt, isNotNull);

        await reopenDatabase();

        final restored = await progressService.getProgressByDay(1);

        expect(restored.day, 1);
        expect(restored.isCompleted, isTrue);
        expect(restored.completedAt, original.completedAt);
      },
    );

    test(
      'pembatalan penyelesaian bertahan setelah database dibuka kembali',
      () async {
        await progressService.markCompleted(1);

        await progressService.markIncomplete(1);

        await reopenDatabase();

        final restored = await progressService.getProgressByDay(1);

        expect(restored.isCompleted, isFalse);
        expect(restored.completedAt, isNull);
        expect(await progressService.getCompletedDays(), isEmpty);
      },
    );

    test('penyelesaian beberapa hari tetap tersimpan', () async {
      await progressService.markCompleted(1);
      await progressService.markCompleted(2);
      await progressService.markCompleted(31);
      await progressService.markCompleted(100);

      await reopenDatabase();

      expect(await progressService.getCompletedDays(), equals({1, 2, 31, 100}));

      expect(await progressService.isCompleted(3), isFalse);
      expect(await progressService.isCompleted(101), isFalse);
    });

    test('persistensi hari pertama dan hari ke-365', () async {
      await progressService.markCompleted(1);
      await progressService.markCompleted(365);

      await reopenDatabase();

      expect(await progressService.isCompleted(1), isTrue);
      expect(await progressService.isCompleted(365), isTrue);
      expect(await progressService.isCompleted(364), isFalse);

      expect(await progressService.getCompletedDays(), equals({1, 365}));
    });

    test('data konsisten setelah database dibuka berulang kali', () async {
      await progressService.markCompleted(1);

      final original = await progressService.getProgressByDay(1);

      for (var session = 0; session < 3; session++) {
        await reopenDatabase();

        final restored = await progressService.getProgressByDay(1);

        expect(restored.isCompleted, isTrue);
        expect(restored.completedAt, original.completedAt);

        expect(await progressService.getCompletedDays(), equals({1}));
      }
    });
  });

  // ==========================================================
  // GROUP 2: APPLICATION LIFECYCLE PERSISTENCE
  // ==========================================================

  group('US-08 Application Lifecycle Persistence', () {
    testWidgets('status penyelesaian bertahan setelah AppRoot dibuat ulang', (
      tester,
    ) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      final previousService = progressService;

      final previousViewModel = getDailyViewModel(tester);

      final previousRepository = getRepository(
        tester,
        find.byType(DailyReadingScreen),
      );

      final originalTimestamp = previousViewModel.completedAt;

      expect(originalTimestamp, isNotNull);

      await reopenDay(tester);

      final restoredViewModel = getDailyViewModel(tester);

      final restoredRepository = getRepository(
        tester,
        find.byType(DailyReadingScreen),
      );

      expect(progressService, isNot(same(previousService)));

      expect(restoredViewModel, isNot(same(previousViewModel)));

      expect(restoredRepository, isNot(same(previousRepository)));

      expect(restoredViewModel.isProgressLoaded, isTrue);
      expect(restoredViewModel.isCompleted, isTrue);

      expect(restoredViewModel.completedAt, originalTimestamp);

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'indikator penyelesaian bertahan setelah aplikasi dibuat ulang',
      (tester) async {
        await openDay(tester);

        await toggleCompletion(tester, 'Tandai Selesai');

        await restartApplication(tester);

        await openReadingPlan(tester);

        await openPeriod(tester, 0);

        final firstDay = dayTile(1);
        final secondDay = dayTile(2);

        await tester.ensureVisible(firstDay);
        await tester.pumpAndSettle();

        final firstTile = tester.widget<ListTile>(firstDay);

        expect((firstTile.leading as Icon).icon, Icons.check_circle);

        await tester.ensureVisible(secondDay);
        await tester.pumpAndSettle();

        final secondTile = tester.widget<ListTile>(secondDay);

        expect((secondTile.leading as Icon).icon, Icons.radio_button_unchecked);

        final viewModel = getPlanViewModel(tester);

        expect(viewModel.isDayCompleted(1), isTrue);
        expect(viewModel.isDayCompleted(2), isFalse);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'tombol Batalkan Selesai bertahan setelah aplikasi dibuat ulang',
      (tester) async {
        await openDay(tester);

        await toggleCompletion(tester, 'Tandai Selesai');

        await reopenDay(tester);

        final button = completionButton('Batalkan Selesai');

        expect(button, findsOneWidget);

        await tester.ensureVisible(button);

        await tester.pumpAndSettle();

        expect(button.hitTestable(), findsOneWidget);

        expect(completionButton('Tandai Selesai'), findsNothing);

        expect(getDailyViewModel(tester).isCompleted, isTrue);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('pembatalan bertahan setelah aplikasi dibuat ulang', (
      tester,
    ) async {
      await openDay(tester);

      await toggleCompletion(tester, 'Tandai Selesai');

      await reopenDay(tester);

      expect(getDailyViewModel(tester).isCompleted, isTrue);

      await toggleCompletion(tester, 'Batalkan Selesai');

      await reopenDay(tester);

      final viewModel = getDailyViewModel(tester);

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.completedAt, isNull);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(completionButton('Batalkan Selesai'), findsNothing);

      final completedDays = await tester.runAsync(
        progressService.getCompletedDays,
      );

      expect(completedDays, isEmpty);

      expect(tester.takeException(), isNull);
    });
  });
}
