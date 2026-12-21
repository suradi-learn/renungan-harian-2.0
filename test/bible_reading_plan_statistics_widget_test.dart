import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

import 'bible_reading_plan_viewmodel_test.dart'
    show FakeBibleReadingPlanRepository, createSamplePlans;

import 'bible_reading_plan_statistics_viewmodel_test.dart'
    show ControlledStatisticsProgressService;

void main() {
  const darkGreen = Color(0xFF00513C);
  const gold = Color(0xFFE9C46A);

  const progressCardKey = ValueKey('reading_progress_card');
  const progressBarKey = ValueKey('reading_progress_bar');
  const recommendationCardKey = ValueKey('reading_recommendation_card');
  const startReadingKey = ValueKey('start_reading_button');
  const achievementCardKey = ValueKey('reading_achievement_card');
  const progressMenuKey = ValueKey('reading_progress_menu');
  const resetDialogKey = ValueKey('reading_progress_reset_dialog');
  const cancelResetKey = ValueKey('cancel_reset_progress_button');
  const confirmResetKey = ValueKey('confirm_reset_progress_button');
  const resetLoadingKey = ValueKey('reading_progress_reset_loading');

  late ControlledStatisticsProgressService service;

  setUp(() {
    service = ControlledStatisticsProgressService();
  });

  Set<int> firstDays(int count) {
    return Set<int>.from(List<int>.generate(count, (index) => index + 1));
  }

  Future<BibleReadingPlanViewModel> showScreen(
    WidgetTester tester, {
    Set<int> completedDays = const {},
  }) async {
    for (final day in completedDays) {
      await service.markCompleted(day);
    }

    final planRepository = FakeBibleReadingPlanRepository()
      ..result = createSamplePlans();

    final viewModel = BibleReadingPlanViewModel(
      planRepository,
      progressRepository: BibleReadingProgressRepository(service),
    );

    addTearDown(viewModel.dispose);

    await viewModel.loadPlans();
    await viewModel.loadProgress();

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BibleReadingPlanViewModel>.value(
          value: viewModel,
          child: const ReadingPlanScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    return viewModel;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    expect(finder.hitTestable(), findsOneWidget);

    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openResetMenu(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(progressMenuKey));
  }

  Future<void> openResetDialog(WidgetTester tester) async {
    await openResetMenu(tester);

    await tapVisible(tester, find.text('Reset Progres'));

    expect(find.byKey(resetDialogKey), findsOneWidget);
  }

  Future<void> confirmReset(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(confirmResetKey));
  }

  Finder periodFinder(int index) {
    return find.byKey(PageStorageKey('period_$index'));
  }

  Future<void> showPeriod(WidgetTester tester, int index) async {
    final finder = periodFinder(index);

    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
    }

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  String periodSubtitle(WidgetTester tester, int index) {
    final tile = tester.widget<ExpansionTile>(periodFinder(index));

    return (tile.subtitle as Text).data!;
  }

  LinearProgressIndicator progressBar(WidgetTester tester) {
    return tester.widget<LinearProgressIndicator>(find.byKey(progressBarKey));
  }

  Icon dayIndicator(WidgetTester tester, int day) {
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Hari ke-$day'),
    );

    return tile.leading as Icon;
  }

  // ==========================================================
  // GROUP 1: READING PROGRESS CARD
  // ==========================================================

  group('US-09 Reading Progress Card', () {
    testWidgets('UI-01 kartu progres tersedia', (tester) async {
      await showScreen(tester);

      final finder = find.byKey(progressCardKey);

      expect(finder, findsOneWidget);

      final card = tester.widget<Card>(finder);

      expect(card.color, darkGreen);
    });

    testWidgets('UI-02 judul kartu progres sesuai', (tester) async {
      await showScreen(tester);

      final finder = find.text('Progres Membaca Alkitab');

      expect(finder, findsOneWidget);

      final title = tester.widget<Text>(finder);

      expect(title.style?.fontSize, 19);
      expect(title.style?.fontWeight, FontWeight.bold);
      expect(title.style?.color, gold);
      expect(title.textAlign, TextAlign.center);
    });

    testWidgets('UI-03 menampilkan progres awal 0/365', (tester) async {
      await showScreen(tester);

      expect(find.text('0 / 365 Hari'), findsOneWidget);
      expect(find.text('0.00% selesai'), findsOneWidget);
      expect(progressBar(tester).value, 0.0);
    });

    testWidgets('UI-04 menampilkan progres sebagian', (tester) async {
      await showScreen(tester, completedDays: firstDays(31));

      expect(find.text('31 / 365 Hari'), findsOneWidget);
      expect(find.text('8.49% selesai'), findsOneWidget);
    });

    testWidgets('UI-05 persentase memiliki dua desimal', (tester) async {
      await showScreen(tester, completedDays: firstDays(182));

      expect(find.text('49.86% selesai'), findsOneWidget);
      expect(find.text('49.9% selesai'), findsNothing);
    });

    testWidgets('UI-06 nilai dan desain progress bar sesuai', (tester) async {
      await showScreen(tester, completedDays: firstDays(100));

      final bar = progressBar(tester);

      expect(bar.value, closeTo(100 / 365, 0.000001));
      expect(bar.minHeight, 10);
      expect(bar.backgroundColor, Colors.white24);
      expect(bar.valueColor?.value, gold);
    });

    testWidgets('UI-07 menampilkan progres 100 persen', (tester) async {
      await showScreen(tester, completedDays: firstDays(365));

      expect(find.text('365 / 365 Hari'), findsOneWidget);
      expect(find.text('100.00% selesai'), findsOneWidget);
      expect(progressBar(tester).value, 1.0);
    });
  });

  // ==========================================================
  // GROUP 2: READING RECOMMENDATION CARD
  // ==========================================================

  group('US-09 Reading Recommendation Card', () {
    testWidgets('UI-08 kartu rekomendasi tersedia', (tester) async {
      await showScreen(tester);

      final finder = find.byKey(recommendationCardKey);

      expect(finder, findsOneWidget);
      expect(find.text('Lanjutkan Bacaan'), findsOneWidget);

      final card = tester.widget<Card>(finder);

      expect(card.color, gold);
      expect(card.elevation, 2);
    });

    testWidgets('UI-09 rekomendasi awal adalah hari pertama', (tester) async {
      await showScreen(tester);

      expect(find.text('Rekomendasi: Hari ke-1'), findsOneWidget);
    });

    testWidgets('UI-10 rekomendasi hari berikutnya', (tester) async {
      await showScreen(tester, completedDays: firstDays(31));

      expect(find.text('Rekomendasi: Hari ke-32'), findsOneWidget);
    });

    testWidgets('UI-11 rekomendasi hari pertama yang terlewat', (tester) async {
      await showScreen(tester, completedDays: {1, 2, 4, 5, 6});

      expect(find.text('Rekomendasi: Hari ke-3'), findsOneWidget);
    });

    testWidgets('UI-12 rekomendasi hari terakhir', (tester) async {
      await showScreen(tester, completedDays: firstDays(364));

      expect(find.text('Rekomendasi: Hari ke-365'), findsOneWidget);

      expect(find.text('99.73% selesai'), findsOneWidget);
    });

    testWidgets('UI-13 tombol Mulai Membaca tersedia', (tester) async {
      await showScreen(tester);

      final finder = find.byKey(startReadingKey);

      expect(finder, findsOneWidget);
      expect(find.text('Mulai Membaca'), findsOneWidget);

      final button = tester.widget<ElevatedButton>(finder);

      expect(button.onPressed, isNotNull);

      expect(button.style?.backgroundColor?.resolve({}), darkGreen);

      expect(button.style?.foregroundColor?.resolve({}), gold);

      expect(
        find.descendant(of: finder, matching: find.byIcon(Icons.menu_book)),
        findsOneWidget,
      );
    });
  });

  // ==========================================================
  // GROUP 3: PERIOD PROGRESS
  // ==========================================================

  group('US-09 Period Progress', () {
    testWidgets('UI-14 seluruh 12 periode tersedia', (tester) async {
      await showScreen(tester);

      for (var index = 0; index < 12; index++) {
        await showPeriod(tester, index);

        final tile = tester.widget<ExpansionTile>(periodFinder(index));

        expect((tile.title as Text).data, 'Periode ${index + 1}');
      }
    });

    testWidgets('UI-15 progres periode kosong', (tester) async {
      await showScreen(tester);

      await showPeriod(tester, 0);

      expect(periodSubtitle(tester, 0), 'Hari 1–31 • 0/31 selesai');
    });

    testWidgets('UI-16 progres periode sebagian', (tester) async {
      await showScreen(tester, completedDays: {1, 5, 10, 31, 32});

      await showPeriod(tester, 0);

      expect(periodSubtitle(tester, 0), 'Hari 1–31 • 4/31 selesai');

      await showPeriod(tester, 1);

      expect(periodSubtitle(tester, 1), 'Hari 32–59 • 1/28 selesai');
    });

    testWidgets('UI-17 progres periode selesai', (tester) async {
      await showScreen(tester, completedDays: firstDays(31));

      await showPeriod(tester, 0);

      expect(periodSubtitle(tester, 0), 'Hari 1–31 • 31/31 selesai');
    });

    testWidgets('UI-18 indikator status setiap hari sesuai', (tester) async {
      await showScreen(tester, completedDays: {1, 3});

      await showPeriod(tester, 0);

      await tapVisible(tester, find.text('Periode 1'));

      expect(dayIndicator(tester, 1).icon, Icons.check_circle);

      expect(dayIndicator(tester, 2).icon, Icons.radio_button_unchecked);

      expect(dayIndicator(tester, 3).icon, Icons.check_circle);
    });

    testWidgets('UI-19 progres periode terakhir sesuai', (tester) async {
      await showScreen(tester, completedDays: {335, 350, 365});

      await showPeriod(tester, 11);

      expect(periodSubtitle(tester, 11), 'Hari 335–365 • 3/31 selesai');
    });
  });

  // ==========================================================
  // GROUP 4: READING ACHIEVEMENT
  // ==========================================================

  group('US-09 Reading Achievement', () {
    testWidgets('UI-20 pencapaian belum tampil pada 364 hari', (tester) async {
      await showScreen(tester, completedDays: firstDays(364));

      expect(find.byKey(achievementCardKey), findsNothing);

      expect(find.byKey(recommendationCardKey), findsOneWidget);
    });

    testWidgets('UI-21 pencapaian tampil setelah 365 hari', (tester) async {
      await showScreen(tester, completedDays: firstDays(365));

      final finder = find.byKey(achievementCardKey);

      expect(finder, findsOneWidget);

      final card = tester.widget<Card>(finder);

      expect(card.color, gold);
    });

    testWidgets('UI-22 ikon penghargaan sesuai', (tester) async {
      await showScreen(tester, completedDays: firstDays(365));

      final finder = find.descendant(
        of: find.byKey(achievementCardKey),
        matching: find.byIcon(Icons.emoji_events),
      );

      expect(finder, findsOneWidget);

      final icon = tester.widget<Icon>(finder);

      expect(icon.size, 40);
      expect(icon.color, darkGreen);
    });

    testWidgets('UI-23 pesan pencapaian sesuai', (tester) async {
      await showScreen(tester, completedDays: firstDays(365));

      expect(find.text('Selamat!'), findsOneWidget);

      expect(find.text('Seluruh 365 hari telah diselesaikan.'), findsOneWidget);
    });

    testWidgets('UI-24 rekomendasi hilang setelah seluruh hari selesai', (
      tester,
    ) async {
      await showScreen(tester, completedDays: firstDays(365));

      expect(find.byKey(recommendationCardKey), findsNothing);
      expect(find.byKey(startReadingKey), findsNothing);
      expect(find.byKey(achievementCardKey), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 5: RESET PROGRESS INTERACTION
  // ==========================================================

  group('US-09 Reset Progress Interaction', () {
    testWidgets('UI-25 menu pengaturan progres tersedia', (tester) async {
      await showScreen(tester);

      final finder = find.byKey(progressMenuKey);

      expect(finder, findsOneWidget);

      final menu = tester.widget<PopupMenuButton<String>>(finder);

      expect(menu.tooltip, 'Pengaturan progres');
      expect(menu.enabled, isTrue);
    });

    testWidgets('UI-26 pilihan Reset Progres tersedia', (tester) async {
      await showScreen(tester);

      await openResetMenu(tester);

      expect(find.text('Reset Progres'), findsOneWidget);

      final finder = find.byIcon(Icons.restart_alt);

      expect(finder, findsOneWidget);
      expect(tester.widget<Icon>(finder).color, Colors.red);
    });

    testWidgets('UI-27 dialog konfirmasi reset tampil', (tester) async {
      await showScreen(tester);

      await openResetDialog(tester);

      expect(find.text('Reset Progres Bacaan?'), findsOneWidget);

      expect(find.byKey(cancelResetKey), findsOneWidget);
      expect(find.byKey(confirmResetKey), findsOneWidget);
    });

    testWidgets('UI-28 pesan peringatan reset sesuai', (tester) async {
      await showScreen(tester);

      await openResetDialog(tester);

      expect(
        find.text(
          'Seluruh riwayat penyelesaian bacaan 365 hari '
          'akan dikembalikan menjadi nol.\n\n'
          'Jadwal bacaan dan teks Alkitab tidak akan dihapus.\n\n'
          'Tindakan ini tidak dapat dibatalkan.',
        ),
        findsOneWidget,
      );

      final button = tester.widget<TextButton>(find.byKey(confirmResetKey));

      expect(button.style?.foregroundColor?.resolve({}), Colors.red);
    });

    testWidgets('UI-29 membatalkan reset tidak mengubah progres', (
      tester,
    ) async {
      final viewModel = await showScreen(tester, completedDays: firstDays(10));

      await openResetDialog(tester);

      await tapVisible(tester, find.byKey(cancelResetKey));

      expect(find.byKey(resetDialogKey), findsNothing);
      expect(service.resetCalls, 0);
      expect(viewModel.completedCount, 10);
      expect(await service.getCompletedDays(), firstDays(10));
      expect(find.text('10 / 365 Hari'), findsOneWidget);
    });

    testWidgets('UI-30 konfirmasi reset mengembalikan progres nol', (
      tester,
    ) async {
      final viewModel = await showScreen(tester, completedDays: firstDays(365));

      await openResetDialog(tester);
      await confirmReset(tester);

      expect(service.resetCalls, 1);
      expect(await service.getCompletedDays(), isEmpty);
      expect(viewModel.completedCount, 0);

      expect(find.text('0 / 365 Hari'), findsOneWidget);
      expect(find.text('0.00% selesai'), findsOneWidget);
      expect(progressBar(tester).value, 0.0);

      expect(find.byKey(achievementCardKey), findsNothing);
      expect(find.byKey(recommendationCardKey), findsOneWidget);

      expect(find.text('Rekomendasi: Hari ke-1'), findsOneWidget);
    });

    testWidgets('UI-31 snackbar keberhasilan reset tampil', (tester) async {
      await showScreen(tester, completedDays: {1, 2, 3});

      await openResetDialog(tester);
      await confirmReset(tester);

      expect(find.byType(SnackBar), findsOneWidget);

      expect(
        find.text('Progres berhasil dikembalikan menjadi nol.'),
        findsOneWidget,
      );
    });

    testWidgets('UI-32 loading indicator tampil selama reset', (tester) async {
      final viewModel = await showScreen(tester, completedDays: {1, 2, 3});

      final gate = Completer<void>();

      service.resetGate = gate;

      addTearDown(() {
        if (!gate.isCompleted) {
          gate.complete();
        }
      });

      await openResetDialog(tester);

      await tester.tap(find.byKey(confirmResetKey));

      // Tidak menggunakan pumpAndSettle selama spinner aktif.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(viewModel.isResettingProgress, isTrue);
      expect(service.resetCalls, 1);

      expect(find.byKey(resetLoadingKey), findsOneWidget);
      expect(find.byKey(progressMenuKey), findsNothing);
      expect(find.byKey(progressCardKey), findsNothing);

      expect(find.text('Sedang mereset progres bacaan...'), findsOneWidget);

      gate.complete();

      await tester.pumpAndSettle();

      expect(viewModel.isResettingProgress, isFalse);
      expect(find.byKey(resetLoadingKey), findsNothing);
      expect(find.byKey(progressMenuKey), findsOneWidget);
      expect(find.text('0 / 365 Hari'), findsOneWidget);
    });

    testWidgets('UI-33 snackbar kegagalan reset tampil', (tester) async {
      final viewModel = await showScreen(tester, completedDays: {1, 2, 3});

      service.failReset = true;

      await openResetDialog(tester);
      await confirmReset(tester);

      expect(service.resetCalls, 1);
      expect(viewModel.isResettingProgress, isFalse);
      expect(viewModel.isProgressLoaded, isFalse);

      expect(await service.getCompletedDays(), {1, 2, 3});

      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Gagal mereset progres bacaan.'),
        ),
        findsOneWidget,
      );

      expect(find.byKey(progressCardKey), findsNothing);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('UI-34 tampilan pulih setelah kegagalan reset', (tester) async {
      final viewModel = await showScreen(tester, completedDays: {1, 2, 3});

      service.failReset = true;

      await openResetDialog(tester);
      await confirmReset(tester);

      expect(viewModel.isProgressLoaded, isFalse);

      service.failReset = false;

      await tapVisible(tester, find.text('Coba Lagi'));

      expect(viewModel.isProgressLoaded, isTrue);
      expect(viewModel.completedCount, 3);
      expect(find.text('3 / 365 Hari'), findsOneWidget);

      expect(find.text('Rekomendasi: Hari ke-4'), findsOneWidget);

      await openResetDialog(tester);
      await confirmReset(tester);

      expect(service.resetCalls, 2);
      expect(await service.getCompletedDays(), isEmpty);
      expect(find.text('0 / 365 Hari'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 6: RESPONSIVE LAYOUT
  // ==========================================================

  group('US-09 Responsive Layout', () {
    testWidgets('UI-35 tampilan 360x800 tanpa overflow', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final viewModel = await showScreen(tester, completedDays: firstDays(31));

      expect(find.byKey(progressCardKey), findsOneWidget);

      expect(find.byKey(recommendationCardKey), findsOneWidget);

      expect(tester.takeException(), isNull);

      await openResetDialog(tester);

      expect(find.byKey(resetDialogKey), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapVisible(tester, find.byKey(cancelResetKey));

      for (var day = 32; day <= 365; day++) {
        await service.markCompleted(day);
      }

      await viewModel.loadProgress();
      await tester.pumpAndSettle();

      expect(find.byKey(achievementCardKey), findsOneWidget);
      expect(find.text('100.00% selesai'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
