import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/bible/bible_books_screen.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_list_screen.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';
import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';
import 'package:renungan_harian_flutter/services/journal_service.dart';
import 'package:renungan_harian_flutter/widgets/custom_bottom_nav.dart';

// ============================================================
// TEST CONSTANTS
// ============================================================

const readingPlanRoute = '/baca-alkitab-365-hari';

const readingPlanTitle = 'Baca Alkitab 365 Hari';

// ============================================================
// TEST ENVIRONMENT
// ============================================================

late String validJson;

late Directory temporaryDirectory;

late JournalService journalService;

late BibleReadingPlanService readingPlanService;

// ============================================================
// TEST HELPERS
// ============================================================

// Menampilkan AppRoot produksi dengan dependency pengujian.
Future<void> openApplication(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 900);

  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);

  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    AppRoot(
      bibleReadingProgressService: FakeBibleReadingProgressService(),
      journalService: journalService,
      bibleReadingPlanService: readingPlanService,
    ),
  );

  await tester.pumpAndSettle();

  expect(find.byType(DashboardScreen), findsOneWidget);
}

// Finder khusus kartu Reading Plan pada Dashboard.
Finder findReadingPlanCard() {
  return find.descendant(
    of: find.byType(DashboardScreen),
    matching: find.text(readingPlanTitle),
  );
}

// Finder khusus menu Bottom Navigation.
Finder findBottomNavigationMenu(String label) {
  return find.descendant(
    of: find.byType(CustomBottomNav),
    matching: find.text(label),
  );
}

// Mengakses Navigator dari DashboardScreen.
NavigatorState getDashboardNavigator(WidgetTester tester) {
  final context = tester.element(find.byType(DashboardScreen));

  return Navigator.of(context);
}

// Membuka ReadingPlanScreen melalui kartu Dashboard.
Future<void> openReadingPlanFromDashboard(WidgetTester tester) async {
  final cardFinder = findReadingPlanCard();

  expect(cardFinder, findsOneWidget);

  await tester.ensureVisible(cardFinder);

  await tester.pumpAndSettle();

  expect(cardFinder.hitTestable(), findsOneWidget);

  await tester.tap(cardFinder.hitTestable());

  await tester.pumpAndSettle();

  expect(find.byType(ReadingPlanScreen), findsOneWidget);

  expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
}

// Membuka ReadingPlanScreen melalui named route.
Future<void> openReadingPlanFromNamedRoute(WidgetTester tester) async {
  final navigator = getDashboardNavigator(tester);

  // Future navigasi tidak langsung di-await karena
  // baru selesai ketika halaman tersebut ditutup.
  navigator.pushNamed(readingPlanRoute);

  await tester.pumpAndSettle();

  expect(find.byType(ReadingPlanScreen), findsOneWidget);

  expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
}

// Menunggu operasi SQLite dengan batas waktu.
Future<void> waitForDatabaseLoading(WidgetTester tester) async {
  final stopwatch = Stopwatch()..start();

  const timeout = Duration(seconds: 10);

  await tester.pump();

  while (find.byType(CircularProgressIndicator).evaluate().isNotEmpty) {
    if (stopwatch.elapsed >= timeout) {
      fail(
        'Database loading tidak selesai dalam '
        '${timeout.inSeconds} detik.',
      );
    }

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });

    await tester.pump(const Duration(milliseconds: 50));
  }

  stopwatch.stop();

  await tester.pumpAndSettle();
}

// Membuka Bottom Navigation Alkitab.
Future<void> openBibleFromBottomNavigation(WidgetTester tester) async {
  final finder = findBottomNavigationMenu('Alkitab');

  expect(finder.hitTestable(), findsOneWidget);

  await tester.tap(finder.hitTestable());

  await tester.pump();

  await tester.pump(const Duration(milliseconds: 400));

  await waitForDatabaseLoading(tester);

  expect(find.byType(BibleBooksScreen), findsOneWidget);

  expect(find.text('Alkitab Digital AYT'), findsOneWidget);

  expect(find.text('PERJANJIAN LAMA (39 kitab)'), findsOneWidget);
}

// Membuka Bottom Navigation Jurnal.
Future<void> openJournalFromBottomNavigation(WidgetTester tester) async {
  final finder = findBottomNavigationMenu('Jurnal');

  expect(finder.hitTestable(), findsOneWidget);

  await tester.tap(finder.hitTestable());

  await tester.pump();

  await tester.pump(const Duration(milliseconds: 400));

  await waitForDatabaseLoading(tester);

  expect(find.byType(JournalListScreen), findsOneWidget);

  expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);
}

// Kembali dari halaman aktif ke Dashboard.
Future<void> returnToDashboard(WidgetTester tester) async {
  expect(find.byType(BackButton), findsOneWidget);

  await tester.tap(find.byType(BackButton));

  await tester.pumpAndSettle();

  expect(find.byType(DashboardScreen), findsOneWidget);

  expect(find.byType(ReadingPlanScreen), findsNothing);
}

// ============================================================
// NAVIGATION TESTING
// ============================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ----------------------------------------------------------
  // GLOBAL SETUP
  // ----------------------------------------------------------

  setUpAll(() async {
    sqfliteFfiInit();

    databaseFactory = databaseFactoryFfi;

    validJson = await File(BibleReadingPlanService.assetPath).readAsString();
  });

  // ----------------------------------------------------------
  // SETUP SETIAP TEST
  // ----------------------------------------------------------

  setUp(() async {
    await BibleDatabaseService.closeDatabase();

    temporaryDirectory = await Directory.systemTemp.createTemp(
      'renungan_us06_navigation_',
    );

    await databaseFactoryFfi.setDatabasesPath(temporaryDirectory.path);

    // Menyalin database Alkitab ke lokasi sementara.
    await File('assets/database/alkitab_ayt.db')
        .copy(path.join(temporaryDirectory.path, 'alkitab_ayt.db'));

    journalService = JournalService(
      databasePath: path.join(temporaryDirectory.path, 'renungan_jurnal.db'),
    );

    readingPlanService = BibleReadingPlanService(
      assetLoader: (_) async => validJson,
    );
  });

  // ----------------------------------------------------------
  // CLEANUP SETIAP TEST
  // ----------------------------------------------------------

  tearDown(() async {
    await BibleDatabaseService.closeDatabase();

    await journalService.closeDatabase();

    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  // ==========================================================
  // GROUP 1: DASHBOARD NAVIGATION ENTRY
  // ==========================================================

  group('US-06 Dashboard Navigation Entry', () {
    // TEST 01
    testWidgets('AppRoot menampilkan DashboardScreen', (tester) async {
      await openApplication(tester);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });

    // TEST 02
    testWidgets('Kartu Baca Alkitab 365 Hari dapat menerima interaksi', (
      tester,
    ) async {
      await openApplication(tester);

      final finder = findReadingPlanCard();

      expect(finder, findsOneWidget);

      await tester.ensureVisible(finder);

      await tester.pumpAndSettle();

      expect(finder.hitTestable(), findsOneWidget);
    });

    // TEST 03
    testWidgets('Kartu Dashboard membuka ReadingPlanScreen', (tester) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.byType(BibleBooksScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 2: NAMED ROUTE NAVIGATION
  // ==========================================================

  group('US-06 Named Route Navigation', () {
    // TEST 04
    testWidgets('Named route Reading Plan terdaftar', (tester) async {
      await openApplication(tester);

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));

      final routes = materialApp.routes;

      expect(routes, isNotNull);

      expect(routes?.containsKey(readingPlanRoute), isTrue);
    });

    // TEST 05
    testWidgets('Named route membuka ReadingPlanScreen', (tester) async {
      await openApplication(tester);

      await openReadingPlanFromNamedRoute(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    // TEST 06
    testWidgets('Kartu Dashboard menggunakan nama route yang benar', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      final context = tester.element(find.byType(ReadingPlanScreen));

      final route = ModalRoute.of(context);

      expect(route, isNotNull);

      expect(route!.settings.name, readingPlanRoute);
    });
  });

  // ==========================================================
  // GROUP 3: BACK NAVIGATION
  // ==========================================================

  group('US-06 Back Navigation', () {
    // TEST 07
    testWidgets('ReadingPlanScreen menyediakan BackButton', (tester) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      expect(find.byType(BackButton), findsOneWidget);

      final context = tester.element(find.byType(ReadingPlanScreen));

      expect(Navigator.of(context).canPop(), isTrue);
    });

    // TEST 08
    testWidgets('BackButton mengembalikan pengguna ke Dashboard', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      await returnToDashboard(tester);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);
    });

    // TEST 09
    testWidgets('Navigator pop mengembalikan pengguna ke Dashboard', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlanFromNamedRoute(tester);

      final context = tester.element(find.byType(ReadingPlanScreen));

      Navigator.of(context).pop();

      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 4: NAVIGATION INDEPENDENCE
  // ==========================================================

  group('US-06 Navigation Independence', () {
    // TEST 10
    testWidgets('Bottom Navigation Alkitab membuka BibleBooksScreen', (
      tester,
    ) async {
      await openApplication(tester);

      await openBibleFromBottomNavigation(tester);

      expect(find.byType(BibleBooksScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });

    // TEST 11
    testWidgets('Bottom Navigation Jurnal membuka JournalListScreen', (
      tester,
    ) async {
      await openApplication(tester);

      await openJournalFromBottomNavigation(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });

    // TEST 12
    testWidgets('Reading Plan dan Alkitab memiliki navigasi independen', (
      tester,
    ) async {
      await openApplication(tester);

      // Membuka Reading Plan.
      await openReadingPlanFromDashboard(tester);

      expect(find.byType(BibleBooksScreen), findsNothing);

      await returnToDashboard(tester);

      // Membuka Alkitab Digital.
      await openBibleFromBottomNavigation(tester);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      await returnToDashboard(tester);

      // Membuka kembali Reading Plan.
      await openReadingPlanFromDashboard(tester);

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.byType(BibleBooksScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 5: REPEATED NAVIGATION SAFETY
  // ==========================================================

  group('US-06 Repeated Navigation Safety', () {
    // TEST 13
    testWidgets('ReadingPlanScreen dapat dibuka kembali', (tester) async {
      await openApplication(tester);

      await openReadingPlanFromDashboard(tester);

      await returnToDashboard(tester);

      await openReadingPlanFromDashboard(tester);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);

      expect(find.text('Periode 1'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 14
    testWidgets('Navigasi berulang tidak menyebabkan exception', (
      tester,
    ) async {
      await openApplication(tester);

      for (var index = 0; index < 3; index++) {
        await openReadingPlanFromDashboard(tester);

        expect(find.byType(ReadingPlanScreen), findsOneWidget);

        await returnToDashboard(tester);

        expect(find.byType(DashboardScreen), findsOneWidget);

        expect(tester.takeException(), isNull);
      }

      final navigator = getDashboardNavigator(tester);

      expect(navigator.canPop(), isFalse);
    });
  });
}
