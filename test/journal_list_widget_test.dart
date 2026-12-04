import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_list_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Fake Service untuk mengendalikan loading state.
class DelayedJournalListService extends FakeJournalService {
  final Completer<List<JournalEntry>> readCompleter =
      Completer<List<JournalEntry>>();

  @override
  Future<List<JournalEntry>> getJournals() {
    readCallCount++;

    return readCompleter.future;
  }
}

// Membuat aplikasi khusus pengujian JournalListScreen.
Widget createJournalListApp(FakeJournalService service) {
  return MaterialApp(
    home: ChangeNotifierProvider<JournalViewModel>(
      create: (_) =>
          JournalViewModel(JournalRepository(service))..loadJournals(),

      child: const JournalListScreen(),
    ),
  );
}

// Membuka halaman daftar jurnal.
Future<void> openJournalList(
  WidgetTester tester,
  FakeJournalService service,
) async {
  await tester.pumpWidget(createJournalListApp(service));

  await tester.pumpAndSettle();
}

void main() {
  final firstJournal = JournalEntry(
    id: 1,
    devotionalId: 708,
    title: 'Refleksi Pertama',
    content: 'Saya belajar untuk bertumbuh dalam iman.',
    createdAt: DateTime(2026, 12, 3, 9, 0),
    updatedAt: DateTime(2026, 12, 3, 9, 0),
  );

  final secondJournal = JournalEntry(
    id: 2,
    devotionalId: 709,
    title: 'Refleksi Kedua',
    content: 'Saya belajar untuk tetap bersyukur.',
    createdAt: DateTime(2026, 12, 4, 10, 0),
    updatedAt: DateTime(2026, 12, 4, 10, 0),
  );

  group('US-05 JournalList Widget', () {
    // TEST 1: Tampilan halaman daftar jurnal.
    testWidgets('JournalListScreen berhasil ditampilkan', (tester) async {
      final service = FakeJournalService();

      await openJournalList(tester, service);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(service.readCallCount, 1);
    });

    // TEST 2: Judul AppBar.
    testWidgets('AppBar menampilkan judul Jurnal Refleksi', (tester) async {
      final service = FakeJournalService();

      await openJournalList(tester, service);

      expect(find.widgetWithText(AppBar, 'Jurnal Refleksi'), findsOneWidget);
    });

    // TEST 3: Loading state.
    testWidgets('Consumer menampilkan indikator loading', (tester) async {
      final service = DelayedJournalListService();

      await tester.pumpWidget(createJournalListApp(service));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(service.readCallCount, 1);

      service.readCompleter.complete([firstJournal]);

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text(firstJournal.title), findsOneWidget);
    });

    // TEST 4: Success state.
    testWidgets('Consumer menampilkan daftar jurnal', (tester) async {
      final service = FakeJournalService();

      service.journals = [secondJournal, firstJournal];

      await openJournalList(tester, service);

      expect(find.byType(Card), findsNWidgets(2));

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(find.text(secondJournal.title), findsOneWidget);
    });

    // TEST 5: Judul dan isi jurnal.
    testWidgets('Kartu jurnal menampilkan judul dan isi refleksi', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journals = [firstJournal];

      await openJournalList(tester, service);

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(find.text(firstJournal.content), findsOneWidget);
    });

    // TEST 6: Format tanggal Indonesia.
    testWidgets('Tanggal jurnal ditampilkan dalam bahasa Indonesia', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journals = [secondJournal, firstJournal];

      await openJournalList(tester, service);

      expect(find.text('4 Desember 2026'), findsOneWidget);

      expect(find.text('3 Desember 2026'), findsOneWidget);
    });

    // TEST 7: Urutan tampilan jurnal.
    testWidgets('Daftar mempertahankan urutan jurnal terbaru', (tester) async {
      final service = FakeJournalService();

      service.journals = [secondJournal, firstJournal];

      await openJournalList(tester, service);

      final newestPosition = tester.getTopLeft(find.text(secondJournal.title));

      final oldestPosition = tester.getTopLeft(find.text(firstJournal.title));

      expect(newestPosition.dy, lessThan(oldestPosition.dy));
    });

    // TEST 8: Empty state.
    testWidgets('Consumer menampilkan informasi ketika jurnal kosong', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journals = [];

      await openJournalList(tester, service);

      expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

      expect(
        find.text('Mulailah menuliskan refleksi pribadi Anda.'),
        findsOneWidget,
      );

      expect(find.byType(Card), findsNothing);
    });

    // TEST 9: Error state.
    testWidgets('Consumer menampilkan pesan kegagalan', (tester) async {
      final service = FakeJournalService();

      service.shouldFail = true;

      await openJournalList(tester, service);

      expect(find.text('Gagal memuat jurnal refleksi.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      expect(find.byType(Card), findsNothing);
    });

    // TEST 10: Retry setelah kegagalan.
    testWidgets('Coba Lagi berhasil memuat ulang daftar jurnal', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.shouldFail = true;

      await openJournalList(tester, service);

      expect(find.text('Coba Lagi'), findsOneWidget);

      service.shouldFail = false;
      service.journals = [firstJournal];

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsNothing);

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(service.readCallCount, 2);
    });

    // TEST 11: Pull-to-refresh.
    testWidgets('Pull-to-refresh memperbarui daftar jurnal', (tester) async {
      final service = FakeJournalService();

      service.journals = [firstJournal];

      await openJournalList(tester, service);

      expect(find.byType(Card), findsOneWidget);

      service.journals = [secondJournal, firstJournal];

      await tester.drag(find.byType(ListView), const Offset(0, 400));

      await tester.pumpAndSettle();

      expect(find.byType(Card), findsNWidgets(2));

      expect(find.text(secondJournal.title), findsOneWidget);

      expect(service.readCallCount, 2);
    });

    // TEST 12: Floating Action Button.
    testWidgets('Tombol Tulis Refleksi tersedia dan aktif', (tester) async {
      final service = FakeJournalService();

      await openJournalList(tester, service);

      final finder = find.widgetWithText(
        FloatingActionButton,
        'Tulis Refleksi',
      );

      expect(finder, findsOneWidget);

      final button = tester.widget<FloatingActionButton>(finder);

      expect(button.onPressed, isNotNull);
    });
  });
}
