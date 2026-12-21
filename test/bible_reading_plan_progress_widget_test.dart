import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

import 'bible_reading_plan_viewmodel_test.dart'
    show FakeBibleReadingPlanRepository, createSamplePlans;

import 'helpers/fake_bible_reading_progress_service.dart';

class ControlledPlanWidgetProgressService
    extends FakeBibleReadingProgressService {
  Completer<void>? loadingGate;

  bool failLoading = false;

  @override
  Future<Set<int>> getCompletedDays() async {
    final gate = loadingGate;

    if (gate != null) {
      await gate.future;
    }

    if (failLoading) {
      throw StateError('Simulated progress loading failure');
    }

    return super.getCompletedDays();
  }
}

void main() {
  const darkGreen = Color(0xFF00513C);

  late ControlledPlanWidgetProgressService service;

  setUp(() {
    service = ControlledPlanWidgetProgressService();
  });

  BibleReadingPlanViewModel createViewModel() {
    final planRepository = FakeBibleReadingPlanRepository()
      ..result = createSamplePlans();

    final progressRepository = BibleReadingProgressRepository(service);

    final viewModel = BibleReadingPlanViewModel(
      planRepository,
      progressRepository: progressRepository,
    );

    addTearDown(viewModel.dispose);

    return viewModel;
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    BibleReadingPlanViewModel viewModel,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BibleReadingPlanViewModel>.value(
          value: viewModel,
          child: const ReadingPlanScreen(),
        ),
      ),
    );
  }

  Future<void> expandFirstPeriod(
    WidgetTester tester, {
    bool settle = true,
  }) async {
    final period = find.text('Periode 1');

    await tester.ensureVisible(period);

    await tester.tap(period);

    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<BibleReadingPlanViewModel> showScreen(
    WidgetTester tester, {
    Set<int> completedDays = const {},
  }) async {
    for (final day in completedDays) {
      await service.markCompleted(day);
    }

    final viewModel = createViewModel();

    await viewModel.loadPlans();
    await viewModel.loadProgress();

    await pumpScreen(tester, viewModel);

    await tester.pumpAndSettle();

    await expandFirstPeriod(tester);

    return viewModel;
  }

  Finder dayTile(int day) {
    return find.widgetWithText(ListTile, 'Hari ke-$day');
  }

  Icon dayIndicator(WidgetTester tester, int day) {
    final tile = tester.widget<ListTile>(dayTile(day));

    return tile.leading as Icon;
  }

  // ==========================================================
  // GROUP 1: COMPLETION INDICATOR DESIGN
  // ==========================================================

  group('Reading Plan Progress Indicator Design', () {
    testWidgets('menampilkan indikator bacaan belum selesai', (tester) async {
      await showScreen(tester);

      final indicator = dayIndicator(tester, 1);

      expect(indicator.icon, Icons.radio_button_unchecked);

      expect(indicator.semanticLabel, 'Bacaan belum selesai');
    });

    testWidgets('menampilkan indikator bacaan selesai', (tester) async {
      await showScreen(tester, completedDays: {1});

      final indicator = dayIndicator(tester, 1);

      expect(indicator.icon, Icons.check_circle);

      expect(indicator.semanticLabel, 'Bacaan selesai');
    });

    testWidgets('warna indikator selesai menggunakan darkGreen', (
      tester,
    ) async {
      await showScreen(tester, completedDays: {1});

      expect(dayIndicator(tester, 1).color, darkGreen);
    });

    testWidgets('warna indikator belum selesai menggunakan grey', (
      tester,
    ) async {
      await showScreen(tester);

      expect(dayIndicator(tester, 1).color, Colors.grey);
    });
  });

  // ==========================================================
  // GROUP 2: PROGRESS SYNCHRONIZATION
  // ==========================================================

  group('Reading Plan Progress Synchronization', () {
    testWidgets('status penyelesaian antarhari independen', (tester) async {
      await showScreen(tester, completedDays: {1, 3});

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(dayIndicator(tester, 2).icon, Icons.radio_button_unchecked);

      expect(dayIndicator(tester, 3).icon, Icons.check_circle);
    });

    testWidgets('memperbarui indikator setelah penyelesaian', (tester) async {
      final viewModel = await showScreen(tester);

      expect(dayIndicator(tester, 1).icon, Icons.radio_button_unchecked);

      await service.markCompleted(1);

      await viewModel.loadProgress();

      await tester.pumpAndSettle();

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(dayIndicator(tester, 1).color, darkGreen);

      expect(viewModel.isDayCompleted(1), isTrue);
    });

    testWidgets('memperbarui indikator setelah pembatalan', (tester) async {
      final viewModel = await showScreen(tester, completedDays: {1});

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      await service.markIncomplete(1);

      await viewModel.loadProgress();

      await tester.pumpAndSettle();

      expect(dayIndicator(tester, 1).icon, Icons.radio_button_unchecked);

      expect(dayIndicator(tester, 1).color, Colors.grey);

      expect(viewModel.isDayCompleted(1), isFalse);
    });
  });

  // ==========================================================
  // GROUP 3: LOADING STATE
  // ==========================================================

  group('Reading Plan Progress Loading State', () {
    testWidgets('menampilkan loading dan status belum tersedia', (
      tester,
    ) async {
      final viewModel = createViewModel();

      await viewModel.loadPlans();

      await service.markCompleted(1);

      service.loadingGate = Completer<void>();

      final operation = viewModel.loadProgress();

      await pumpScreen(tester, viewModel);

      await tester.pump();

      expect(viewModel.isProgressLoading, isTrue);

      expect(
        find.byKey(const ValueKey('reading_progress_loading')),
        findsOneWidget,
      );

      expect(find.byKey(const ValueKey('reading_progress_bar')), findsNothing);

      await expandFirstPeriod(tester, settle: false);

      final indicator = dayIndicator(tester, 1);

      expect(indicator.icon, Icons.help_outline);

      expect(indicator.semanticLabel, 'Status bacaan belum tersedia');

      service.loadingGate!.complete();

      await operation;

      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('reading_progress_loading')),
        findsNothing,
      );

      expect(
        find.byKey(const ValueKey('reading_progress_bar')),
        findsOneWidget,
      );

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(viewModel.isProgressLoaded, isTrue);
    });
  });

  // ==========================================================
  // GROUP 4: ERROR HANDLING
  // ==========================================================

  group('Reading Plan Progress Error Handling', () {
    testWidgets('menampilkan error dan menjalankan Coba Lagi', (tester) async {
      service.failLoading = true;

      final viewModel = createViewModel();

      await viewModel.loadPlans();
      await viewModel.loadProgress();

      await pumpScreen(tester, viewModel);
      await tester.pumpAndSettle();

      expect(viewModel.isProgressLoaded, isFalse);

      expect(
        viewModel.progressErrorMessage,
        'Gagal memuat status penyelesaian bacaan.',
      );

      expect(
        find.text('Gagal memuat status penyelesaian bacaan.'),
        findsOneWidget,
      );

      final retryButton = find.widgetWithText(TextButton, 'Coba Lagi');

      expect(retryButton, findsOneWidget);

      service.failLoading = false;

      await service.markCompleted(1);

      await tester.ensureVisible(retryButton);
      await tester.pumpAndSettle();

      expect(retryButton.hitTestable(), findsOneWidget);

      await tester.tap(retryButton);
      await tester.pumpAndSettle();

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.progressErrorMessage, isNull);

      expect(
        find.text('Gagal memuat status penyelesaian bacaan.'),
        findsNothing,
      );

      expect(retryButton, findsNothing);

      await expandFirstPeriod(tester);

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(viewModel.isDayCompleted(1), isTrue);
    });
  });

  // ==========================================================
  // GROUP 5: RESPONSIVE DESIGN
  // ==========================================================

  group('Reading Plan Progress Responsive Design', () {
    testWidgets('responsif pada layar 360 x 800', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await showScreen(tester, completedDays: {1});

      final firstDay = dayTile(1);

      await tester.ensureVisible(firstDay);

      await tester.pumpAndSettle();

      expect(firstDay.hitTestable(), findsOneWidget);

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(dayIndicator(tester, 2).icon, Icons.radio_button_unchecked);

      final tileSize = tester.getSize(firstDay);

      expect(tileSize.width, lessThanOrEqualTo(360));

      expect(tileSize.width, greaterThan(0));

      expect(tester.takeException(), isNull);
    });
  });
}
