import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/models/bible_reading_progress.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';
import 'package:renungan_harian_flutter/repositories/bible_reading_progress_repository.dart';
import 'package:renungan_harian_flutter/screens/bible_reading_plan/daily_reading_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

import 'helpers/fake_bible_reading_progress_service.dart';

class ControlledWidgetProgressService extends FakeBibleReadingProgressService {
  Completer<void>? loadingGate;
  Completer<void>? savingGate;

  bool failLoading = false;

  @override
  Future<BibleReadingProgress> getProgressByDay(int day) async {
    final gate = loadingGate;

    if (gate != null) {
      await gate.future;
    }

    if (failLoading) {
      throw StateError('Simulated progress loading failure');
    }

    return super.getProgressByDay(day);
  }

  @override
  Future<void> markCompleted(int day) async {
    final gate = savingGate;

    if (gate != null) {
      await gate.future;
    }

    await super.markCompleted(day);
  }
}

void main() {
  const darkGreen = Color(0xFF00513C);
  const gold = Color(0xFFE9C46A);

  const genesis = BibleBook(
    id: 1,
    name: 'Kejadian',
    abbreviation: 'Kej',
    chapterCount: 50,
  );

  const matthew = BibleBook(
    id: 40,
    name: 'Matius',
    abbreviation: 'Mat',
    chapterCount: 28,
  );

  final samplePlan = BibleReadingPlan(
    day: 1,
    totalVerses: 81,
    oldTestament: const [
      BibleReadingChapter(book: 1, chapter: 1, verses: 31),
      BibleReadingChapter(book: 1, chapter: 2, verses: 25),
    ],
    newTestament: const [BibleReadingChapter(book: 40, chapter: 1, verses: 25)],
  );

  late ControlledWidgetProgressService service;

  setUp(() {
    service = ControlledWidgetProgressService();
  });

  DailyReadingViewModel createViewModel() {
    final viewModel = DailyReadingViewModel(
      BibleRepository(booksLoader: () async => [genesis, matthew]),
      plan: samplePlan,
      progressRepository: BibleReadingProgressRepository(service),
    );

    addTearDown(viewModel.dispose);

    return viewModel;
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    DailyReadingViewModel viewModel,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<DailyReadingViewModel>.value(
          value: viewModel,
          child: const DailyReadingScreen(),
        ),
      ),
    );
  }

  Future<DailyReadingViewModel> showScreen(
    WidgetTester tester, {
    bool completed = false,
  }) async {
    if (completed) {
      await service.markCompleted(1);
    }

    final viewModel = createViewModel();

    await viewModel.loadBooks();
    await viewModel.loadProgress();

    await pumpScreen(tester, viewModel);

    await tester.pumpAndSettle();

    return viewModel;
  }

  Finder completionButton(String label) {
    return find.widgetWithText(ElevatedButton, label);
  }

  Future<void> tapCompletionButton(WidgetTester tester, String label) async {
    final button = completionButton(label);

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  // ==========================================================
  // GROUP 1: COMPLETION BUTTON DESIGN
  // ==========================================================

  group('Daily Progress Widget Button Design', () {
    testWidgets('menampilkan tombol Tandai Selesai', (tester) async {
      await showScreen(tester);

      expect(completionButton('Tandai Selesai'), findsOneWidget);

      expect(completionButton('Batalkan Selesai'), findsNothing);
    });

    testWidgets('menampilkan tombol Batalkan Selesai', (tester) async {
      await showScreen(tester, completed: true);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      expect(completionButton('Tandai Selesai'), findsNothing);
    });

    testWidgets('menampilkan ikon bacaan belum selesai', (tester) async {
      await showScreen(tester);

      expect(
        find.descendant(
          of: completionButton('Tandai Selesai'),
          matching: find.byIcon(Icons.check_circle_outline),
        ),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan ikon bacaan selesai', (tester) async {
      await showScreen(tester, completed: true);

      expect(
        find.descendant(
          of: completionButton('Batalkan Selesai'),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
    });

    testWidgets('background tombol menggunakan darkGreen', (tester) async {
      await showScreen(tester);

      final button = tester.widget<ElevatedButton>(
        completionButton('Tandai Selesai'),
      );

      expect(
        button.style!.backgroundColor!.resolve(<WidgetState>{}),
        darkGreen,
      );
    });

    testWidgets('foreground tombol menggunakan gold', (tester) async {
      await showScreen(tester);

      final button = tester.widget<ElevatedButton>(
        completionButton('Tandai Selesai'),
      );

      expect(button.style!.foregroundColor!.resolve(<WidgetState>{}), gold);
    });

    testWidgets('tombol berada di bawah bagian bacaan', (tester) async {
      await showScreen(tester);

      final listView = tester.widget<ListView>(find.byType(ListView));

      final delegate = listView.childrenDelegate as SliverChildListDelegate;

      final children = delegate.children;

      final readingCards = children.whereType<Card>().toList();

      expect(readingCards.length, 3);

      final lastCardIndex = children.lastIndexWhere((widget) => widget is Card);

      final buttonIndex = children.indexWhere(
        (widget) => widget is SizedBox && widget.child is ElevatedButton,
      );

      expect(buttonIndex, greaterThan(lastCardIndex));
      expect(buttonIndex, greaterThanOrEqualTo(0));
    });
  });

  // ==========================================================
  // GROUP 2: COMPLETION INTERACTION
  // ==========================================================

  group('Daily Progress Widget Interaction', () {
    testWidgets('menekan tombol Tandai Selesai', (tester) async {
      final viewModel = await showScreen(tester);

      await tapCompletionButton(tester, 'Tandai Selesai');

      expect(viewModel.isCompleted, isTrue);
      expect(await service.isCompleted(1), isTrue);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);
    });

    testWidgets('menekan tombol Batalkan Selesai', (tester) async {
      final viewModel = await showScreen(tester, completed: true);

      await tapCompletionButton(tester, 'Batalkan Selesai');

      expect(viewModel.isCompleted, isFalse);
      expect(await service.isCompleted(1), isFalse);

      expect(completionButton('Tandai Selesai'), findsOneWidget);
    });

    testWidgets('menampilkan SnackBar penyelesaian', (tester) async {
      await showScreen(tester);

      await tapCompletionButton(tester, 'Tandai Selesai');

      expect(find.byType(SnackBar), findsOneWidget);

      expect(find.text('Bacaan harian ditandai selesai.'), findsOneWidget);
    });

    testWidgets('menampilkan SnackBar pembatalan', (tester) async {
      await showScreen(tester, completed: true);

      await tapCompletionButton(tester, 'Batalkan Selesai');

      expect(find.byType(SnackBar), findsOneWidget);

      expect(
        find.text('Status penyelesaian bacaan dibatalkan.'),
        findsOneWidget,
      );
    });
  });

  // ==========================================================
  // GROUP 3: ASYNCHRONOUS UI STATES
  // ==========================================================

  group('Daily Progress Widget Async States', () {
    testWidgets('loading indicator saat memuat progress', (tester) async {
      final viewModel = createViewModel();

      await viewModel.loadBooks();

      service.loadingGate = Completer<void>();

      final operation = viewModel.loadProgress();

      await pumpScreen(tester, viewModel);
      await tester.pump();

      expect(viewModel.isProgressLoading, isTrue);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(completionButton('Tandai Selesai'), findsNothing);

      service.loadingGate!.complete();

      await operation;
      await tester.pumpAndSettle();

      expect(completionButton('Tandai Selesai'), findsOneWidget);
    });

    testWidgets('loading indicator saat menyimpan progress', (tester) async {
      final viewModel = await showScreen(tester);

      service.savingGate = Completer<void>();

      final button = completionButton('Tandai Selesai');

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();

      await tester.tap(button);
      await tester.pump();

      expect(viewModel.isSavingProgress, isTrue);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(completionButton('Tandai Selesai'), findsNothing);

      service.savingGate!.complete();

      await tester.pumpAndSettle();

      expect(viewModel.isSavingProgress, isFalse);
      expect(viewModel.isCompleted, isTrue);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 4: ERROR HANDLING
  // ==========================================================

  group('Daily Progress Widget Error Handling', () {
    testWidgets('menampilkan error dan menjalankan Coba Lagi', (tester) async {
      service.failLoading = true;

      final viewModel = await showScreen(tester);

      expect(
        find.text('Gagal memuat status penyelesaian bacaan.'),
        findsOneWidget,
      );

      final retryButton = find.widgetWithText(ElevatedButton, 'Coba Lagi');

      expect(retryButton, findsOneWidget);

      service.failLoading = false;

      await tester.ensureVisible(retryButton);
      await tester.pumpAndSettle();

      await tester.tap(retryButton);
      await tester.pumpAndSettle();

      expect(viewModel.isProgressLoaded, isTrue);

      expect(
        find.text('Gagal memuat status penyelesaian bacaan.'),
        findsNothing,
      );

      expect(completionButton('Tandai Selesai'), findsOneWidget);
    });
  });

  // ==========================================================
  // GROUP 5: RESPONSIVE DESIGN
  // ==========================================================

  group('Daily Progress Widget Responsive Design', () {
    testWidgets('responsif pada layar 360 x 800', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final viewModel = await showScreen(tester);

      final button = completionButton('Tandai Selesai');

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();

      expect(button.hitTestable(), findsOneWidget);

      final buttonSize = tester.getSize(button);

      expect(buttonSize.width, lessThanOrEqualTo(360));
      expect(buttonSize.width, greaterThan(0));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(viewModel.isCompleted, isTrue);

      expect(completionButton('Batalkan Selesai'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
