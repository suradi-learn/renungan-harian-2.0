import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_detail_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Fake Service untuk mengendalikan loading detail jurnal.
class DelayedJournalDetailService extends FakeJournalService {
  final Completer<JournalEntry?> readCompleter = Completer<JournalEntry?>();

  @override
  Future<JournalEntry?> getJournalById(int id) {
    readByIdCallCount++;

    lastRequestedId = id;

    return readCompleter.future;
  }
}

// Membuat aplikasi khusus pengujian JournalDetailScreen.
Widget createJournalDetailApp(FakeJournalService service, {int journalId = 1}) {
  return MaterialApp(
    home: ChangeNotifierProvider<JournalViewModel>(
      create: (_) =>
          JournalViewModel(JournalRepository(service))
            ..loadJournalById(journalId),

      child: JournalDetailScreen(journalId: journalId),
    ),
  );
}

// Membuka halaman detail jurnal.
Future<void> openJournalDetail(
  WidgetTester tester,
  FakeJournalService service, {
  int journalId = 1,
}) async {
  await tester.pumpWidget(
    createJournalDetailApp(service, journalId: journalId),
  );

  await tester.pumpAndSettle();
}

void main() {
  final sampleJournal = JournalEntry(
    id: 1,
    devotionalId: 708,
    title: 'Refleksi Pengujian Detail',
    content: 'Saya belajar untuk bertumbuh dalam iman.',
    createdAt: DateTime(2026, 12, 3, 9, 0),
    updatedAt: DateTime(2026, 12, 4, 10, 0),
  );

  group('US-05 JournalDetail Widget', () {
    // TEST 1: Tampilan halaman detail.
    testWidgets('JournalDetailScreen berhasil ditampilkan', (tester) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(service.readByIdCallCount, 1);
    });

    // TEST 2: Judul AppBar.
    testWidgets('AppBar menampilkan judul Detail Jurnal', (tester) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.widgetWithText(AppBar, 'Detail Jurnal'), findsOneWidget);
    });

    // TEST 3: Loading state.
    testWidgets('Consumer menampilkan indikator loading detail', (
      tester,
    ) async {
      final service = DelayedJournalDetailService();

      await tester.pumpWidget(createJournalDetailApp(service));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(service.readByIdCallCount, 1);

      service.readCompleter.complete(sampleJournal);

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text(sampleJournal.title), findsOneWidget);
    });

    // TEST 4: Pengiriman ID jurnal.
    testWidgets('Journal ID diteruskan kepada Service dengan benar', (
      tester,
    ) async {
      final service = FakeJournalService();

      final requestedJournal = JournalEntry(
        id: 25,
        devotionalId: 708,
        title: 'Refleksi ID 25',
        content: 'Isi refleksi pengujian ID.',
        createdAt: DateTime(2026, 12, 3),
        updatedAt: DateTime(2026, 12, 3),
      );

      service.journalById = requestedJournal;

      await openJournalDetail(tester, service, journalId: 25);

      expect(service.lastRequestedId, 25);

      expect(service.readByIdCallCount, 1);

      final screen = tester.widget<JournalDetailScreen>(
        find.byType(JournalDetailScreen),
      );

      expect(screen.journalId, 25);

      expect(find.text(requestedJournal.title), findsOneWidget);
    });

    // TEST 5: Judul jurnal.
    testWidgets('Detail menampilkan judul jurnal yang benar', (tester) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.text(sampleJournal.title), findsOneWidget);
    });

    // TEST 6: Isi jurnal.
    testWidgets('Detail menampilkan isi refleksi yang benar', (tester) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.text(sampleJournal.content), findsOneWidget);
    });

    // TEST 7: Tanggal pembuatan.
    testWidgets('Tanggal pembuatan ditampilkan dalam bahasa Indonesia', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.text('3 Desember 2026'), findsOneWidget);
    });

    // TEST 8: Tanggal pembaruan.
    testWidgets('Detail menampilkan tanggal terakhir diperbarui', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      expect(find.text('Terakhir diperbarui: 4 Desember 2026'), findsOneWidget);
    });

    // TEST 9: Jurnal tidak ditemukan.
    testWidgets('Consumer menampilkan informasi jurnal tidak ditemukan', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journalById = null;

      await openJournalDetail(tester, service, journalId: 999999);

      expect(find.text('Jurnal tidak ditemukan.'), findsOneWidget);

      expect(find.text('Edit Jurnal'), findsNothing);

      expect(find.text('Hapus Jurnal'), findsNothing);

      expect(service.lastRequestedId, 999999);
    });

    // TEST 10: Error state.
    testWidgets('Consumer menampilkan pesan kegagalan detail jurnal', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.shouldFail = true;

      await openJournalDetail(tester, service);

      expect(find.text('Gagal memuat jurnal refleksi.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      expect(find.text('Edit Jurnal'), findsNothing);

      expect(find.text('Hapus Jurnal'), findsNothing);
    });

    // TEST 11: Retry setelah kegagalan.
    testWidgets('Coba Lagi berhasil memuat ulang detail jurnal', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.shouldFail = true;

      await openJournalDetail(tester, service);

      expect(find.text('Coba Lagi'), findsOneWidget);

      service.shouldFail = false;

      service.journalById = sampleJournal;

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsNothing);

      expect(find.text(sampleJournal.title), findsOneWidget);

      expect(find.text(sampleJournal.content), findsOneWidget);

      expect(service.readByIdCallCount, 2);

      expect(service.lastRequestedId, 1);
    });

    // TEST 12: Tombol Edit dan Hapus.
    testWidgets('Tombol Edit Jurnal dan Hapus Jurnal tersedia dan aktif', (
      tester,
    ) async {
      final service = FakeJournalService();

      service.journalById = sampleJournal;

      await openJournalDetail(tester, service);

      final editFinder = find.widgetWithText(ElevatedButton, 'Edit Jurnal');

      final deleteFinder = find.widgetWithText(OutlinedButton, 'Hapus Jurnal');

      expect(editFinder, findsOneWidget);

      expect(deleteFinder, findsOneWidget);

      final editButton = tester.widget<ElevatedButton>(editFinder);

      final deleteButton = tester.widget<OutlinedButton>(deleteFinder);

      expect(editButton.onPressed, isNotNull);

      expect(deleteButton.onPressed, isNotNull);

      expect(service.updateCallCount, 0);

      expect(service.deleteCallCount, 0);
    });
  });
}
