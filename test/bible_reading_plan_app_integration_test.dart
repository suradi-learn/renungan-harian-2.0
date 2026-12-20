import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_plan_repository.dart';

import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';

import 'package:renungan_harian_flutter/services/bible_reading_plan_service.dart';

import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

// ============================================================
// TEST CONSTANTS
// ============================================================

const String readingPlanRoute = '/baca-alkitab-365-hari';

const String datasetPath = BibleReadingPlanService.assetPath;

const String expectedErrorMessage = 'Gagal memuat rencana bacaan Alkitab.';

// ============================================================
// ASSET LOADER TEST FIXTURE
// ============================================================

class CountingAssetLoader {
  final String validJson;

  int callCount = 0;

  final List<String> requestedPaths = [];

  Object? error;

  String? responseOverride;

  Completer<String>? completer;

  CountingAssetLoader(this.validJson);

  Future<String> load(String path) async {
    callCount++;

    requestedPaths.add(path);

    if (error != null) {
      throw error!;
    }

    if (completer != null) {
      return completer!.future;
    }

    return responseOverride ?? validJson;
  }
}

// ============================================================
// APPLICATION TEST HELPERS
// ============================================================

Future<void> openApplication(
  WidgetTester tester, {
  BibleReadingPlanService? service,
}) async {
  await tester.pumpWidget(
    AppRoot(
      bibleReadingProgressService: FakeBibleReadingProgressService(),
      bibleReadingPlanService: service,
    ),
  );

  await tester.pumpAndSettle();

  expect(find.byType(DashboardScreen), findsOneWidget);
}

BuildContext getDashboardContext(WidgetTester tester) {
  return tester.element(find.byType(DashboardScreen));
}

BuildContext getReadingPlanContext(WidgetTester tester) {
  return tester.element(find.byType(ReadingPlanScreen));
}

BibleReadingPlanViewModel getViewModel(WidgetTester tester) {
  return getReadingPlanContext(tester).read<BibleReadingPlanViewModel>();
}

// Membuka named route tanpa menunggu loading selesai.
Future<void> startReadingPlanRoute(WidgetTester tester) async {
  final context = getDashboardContext(tester);

  Navigator.of(context).pushNamed(readingPlanRoute);

  await tester.pump();

  await tester.pump(const Duration(milliseconds: 400));

  expect(find.byType(ReadingPlanScreen), findsOneWidget);
}

// Menunggu ViewModel mencapai terminal state.
Future<void> waitForReadingPlan(WidgetTester tester) async {
  for (int attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));

    final finder = find.byType(ReadingPlanScreen);

    if (finder.evaluate().isNotEmpty) {
      final viewModel = getViewModel(tester);

      if (viewModel.state != BibleReadingPlanState.initial &&
          !viewModel.isLoading) {
        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 10));
  }

  fail('Reading Plan tidak selesai dimuat.');
}

// Membuka route dan menunggu proses loading selesai.
Future<void> openReadingPlan(WidgetTester tester) async {
  await tester.runAsync(() async {
    await startReadingPlanRoute(tester);

    await waitForReadingPlan(tester);
  });

  await tester.pumpAndSettle();
}

// Menutup route melalui Navigator.
Future<void> closeReadingPlan(WidgetTester tester) async {
  Navigator.of(getReadingPlanContext(tester)).pop();

  await tester.pumpAndSettle();

  expect(find.byType(ReadingPlanScreen), findsNothing);

  expect(find.byType(DashboardScreen), findsOneWidget);
}

// Membuka periode melalui interaksi pengguna.
Future<void> openPeriod(WidgetTester tester, int periodIndex) async {
  final periodFinder = find.byKey(
    PageStorageKey<String>('period_$periodIndex'),
  );

  await tester.scrollUntilVisible(
    periodFinder,
    200,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.ensureVisible(periodFinder);

  await tester.tap(periodFinder);

  await tester.pumpAndSettle();
}

// Memeriksa kondisi sukses.
void expectSuccess(WidgetTester tester) {
  final viewModel = getViewModel(tester);

  expect(viewModel.state, BibleReadingPlanState.success);

  expect(viewModel.plans, hasLength(365));

  expect(viewModel.errorMessage, isNull);

  expect(find.text('Daftar Periode Bacaan'), findsOneWidget);

  expect(find.byType(CircularProgressIndicator), findsNothing);

  expect(tester.takeException(), isNull);
}

// Memeriksa kondisi error.
void expectError(WidgetTester tester) {
  final viewModel = getViewModel(tester);

  expect(viewModel.state, BibleReadingPlanState.error);

  expect(viewModel.plans, isEmpty);

  expect(viewModel.errorMessage, expectedErrorMessage);

  expect(find.text(expectedErrorMessage), findsOneWidget);

  expect(find.text('Coba Lagi'), findsOneWidget);

  expect(find.byType(CircularProgressIndicator), findsNothing);

  expect(tester.takeException(), isNull);
}

// ============================================================
// MAIN APP INTEGRATION TESTING
// ============================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validJson;

  late CountingAssetLoader loader;

  late BibleReadingPlanService service;

  // Membaca dataset aktual satu kali untuk test fixtures.
  setUpAll(() async {
    validJson = await File(datasetPath).readAsString();

    final decoded = jsonDecode(validJson);

    expect(decoded, isA<List<dynamic>>());

    expect(decoded as List<dynamic>, hasLength(365));
  });

  // Membuat dependency baru sebelum setiap test.
  setUp(() {
    loader = CountingAssetLoader(validJson);

    service = BibleReadingPlanService(assetLoader: loader.load);
  });

  // ==========================================================
  // GROUP 1: PRODUCTION CONFIGURATION
  // ==========================================================

  group('US-06 App Production Configuration', () {
    // TEST 01
    testWidgets('AppRoot menyediakan BibleReadingPlanService default', (
      tester,
    ) async {
      await openApplication(tester);

      final providedService = getDashboardContext(tester)
          .read<BibleReadingPlanService>();

      expect(providedService, isA<BibleReadingPlanService>());

      expect(providedService, isNot(same(service)));
    });

    // TEST 02
    testWidgets('AppRoot menyediakan BibleReadingPlanRepository', (
      tester,
    ) async {
      await openApplication(tester);

      final repository = getDashboardContext(tester)
          .read<BibleReadingPlanRepository>();

      expect(repository, isA<BibleReadingPlanRepository>());
    });

    // TEST 03
    testWidgets('AppRoot menerima injected BibleReadingPlanService', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      final appRoot = tester.widget<AppRoot>(find.byType(AppRoot));

      expect(appRoot.bibleReadingPlanService, same(service));

      expect(loader.callCount, 0);
    });

    // TEST 04
    testWidgets('Named route menyediakan BibleReadingPlanViewModel', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      final context = getReadingPlanContext(tester);

      expect(ModalRoute.of(context)?.settings.name, readingPlanRoute);

      expect(
        context.read<BibleReadingPlanViewModel>(),
        isA<BibleReadingPlanViewModel>(),
      );

      expectSuccess(tester);
    });
  });

  // ==========================================================
  // GROUP 2: END-TO-END DATA INTEGRATION
  // ==========================================================

  group('US-06 App End-to-End Data Integration', () {
    // TEST 05
    testWidgets('Dataset aktual berhasil dimuat melalui AppRoot default', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlan(tester);

      expectSuccess(tester);

      final viewModel = getViewModel(tester);

      expect(viewModel.plans.first.day, 1);

      expect(viewModel.plans.last.day, 365);

      final totalVerses = viewModel.plans.fold<int>(
        0,
        (total, plan) => total + plan.totalVerses,
      );

      expect(totalVerses, 31102);
    });

    // TEST 06
    testWidgets('ViewModel menerima tepat 365 sesi bacaan', (tester) async {
      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      expectSuccess(tester);

      final viewModel = getViewModel(tester);

      final days = viewModel.plans.map((plan) => plan.day).toList();

      expect(
        days,
        orderedEquals(List<int>.generate(365, (index) => index + 1)),
      );

      expect(days.toSet(), hasLength(365));

      expect(viewModel.totalPeriods, 12);
    });

    // TEST 07
    testWidgets('View menampilkan Hari ke-1 sesuai dataset aktual', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlan(tester);

      expectSuccess(tester);

      await openPeriod(tester, 0);

      final dayFinder = find.widgetWithText(ListTile, 'Hari ke-1');

      expect(dayFinder, findsOneWidget);

      expect(
        find.descendant(
          of: dayFinder,
          matching: find.text('3 pasal • 81 ayat'),
        ),
        findsOneWidget,
      );

      final plan = getViewModel(tester).plans.first;

      expect(plan.totalChapters, 3);

      expect(plan.totalVerses, 81);

      expect(plan.oldTestament, hasLength(2));

      expect(plan.newTestament, hasLength(1));

      expect(tester.takeException(), isNull);
    });

    // TEST 08
    testWidgets('View menampilkan Hari ke-365 sesuai dataset aktual', (
      tester,
    ) async {
      await openApplication(tester);

      await openReadingPlan(tester);

      expectSuccess(tester);

      await openPeriod(tester, 11);

      final dayFinder = find.widgetWithText(ListTile, 'Hari ke-365');

      await tester.scrollUntilVisible(
        dayFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.ensureVisible(dayFinder);

      await tester.pumpAndSettle();

      expect(dayFinder, findsOneWidget);

      expect(
        find.descendant(
          of: dayFinder,
          matching: find.text('4 pasal • 55 ayat'),
        ),
        findsOneWidget,
      );

      final plan = getViewModel(tester).plans.last;

      expect(plan.totalChapters, 4);

      expect(plan.totalVerses, 55);

      expect(plan.oldTestament, hasLength(4));

      expect(plan.newTestament, isEmpty);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 3: DEPENDENCY INJECTION
  // ==========================================================

  group('US-06 App Dependency Injection', () {
    // TEST 09
    testWidgets('Service menggunakan instance yang diinjeksi', (tester) async {
      await openApplication(tester, service: service);

      expect(
        getDashboardContext(tester).read<BibleReadingPlanService>(),
        same(service),
      );

      await openReadingPlan(tester);

      expect(
        getReadingPlanContext(tester).read<BibleReadingPlanService>(),
        same(service),
      );

      expect(loader.callCount, 1);

      expectSuccess(tester);
    });

    // TEST 10
    testWidgets('Repository menggunakan instance yang sama antar-route', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      final originalRepository = getDashboardContext(tester)
          .read<BibleReadingPlanRepository>();

      for (int index = 0; index < 2; index++) {
        await openReadingPlan(tester);

        expect(
          getReadingPlanContext(tester).read<BibleReadingPlanRepository>(),
          same(originalRepository),
        );

        await closeReadingPlan(tester);
      }
    });

    // TEST 11
    testWidgets('Service menggunakan instance yang sama antar-route', (
      tester,
    ) async {
      await openApplication(tester);

      final originalService = getDashboardContext(tester)
          .read<BibleReadingPlanService>();

      for (int index = 0; index < 2; index++) {
        await openReadingPlan(tester);

        expect(
          getReadingPlanContext(tester).read<BibleReadingPlanService>(),
          same(originalService),
        );

        await closeReadingPlan(tester);
      }
    });
  });

  // ==========================================================
  // GROUP 4: VIEWMODEL LIFECYCLE
  // ==========================================================

  group('US-06 App ViewModel Lifecycle', () {
    // TEST 12
    testWidgets('ViewModel dibuat ketika route dibuka', (tester) async {
      await openApplication(tester, service: service);

      expect(
        getDashboardContext(tester).read<BibleReadingPlanViewModel?>(),
        isNull,
      );

      expect(loader.callCount, 0);

      await openReadingPlan(tester);

      expect(getViewModel(tester), isA<BibleReadingPlanViewModel>());

      expect(loader.callCount, 1);

      expectSuccess(tester);
    });

    // TEST 13
    testWidgets('Membuka kembali route menghasilkan ViewModel baru', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      final firstViewModel = getViewModel(tester);

      await closeReadingPlan(tester);

      await openReadingPlan(tester);

      final secondViewModel = getViewModel(tester);

      expect(secondViewModel, isNot(same(firstViewModel)));

      expectSuccess(tester);
    });

    // TEST 14
    testWidgets('ViewModel lama di-dispose setelah route ditutup', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      final viewModel = getViewModel(tester);

      await closeReadingPlan(tester);

      expect(() => viewModel.addListener(() {}), throwsFlutterError);

      expect(tester.takeException(), isNull);
    });

    // TEST 15
    testWidgets('Menutup route ketika loading tidak menyebabkan exception', (
      tester,
    ) async {
      final pending = Completer<String>();

      loader.completer = pending;

      await openApplication(tester, service: service);

      await startReadingPlanRoute(tester);

      final viewModel = getViewModel(tester);

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await closeReadingPlan(tester);

      expect(() => viewModel.addListener(() {}), throwsFlutterError);

      // Data baru tersedia setelah ViewModel di-dispose.
      pending.complete(validJson);

      await tester.pump();

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 5: CACHE INTEGRATION
  // ==========================================================

  group('US-06 App Cache Integration', () {
    // TEST 16
    testWidgets('Pembukaan pertama membaca dataset satu kali', (tester) async {
      await openApplication(tester, service: service);

      expect(loader.callCount, 0);

      await openReadingPlan(tester);

      expect(loader.callCount, 1);

      expect(loader.requestedPaths, orderedEquals([datasetPath]));

      expectSuccess(tester);
    });

    // TEST 17
    testWidgets('Pembukaan kembali menggunakan cached dataset', (tester) async {
      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      final firstPlan = getViewModel(tester).plans.first;

      await closeReadingPlan(tester);

      await openReadingPlan(tester);

      final secondPlan = getViewModel(tester).plans.first;

      expect(loader.callCount, 1);

      expect(secondPlan, same(firstPlan));

      expectSuccess(tester);
    });

    // TEST 18
    testWidgets('Navigasi berulang tidak membaca dataset berulang', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      for (int index = 0; index < 5; index++) {
        await openReadingPlan(tester);

        expectSuccess(tester);

        expect(loader.callCount, 1);

        await closeReadingPlan(tester);
      }

      expect(loader.requestedPaths, hasLength(1));

      expect(tester.takeException(), isNull);
    });

    // TEST 19
    testWidgets('AppRoot baru dengan Service baru memuat ulang dataset', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      final firstRepository = getDashboardContext(tester)
          .read<BibleReadingPlanRepository>();

      await openReadingPlan(tester);

      final firstPlan = getViewModel(tester).plans.first;

      expect(loader.callCount, 1);

      // Melepaskan seluruh widget tree aplikasi pertama.
      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpAndSettle();

      final secondLoader = CountingAssetLoader(validJson);

      final secondService = BibleReadingPlanService(
        assetLoader: secondLoader.load,
      );

      await openApplication(tester, service: secondService);

      final secondRepository = getDashboardContext(tester)
          .read<BibleReadingPlanRepository>();

      expect(secondRepository, isNot(same(firstRepository)));

      expect(
        getDashboardContext(tester).read<BibleReadingPlanService>(),
        same(secondService),
      );

      await openReadingPlan(tester);

      expect(secondLoader.callCount, 1);

      expect(loader.callCount, 1);

      expect(getViewModel(tester).plans.first, isNot(same(firstPlan)));

      expectSuccess(tester);
    });
  });

  // ==========================================================
  // GROUP 6: ERROR HANDLING AND RECOVERY
  // ==========================================================

  group('US-06 App Error Handling and Recovery', () {
    // TEST 20
    testWidgets('Asset loader gagal dan View menampilkan error', (
      tester,
    ) async {
      loader.error = StateError('Simulated asset loading failure');

      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      expect(loader.callCount, 1);

      expectError(tester);
    });

    // TEST 21
    testWidgets('JSON tidak valid dan View menampilkan error', (tester) async {
      loader.responseOverride = '{invalid json';

      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      expect(loader.callCount, 1);

      expectError(tester);
    });

    // TEST 22
    testWidgets('Dataset tidak lengkap dan View menampilkan error', (
      tester,
    ) async {
      final incompleteDataset = jsonDecode(validJson) as List<dynamic>;

      incompleteDataset.removeLast();

      expect(incompleteDataset, hasLength(364));

      loader.responseOverride = jsonEncode(incompleteDataset);

      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      expect(loader.callCount, 1);

      expectError(tester);
    });

    // TEST 23
    testWidgets('Tombol Coba Lagi berhasil memulihkan aplikasi', (
      tester,
    ) async {
      loader.error = StateError('Simulated first loading failure');

      await openApplication(tester, service: service);

      await openReadingPlan(tester);

      expectError(tester);

      final originalViewModel = getViewModel(tester);

      expect(loader.callCount, 1);

      // Asset loader kembali berfungsi.
      loader.error = null;

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(loader.callCount, 2);

      expect(getViewModel(tester), same(originalViewModel));

      expectSuccess(tester);

      expect(find.text(expectedErrorMessage), findsNothing);

      expect(find.text('Coba Lagi'), findsNothing);

      // Data yang berhasil dimuat harus tersimpan di cache.
      await closeReadingPlan(tester);

      await openReadingPlan(tester);

      expect(loader.callCount, 2);

      expectSuccess(tester);
    });
  });

  // ==========================================================
  // GROUP 7: INTEGRATION SAFETY
  // ==========================================================

  group('US-06 App Integration Safety', () {
    // TEST 24
    testWidgets('Navigasi berulang tidak menyebabkan lifecycle exception', (
      tester,
    ) async {
      await openApplication(tester, service: service);

      final viewModels = <BibleReadingPlanViewModel>[];

      for (int index = 0; index < 5; index++) {
        await openReadingPlan(tester);

        final currentViewModel = getViewModel(tester);

        expect(
          viewModels.any((previous) => identical(previous, currentViewModel)),
          isFalse,
        );

        viewModels.add(currentViewModel);

        expectSuccess(tester);

        await closeReadingPlan(tester);

        expect(() => currentViewModel.addListener(() {}), throwsFlutterError);

        expect(tester.takeException(), isNull);
      }

      expect(viewModels, hasLength(5));

      expect(loader.callCount, 1);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.byType(ReadingPlanScreen), findsNothing);

      expect(Navigator.of(getDashboardContext(tester)).canPop(), isFalse);

      expect(tester.takeException(), isNull);
    });
  });
}
