import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:renungan_harian_flutter/repositories/favorite_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/favorite_viewmodel.dart';

import 'helpers/fake_favorite_service.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';

import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';

import 'package:renungan_harian_flutter/screens/devotional/devotional_screen.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_detail_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';

import 'package:renungan_harian_flutter/services/devotional_service.dart';

import 'package:renungan_harian_flutter/viewmodels/devotional_viewmodel.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Fake DevotionalService untuk menyediakan data renungan
// tanpa melakukan koneksi ke API Railway.
class NavigationDevotionalService extends DevotionalService {
  final List<Devotional> devotionals;

  NavigationDevotionalService(this.devotionals);

  @override
  Future<List<Devotional>> getDevotionals() async {
    return devotionals;
  }
}

// Membuat aplikasi khusus pengujian navigasi.
Widget createNavigationApp({
  required Widget home,
  required FakeJournalService journalService,
}) {
  return MultiProvider(
    providers: [
      Provider<JournalRepository>(
        create: (_) => JournalRepository(journalService),
      ),
      ChangeNotifierProvider<FavoriteViewModel>(
        create: (_) =>
            FavoriteViewModel(FavoriteRepository(FakeFavoriteService()))
              ..loadFavorites(),
      ),
    ],

    child: MaterialApp(
      home: home,

      routes: {
        '/tulis-refleksi': (context) {
          final devotionalId =
              ModalRoute.of(context)?.settings.arguments as int?;

          return ChangeNotifierProvider<JournalViewModel>(
            create: (context) =>
                JournalViewModel(context.read<JournalRepository>()),

            child: JournalEditorScreen(devotionalId: devotionalId),
          );
        },
      },
    ),
  );
}

// Membuka Renungan Harian menggunakan data simulasi.
Future<void> openDailyDevotional(
  WidgetTester tester,
  Devotional devotional,
  FakeJournalService journalService,
) async {
  await tester.pumpWidget(
    createNavigationApp(
      journalService: journalService,

      home: ChangeNotifierProvider<DevotionalViewModel>(
        create: (_) => DevotionalViewModel(
          DevotionalRepository(NavigationDevotionalService([devotional])),
        )..loadTodayDevotional(),

        child: const DevotionalScreen(),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

// Membuka Detail Renungan Sebelumnya.
Future<void> openPreviousDevotional(
  WidgetTester tester,
  Devotional devotional,
  FakeJournalService journalService,
) async {
  await tester.pumpWidget(
    createNavigationApp(
      journalService: journalService,

      home: DevotionalDetailScreen(devotional: devotional),
    ),
  );

  await tester.pumpAndSettle();
}

// Menekan tombol Tulis Refleksi.
Future<void> tapReflectionButton(WidgetTester tester) async {
  final button = find.widgetWithText(ElevatedButton, 'Tulis Refleksi');

  expect(button, findsOneWidget);

  await tester.ensureVisible(button);

  await tester.tap(button);

  await tester.pumpAndSettle();
}

// Mengisi dan menyimpan jurnal.
Future<void> saveReflection(WidgetTester tester) async {
  final fields = find.byType(TextFormField);

  expect(fields, findsNWidgets(2));

  await tester.enterText(fields.at(0), 'Refleksi Pengujian Navigasi');

  await tester.enterText(
    fields.at(1),
    'Saya belajar untuk tetap bertumbuh dalam iman.',
  );

  await tester.pump();

  final button = find.widgetWithText(ElevatedButton, 'Simpan Refleksi');

  await tester.ensureVisible(button);

  await tester.tap(button);

  await tester.pumpAndSettle();
}

void main() {
  final today = DateTime.now();

  final dailyDevotional = Devotional(
    id: 708,
    title: 'Renungan Hari Ini',
    verseReference: 'Amsal 3:5',
    verseText: 'Percayalah kepada TUHAN.',
    content: 'Isi renungan hari ini.',
    closing: 'Tetap bertumbuh dalam iman.',
    month: today.month,
    day: today.day,
  );

  final previousDevotional = Devotional(
    id: 707,
    title: 'Renungan Sebelumnya',
    verseReference: 'Roma 1:21',
    verseText: 'Muliakanlah Tuhan.',
    content: 'Isi renungan sebelumnya.',
    closing: 'Tetaplah bersyukur.',
    month: 10,
    day: 28,
  );

  group('US-04 Journal Navigation', () {
    // TEST 1: Navigasi dari US-01.
    testWidgets('US-01 membuka JournalEditorScreen', (tester) async {
      final service = FakeJournalService();

      await openDailyDevotional(tester, dailyDevotional, service);

      expect(find.byType(DevotionalScreen), findsOneWidget);

      await tapReflectionButton(tester);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Jurnal Refleksi'), findsOneWidget);
    });

    // TEST 2: Pengiriman ID dari US-01.
    testWidgets('US-01 mengirimkan devotionalId dengan benar', (tester) async {
      final service = FakeJournalService();

      await openDailyDevotional(tester, dailyDevotional, service);

      await tapReflectionButton(tester);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(editor.devotionalId, dailyDevotional.id);

      expect(editor.devotionalId, 708);
    });

    // TEST 3: Penyimpanan dari US-01.
    testWidgets('Penyimpanan dari US-01 kembali ke Renungan Harian', (
      tester,
    ) async {
      final service = FakeJournalService();

      await openDailyDevotional(tester, dailyDevotional, service);

      await tapReflectionButton(tester);

      await saveReflection(tester);

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(DevotionalScreen), findsOneWidget);

      expect(find.text('Jurnal refleksi berhasil disimpan.'), findsOneWidget);

      expect(service.saveCallCount, 1);

      expect(service.lastSavedJournal!.devotionalId, 708);
    });

    // TEST 4: Navigasi dari US-02.
    testWidgets('US-02 membuka JournalEditorScreen', (tester) async {
      final service = FakeJournalService();

      await openPreviousDevotional(tester, previousDevotional, service);

      expect(find.byType(DevotionalDetailScreen), findsOneWidget);

      await tapReflectionButton(tester);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Jurnal Refleksi'), findsOneWidget);
    });

    // TEST 5: Pengiriman ID dari US-02.
    testWidgets('US-02 mengirimkan devotionalId dengan benar', (tester) async {
      final service = FakeJournalService();

      await openPreviousDevotional(tester, previousDevotional, service);

      await tapReflectionButton(tester);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(editor.devotionalId, previousDevotional.id);

      expect(editor.devotionalId, 707);
    });

    // TEST 6: Penyimpanan dari US-02.
    testWidgets('Penyimpanan dari US-02 kembali ke Detail Renungan', (
      tester,
    ) async {
      final service = FakeJournalService();

      await openPreviousDevotional(tester, previousDevotional, service);

      await tapReflectionButton(tester);

      await saveReflection(tester);

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(DevotionalDetailScreen), findsOneWidget);

      expect(find.text('Jurnal refleksi berhasil disimpan.'), findsOneWidget);

      expect(service.saveCallCount, 1);

      expect(service.lastSavedJournal!.devotionalId, 707);
    });
  });
}
