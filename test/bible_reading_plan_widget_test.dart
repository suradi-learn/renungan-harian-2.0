import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/reading_plan_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/bible_reading_plan_viewmodel.dart';

import 'bible_reading_plan_viewmodel_test.dart'
    show FakeBibleReadingPlanRepository, createSamplePlans;

// ============================================================
// TEST CONSTANTS
// ============================================================

const expectedPeriodStarts = [
  1,
  32,
  60,
  91,
  121,
  152,
  182,
  213,
  244,
  274,
  305,
  335,
];

const expectedPeriodEnds = [
  31,
  59,
  90,
  120,
  151,
  181,
  212,
  243,
  273,
  304,
  334,
  365,
];

const expectedPeriodLengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

// ============================================================
// TEST APPLICATION
// ============================================================

Widget createReadingPlanApp(BibleReadingPlanViewModel viewModel) {
  return MaterialApp(
    home: ChangeNotifierProvider<BibleReadingPlanViewModel>.value(
      value: viewModel,
      child: const ReadingPlanScreen(),
    ),
  );
}

// ============================================================
// TEST HELPERS
// ============================================================

BibleReadingPlanViewModel createViewModel(
  FakeBibleReadingPlanRepository repository,
) {
  final viewModel = BibleReadingPlanViewModel(repository);

  addTearDown(viewModel.dispose);

  return viewModel;
}

Future<BibleReadingPlanViewModel> openReadingPlan(
  WidgetTester tester,
  FakeBibleReadingPlanRepository repository,
) async {
  final viewModel = createViewModel(repository);

  await viewModel.loadPlans();

  await tester.pumpWidget(createReadingPlanApp(viewModel));

  await tester.pumpAndSettle();

  return viewModel;
}

FakeBibleReadingPlanRepository createSuccessRepository() {
  return FakeBibleReadingPlanRepository()..result = createSamplePlans();
}

Finder findPeriod(int index) {
  return find.byKey(PageStorageKey<String>('period_$index'));
}

// Mengambil seluruh struktur periode dari ListView.
// Tidak bergantung pada jumlah widget yang sedang terlihat.
List<ExpansionTile> getPeriodTiles(WidgetTester tester) {
  final listView = tester.widget<ListView>(find.byType(ListView));

  final delegate = listView.childrenDelegate as SliverChildListDelegate;

  return delegate.children
      .whereType<Card>()
      .map((card) => card.child as ExpansionTile)
      .toList();
}

// Mengambil teks judul dari ListTile sesi bacaan.
String getDayTitle(Widget widget) {
  final tile = widget as ListTile;

  return (tile.title as Text).data!;
}

// Mengambil teks subtitle dari ListTile sesi bacaan.
String getDaySubtitle(Widget widget) {
  final tile = widget as ListTile;

  return (tile.subtitle as Text).data!;
}

// ============================================================
// WIDGET TESTING
// ============================================================

void main() {
  // ==========================================================
  // GROUP 1: SCREEN STRUCTURE DAN INITIAL STATE
  // ==========================================================

  group('US-06 Widget Screen Structure', () {
    // TEST 01
    testWidgets('ReadingPlanScreen berhasil ditampilkan', (tester) async {
      final viewModel = createViewModel(FakeBibleReadingPlanRepository());

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      expect(find.byType(Scaffold), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 02
    testWidgets('AppBar menampilkan judul yang benar', (tester) async {
      final viewModel = createViewModel(FakeBibleReadingPlanRepository());

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      expect(
        find.widgetWithText(AppBar, 'Baca Alkitab 365 Hari'),
        findsOneWidget,
      );
    });

    // TEST 03
    testWidgets('Initial state menampilkan loading indicator', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      final viewModel = createViewModel(repository);

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      expect(viewModel.state, BibleReadingPlanState.initial);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(repository.getAllPlansCallCount, 0);
    });
  });

  // ==========================================================
  // GROUP 2: LOADING STATE
  // ==========================================================

  group('US-06 Widget Loading State', () {
    // TEST 04
    testWidgets('Loading menampilkan indikator proses', (tester) async {
      final repository = createSuccessRepository();

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final viewModel = createViewModel(repository);

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      final loading = viewModel.loadPlans();

      await tester.pump();

      expect(viewModel.state, BibleReadingPlanState.loading);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(find.byType(Card), findsNothing);

      expect(repository.getAllPlansCallCount, 1);

      completer.complete(repository.result);

      await loading;

      await tester.pumpAndSettle();
    });

    // TEST 05
    testWidgets('Consumer memperbarui loading menjadi success', (tester) async {
      final repository = createSuccessRepository();

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final viewModel = createViewModel(repository);

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      final loading = viewModel.loadPlans();

      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(repository.result);

      await loading;

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    // TEST 06
    testWidgets('Consumer memperbarui loading menjadi empty', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final viewModel = createViewModel(repository);

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      final loading = viewModel.loadPlans();

      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]);

      await loading;

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.empty);

      expect(
        find.text('Rencana bacaan Alkitab belum tersedia.'),
        findsOneWidget,
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  // ==========================================================
  // GROUP 3: EMPTY STATE DAN RECOVERY
  // ==========================================================

  group('US-06 Widget Empty State', () {
    // TEST 07
    testWidgets('Empty state menampilkan pesan yang benar', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      await openReadingPlan(tester, repository);

      expect(
        find.text('Rencana bacaan Alkitab belum tersedia.'),
        findsOneWidget,
      );

      expect(find.byType(Card), findsNothing);

      expect(find.byType(ListView), findsNothing);
    });

    // TEST 08
    testWidgets('Empty state menyediakan tombol retry aktif', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      await openReadingPlan(tester, repository);

      final finder = find.widgetWithText(ElevatedButton, 'Coba Lagi');

      expect(finder, findsOneWidget);

      final button = tester.widget<ElevatedButton>(finder);

      expect(button.onPressed, isNotNull);

      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    // TEST 09
    testWidgets('Retry setelah empty berhasil memuat data', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      final viewModel = await openReadingPlan(tester, repository);

      repository.result = createSamplePlans();

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(repository.getAllPlansCallCount, 2);

      expect(find.text('Coba Lagi'), findsNothing);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 4: ERROR STATE DAN RECOVERY
  // ==========================================================

  group('US-06 Widget Error State', () {
    // TEST 10
    testWidgets('Error state menampilkan pesan kegagalan', (tester) async {
      final repository = FakeBibleReadingPlanRepository()
        ..error = StateError('Simulated failure');

      await openReadingPlan(tester, repository);

      expect(find.text('Gagal memuat rencana bacaan Alkitab.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      expect(find.byType(Card), findsNothing);
    });

    // TEST 11
    testWidgets('Dataset tidak lengkap menampilkan error', (tester) async {
      final repository = FakeBibleReadingPlanRepository()
        ..result = createSamplePlans(totalDays: 364);

      final viewModel = await openReadingPlan(tester, repository);

      expect(viewModel.state, BibleReadingPlanState.error);

      expect(find.text('Jadwal bacaan tidak lengkap.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    // TEST 12
    testWidgets('Retry setelah error berhasil memuat data', (tester) async {
      final repository = FakeBibleReadingPlanRepository()
        ..error = StateError('First failure');

      final viewModel = await openReadingPlan(tester, repository);

      repository.error = null;

      repository.result = createSamplePlans();

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.success);

      expect(repository.getAllPlansCallCount, 2);

      expect(find.text('Coba Lagi'), findsNothing);

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    // TEST 13
    testWidgets('Consumer memperbarui loading menjadi error', (tester) async {
      final repository = FakeBibleReadingPlanRepository();

      final completer = Completer<List<BibleReadingPlan>>();

      repository.completer = completer;

      final viewModel = createViewModel(repository);

      await tester.pumpWidget(createReadingPlanApp(viewModel));

      final loading = viewModel.loadPlans();

      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.completeError(StateError('Delayed failure'));

      await loading;

      await tester.pumpAndSettle();

      expect(viewModel.state, BibleReadingPlanState.error);

      expect(find.text('Gagal memuat rencana bacaan Alkitab.'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  // ==========================================================
  // GROUP 5: SUCCESS STATE
  // ==========================================================

  group('US-06 Widget Success State', () {
    // TEST 14
    testWidgets('Success menampilkan judul daftar periode', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      expect(find.text('Daftar Periode Bacaan'), findsOneWidget);
    });

    // TEST 15
    testWidgets('Success menampilkan ListView', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      expect(find.byType(ListView), findsOneWidget);

      expect(find.byType(ExpansionTile), findsWidgets);
    });

    // TEST 16
    testWidgets('Success tidak menampilkan loading atau retry', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text('Coba Lagi'), findsNothing);
    });

    // TEST 17
    testWidgets('Success memuat data satu kali tanpa exception', (
      tester,
    ) async {
      final repository = createSuccessRepository();

      await openReadingPlan(tester, repository);

      expect(repository.getAllPlansCallCount, 1);

      expect(repository.getPlanByDayCallCount, 0);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 6: PERIOD STRUCTURE
  // ==========================================================

  group('US-06 Widget Period Structure', () {
    // TEST 18
    testWidgets('ListView memiliki tepat 12 periode', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      expect(periods.length, 12);
    });

    // TEST 19
    testWidgets('Judul dan key seluruh periode benar', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      for (var index = 0; index < periods.length; index++) {
        final period = periods[index];

        expect((period.title as Text).data, 'Periode ${index + 1}');

        expect(period.key, PageStorageKey<String>('period_$index'));
      }
    });

    // TEST 20
    testWidgets('Rentang hari seluruh periode benar', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      for (var index = 0; index < periods.length; index++) {
        expect(
          (periods[index].subtitle as Text).data,
          'Hari ${expectedPeriodStarts[index]}'
          '–${expectedPeriodEnds[index]} • '
          '${expectedPeriodLengths[index]} sesi',
        );
      }
    });

    // TEST 21
    testWidgets('Jumlah sesi seluruh periode adalah 365', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      var totalSessions = 0;

      for (var index = 0; index < periods.length; index++) {
        expect(periods[index].children.length, expectedPeriodLengths[index]);

        totalSessions += periods[index].children.length;
      }

      expect(totalSessions, 365);
    });
  });

  // ==========================================================
  // GROUP 7: EXPAND DAN COLLAPSE
  // ==========================================================

  group('US-06 Widget Period Interaction', () {
    // TEST 22
    testWidgets('Periode pertama awalnya tertutup', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      expect(findPeriod(0), findsOneWidget);

      expect(find.text('Hari ke-1'), findsNothing);
    });

    // TEST 23
    testWidgets('Menekan periode pertama membuka sesi bacaan', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      await tester.tap(find.text('Periode 1'));

      await tester.pumpAndSettle();

      expect(find.text('Hari ke-1'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 24
    testWidgets('Menekan kembali periode menutup sesi bacaan', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      await tester.tap(find.text('Periode 1'));

      await tester.pumpAndSettle();

      expect(find.text('Hari ke-1'), findsOneWidget);

      await tester.tap(find.text('Periode 1'));

      await tester.pumpAndSettle();

      expect(find.text('Hari ke-1'), findsNothing);
    });

    // TEST 25
    testWidgets('Beberapa periode dapat terbuka secara independen', (
      tester,
    ) async {
      await openReadingPlan(tester, createSuccessRepository());

      await tester.tap(find.text('Periode 1'));

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Periode 2'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.ensureVisible(find.text('Periode 2'));

      await tester.tap(find.text('Periode 2'));

      await tester.pumpAndSettle();

      expect(find.text('Hari ke-32'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Periode 1'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.ensureVisible(find.text('Periode 1'));

      expect(find.text('Hari ke-1'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  // ==========================================================
  // GROUP 8: READING SESSION CONTENT
  // ==========================================================

  group('US-06 Widget Reading Session Content', () {
    // TEST 26
    testWidgets('Sesi pertama memiliki informasi yang benar', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      final firstDay = periods.first.children.first;

      expect(getDayTitle(firstDay), 'Hari ke-1');

      expect(getDaySubtitle(firstDay), '2 pasal • 56 ayat');
    });

    // TEST 27
    testWidgets('Sesi terakhir memiliki informasi yang benar', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      final lastDay = periods.last.children.last;

      expect(getDayTitle(lastDay), 'Hari ke-365');

      expect(getDaySubtitle(lastDay), '1 pasal • 31 ayat');
    });

    // TEST 28
    testWidgets('Seluruh sesi ditampilkan secara berurutan', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      final dayTitles = periods
          .expand((period) => period.children)
          .map(getDayTitle)
          .toList();

      final expectedTitles = List.generate(
        365,
        (index) => 'Hari ke-${index + 1}',
      );

      expect(dayTitles, expectedTitles);
    });

    // TEST 29
    testWidgets('Tidak terdapat duplikasi sesi bacaan', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periods = getPeriodTiles(tester);

      final dayTitles = periods
          .expand((period) => period.children)
          .map(getDayTitle)
          .toList();

      expect(dayTitles.length, 365);

      expect(dayTitles.toSet().length, 365);
    });

    // TEST 30
    testWidgets('Subtitle seluruh sesi sesuai data Model', (tester) async {
      final repository = createSuccessRepository();

      await openReadingPlan(tester, repository);

      final periods = getPeriodTiles(tester);

      final dayItems = periods.expand((period) => period.children).toList();

      for (var index = 0; index < dayItems.length; index++) {
        final plan = repository.result[index];

        expect(
          getDaySubtitle(dayItems[index]),
          '${plan.totalChapters} pasal • '
          '${plan.totalVerses} ayat',
        );
      }
    });
  });

  // ==========================================================
  // GROUP 9: DESIGN SYSTEM
  // ==========================================================

  group('US-06 Widget Design System', () {
    // TEST 31
    testWidgets('Scaffold dan AppBar menggunakan warna desain', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));

      final appBar = tester.widget<AppBar>(find.byType(AppBar));

      expect(scaffold.backgroundColor, const Color(0xFFF8F5EE));

      expect(appBar.backgroundColor, const Color(0xFF00513C));

      expect(appBar.foregroundColor, Colors.white);
    });

    // TEST 32
    testWidgets('Card periode menggunakan desain yang benar', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final card = tester.widget<Card>(find.byType(Card).first);

      expect(card.color, const Color(0xFFE4EFE8));

      expect(card.elevation, 2);

      expect(card.margin, const EdgeInsets.only(bottom: 10));

      expect(card.clipBehavior, Clip.antiAlias);

      final shape = card.shape as RoundedRectangleBorder;

      expect(shape.borderRadius, BorderRadius.circular(16));

      expect(shape.side.color, const Color(0xFFB7D3C3));

      expect(shape.side.width, 1);
    });

    // TEST 33
    testWidgets('Padding dan tipografi mengikuti desain', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final listView = tester.widget<ListView>(find.byType(ListView));

      expect(listView.padding, const EdgeInsets.all(16));

      final heading = tester.widget<Text>(find.text('Daftar Periode Bacaan'));

      expect(heading.style?.fontSize, 20);

      expect(heading.style?.fontWeight, FontWeight.bold);

      expect(heading.style?.color, const Color(0xFF00513C));

      final periods = getPeriodTiles(tester);

      final title = periods.first.title as Text;

      final subtitle = periods.first.subtitle as Text;

      expect(title.style?.fontSize, 17);

      expect(title.style?.fontWeight, FontWeight.bold);

      expect(title.style?.color, const Color(0xFF00513C));

      expect(subtitle.style?.fontSize, 14);

      expect(subtitle.style?.color, Colors.black87);
    });

    // TEST 34
    testWidgets('Tombol retry menggunakan Dark Green dan Gold', (tester) async {
      await openReadingPlan(tester, FakeBibleReadingPlanRepository());

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Coba Lagi'),
      );

      expect(
        button.style?.backgroundColor?.resolve({}),
        const Color(0xFF00513C),
      );

      expect(
        button.style?.foregroundColor?.resolve({}),
        const Color(0xFFE9C46A),
      );
    });
  });

  // ==========================================================
  // GROUP 10: SCROLLING DAN RENDERING SAFETY
  // ==========================================================

  group('US-06 Widget Scrolling Safety', () {
    // TEST 35
    testWidgets('Pengguna dapat scroll menuju periode terakhir', (
      tester,
    ) async {
      await openReadingPlan(tester, createSuccessRepository());

      await tester.scrollUntilVisible(
        find.text('Periode 12'),
        250,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.pumpAndSettle();

      expect(find.text('Periode 12').hitTestable(), findsOneWidget);

      expect(find.text('Hari 335–365 • 31 sesi'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 36
    testWidgets('Pengguna dapat membuka sesi terakhir', (tester) async {
      await openReadingPlan(tester, createSuccessRepository());

      final periodFinder = find.text('Periode 12');

      final scrollableFinder = find.byType(Scrollable).first;

      // Scroll menuju periode terakhir.
      await tester.scrollUntilVisible(
        periodFinder,
        250,
        scrollable: scrollableFinder,
      );

      // Menunggu scrolling dan rendering selesai.
      await tester.pumpAndSettle();

      // Memastikan posisi periode berada dalam viewport.
      await tester.ensureVisible(periodFinder);

      await tester.pumpAndSettle();

      // Memastikan widget dapat menerima interaksi.
      expect(periodFinder.hitTestable(), findsOneWidget);

      // Membuka periode terakhir.
      await tester.tap(periodFinder.hitTestable());

      await tester.pumpAndSettle();

      // Memastikan periode terakhir berhasil terbuka.
      expect(find.text('Hari ke-335'), findsOneWidget);

      final lastDayFinder = find.text('Hari ke-365');

      // Scroll menuju sesi bacaan terakhir.
      await tester.scrollUntilVisible(
        lastDayFinder,
        300,
        scrollable: scrollableFinder,
      );

      await tester.pumpAndSettle();

      await tester.ensureVisible(lastDayFinder);

      await tester.pumpAndSettle();

      // Memastikan sesi terakhir dapat dilihat pengguna.
      expect(lastDayFinder.hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TEST 37
    testWidgets('Halaman dapat dirender pada layar smartphone', (tester) async {
      tester.view.physicalSize = const Size(360, 800);

      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.resetPhysicalSize);

      addTearDown(tester.view.resetDevicePixelRatio);

      await openReadingPlan(tester, createSuccessRepository());

      expect(find.byType(ReadingPlanScreen), findsOneWidget);

      await tester.tap(find.text('Periode 1'));

      await tester.pumpAndSettle();

      expect(find.text('Hari ke-1'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
