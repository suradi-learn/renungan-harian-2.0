import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_detail_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Fake Service yang mendukung penghapusan data dalam memori.
class DeletableJournalService extends FakeJournalService {
  DeletableJournalService(JournalEntry journal) {
    journalById = journal;
    journals = [journal];
  }

  bool shouldFailDelete = false;

  bool? navigationResult;

  Completer<void>? deleteCompleter;

  @override
  Future<int> deleteJournal(int id) async {
    deleteCallCount++;

    lastDeletedId = id;

    if (deleteCompleter != null) {
      await deleteCompleter!.future;
    }

    if (shouldFailDelete) {
      throw Exception('Simulasi kegagalan delete jurnal');
    }

    if (deleteResult != 1) {
      return deleteResult;
    }

    if (!journals.any((journal) => journal.id == id)) {
      return 0;
    }

    journals = journals.where((journal) => journal.id != id).toList();

    if (journalById?.id == id) {
      journalById = null;
    }

    return 1;
  }
}

// Membuat aplikasi khusus pengujian penghapusan jurnal.
Widget createJournalDeleteApp(DeletableJournalService service, int journalId) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return Center(
            child: ElevatedButton(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) {
                      return ChangeNotifierProvider<JournalViewModel>(
                        create: (_) =>
                            JournalViewModel(JournalRepository(service))
                              ..loadJournalById(journalId),

                        child: JournalDetailScreen(journalId: journalId),
                      );
                    },
                  ),
                );

                // Merekam hasil navigasi secara langsung.
                service.navigationResult = result;
              },

              child: const Text('Buka Detail'),
            ),
          );
        },
      ),
    ),
  );
}

// Membuka halaman detail jurnal.
Future<void> openJournalDetail(
  WidgetTester tester,
  DeletableJournalService service, {
  int journalId = 25,
}) async {
  await tester.pumpWidget(createJournalDeleteApp(service, journalId));

  await tester.tap(find.text('Buka Detail'));

  await tester.pumpAndSettle();
}

// Membuka dialog konfirmasi penghapusan.
Future<void> openDeleteDialog(WidgetTester tester) async {
  final button = find.widgetWithText(OutlinedButton, 'Hapus Jurnal');

  await tester.ensureVisible(button);

  await tester.tap(button);

  await tester.pumpAndSettle();
}

// Mengonfirmasi penghapusan jurnal.
Future<void> confirmDelete(WidgetTester tester) async {
  final confirmButton = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Hapus'),
  );

  await tester.tap(confirmButton);

  await tester.pumpAndSettle();
}

void main() {
  final sampleJournal = JournalEntry(
    id: 25,
    devotionalId: 708,
    title: 'Refleksi Pengujian Hapus',
    content: 'Isi refleksi untuk pengujian penghapusan.',
    createdAt: DateTime(2026, 12, 3, 9, 0),
    updatedAt: DateTime(2026, 12, 3, 9, 0),
  );

  late DeletableJournalService service;

  setUp(() {
    service = DeletableJournalService(sampleJournal);
  });

  group('US-05 Journal Delete Widget', () {
    // TEST 1: Dialog konfirmasi.
    testWidgets('Tombol Hapus Jurnal membuka dialog konfirmasi', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(find.text('Hapus Jurnal?'), findsOneWidget);

      expect(service.deleteCallCount, 0);
    });

    // TEST 2: Peringatan penghapusan.
    testWidgets('Dialog menampilkan peringatan penghapusan jurnal', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      expect(
        find.text(
          'Apakah Anda yakin ingin menghapus jurnal refleksi ini? '
          'Jurnal yang sudah dihapus tidak dapat dikembalikan.',
        ),
        findsOneWidget,
      );
    });

    // TEST 3: Tombol dialog.
    testWidgets('Dialog menyediakan tombol Batal dan Hapus', (tester) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      final dialog = find.byType(AlertDialog);

      expect(
        find.descendant(of: dialog, matching: find.text('Batal')),
        findsOneWidget,
      );

      expect(
        find.descendant(of: dialog, matching: find.text('Hapus')),
        findsOneWidget,
      );
    });

    // TEST 4: Pembatalan penghapusan.
    testWidgets('Batal tidak menjalankan operasi Delete', (tester) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      await tester.tap(find.text('Batal'));

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(find.text(sampleJournal.title), findsOneWidget);

      expect(service.deleteCallCount, 0);

      expect(service.journals.length, 1);

      expect(service.navigationResult, isNull);
    });

    // TEST 5: Konfirmasi penghapusan.
    testWidgets('Konfirmasi Hapus menjalankan operasi Delete', (tester) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      expect(service.deleteCallCount, 0);

      await confirmDelete(tester);

      expect(service.deleteCallCount, 1);

      expect(find.byType(AlertDialog), findsNothing);
    });

    // TEST 6: Ketepatan ID jurnal.
    testWidgets('Delete meneruskan Journal ID yang benar', (tester) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.lastDeletedId, sampleJournal.id);

      expect(service.lastDeletedId, 25);

      expect(service.deleteCallCount, 1);
    });

    // TEST 7: Record berhasil dihapus.
    testWidgets('Penghapusan berhasil menghilangkan record jurnal', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      expect(service.journals.length, 1);

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.journals, isEmpty);

      expect(service.journalById, isNull);

      expect(service.deleteCallCount, 1);

      expect(service.saveCallCount, 0);

      expect(service.updateCallCount, 0);
    });

    // TEST 8: Hasil navigasi setelah penghapusan.
    testWidgets('Delete berhasil kembali ke halaman sebelumnya', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(find.byType(JournalDetailScreen), findsNothing);

      expect(find.text('Buka Detail'), findsOneWidget);

      expect(service.navigationResult, isTrue);
    });

    // TEST 9: Affected rows bernilai nol.
    testWidgets('Delete menangani affected rows bernilai nol', (tester) async {
      await openJournalDetail(tester, service);

      service.deleteResult = 0;

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.deleteCallCount, 1);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(
        find.text('Jurnal tidak ditemukan atau gagal dihapus.'),
        findsOneWidget,
      );

      expect(find.text(sampleJournal.title), findsOneWidget);

      expect(service.journals.length, 1);

      expect(service.navigationResult, isNull);
    });

    // TEST 10: Exception saat penghapusan.
    testWidgets('Kegagalan Delete mempertahankan detail jurnal', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      service.shouldFailDelete = true;

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.deleteCallCount, 1);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(find.text('Gagal menghapus jurnal refleksi.'), findsOneWidget);

      expect(find.text(sampleJournal.title), findsOneWidget);

      expect(find.text(sampleJournal.content), findsOneWidget);

      expect(find.text('Coba Lagi'), findsNothing);

      // Detail tidak perlu dimuat ulang setelah Delete gagal.
      expect(service.readByIdCallCount, 1);

      expect(service.journals.length, 1);

      expect(service.navigationResult, isNull);

      final deleteButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Hapus Jurnal'),
      );

      expect(deleteButton.onPressed, isNotNull);
    });

    // TEST 11: Retry setelah kegagalan.
    testWidgets('Pengguna dapat menghapus ulang setelah kegagalan', (
      tester,
    ) async {
      await openJournalDetail(tester, service);

      service.shouldFailDelete = true;

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.deleteCallCount, 1);

      expect(service.journals.length, 1);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      service.shouldFailDelete = false;

      await openDeleteDialog(tester);

      await confirmDelete(tester);

      expect(service.deleteCallCount, 2);

      expect(service.journals, isEmpty);

      expect(service.navigationResult, isTrue);

      expect(find.byType(JournalDetailScreen), findsNothing);
    });

    // TEST 12: Pencegahan operasi ganda.
    testWidgets('Tombol Edit dan Hapus nonaktif selama Delete', (tester) async {
      await openJournalDetail(tester, service);

      service.deleteCompleter = Completer<void>();

      await openDeleteDialog(tester);

      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hapus'),
      );

      await tester.tap(confirmButton);

      await tester.pump();

      // Menyelesaikan animasi penutupan dialog,
      // tanpa menyelesaikan Future penghapusan.
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(AlertDialog), findsNothing);

      expect(service.deleteCallCount, 1);

      final editButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Edit Jurnal'),
      );

      final deleteButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Hapus Jurnal'),
      );

      expect(editButton.onPressed, isNull);

      expect(deleteButton.onPressed, isNull);

      expect(find.text(sampleJournal.title), findsOneWidget);

      expect(service.journals.length, 1);

      expect(service.navigationResult, isNull);

      service.deleteCompleter!.complete();

      await tester.pumpAndSettle();

      expect(service.deleteCallCount, 1);

      expect(service.journals, isEmpty);

      expect(service.navigationResult, isTrue);

      expect(find.byType(JournalDetailScreen), findsNothing);
    });
  });
}
