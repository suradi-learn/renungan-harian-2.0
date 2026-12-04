import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Fake Service yang menyimpan perubahan jurnal dalam memori.
class EditableJournalService extends FakeJournalService {
  EditableJournalService(JournalEntry journal) {
    journalById = journal;
    journals = [journal];
  }

  JournalEntry? updatedJournal;

  bool? navigationResult;

  bool shouldFailUpdate = false;

  Completer<void>? updateCompleter;

  @override
  Future<int> updateJournal(JournalEntry journal) async {
    updateCallCount++;

    if (updateCompleter != null) {
      await updateCompleter!.future;
    }

    if (shouldFailUpdate) {
      throw Exception('Simulasi kegagalan update jurnal');
    }

    updatedJournal = journal;

    journalById = journal;

    journals = [journal];

    return 1;
  }
}

// Membuat aplikasi khusus pengujian mode Edit Jurnal.
Widget createJournalEditApp(
  EditableJournalService service,
  JournalEntry journal,
) {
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
                            JournalViewModel(JournalRepository(service)),

                        child: JournalEditorScreen(journal: journal),
                      );
                    },
                  ),
                );

                // Merekam hasil navigasi dari halaman editor.
                service.navigationResult = result;
              },

              child: const Text('Buka Editor'),
            ),
          );
        },
      ),
    ),
  );
}

// Membuka halaman editor melalui Navigator.
Future<void> openJournalEditor(
  WidgetTester tester,
  EditableJournalService service,
  JournalEntry journal,
) async {
  await tester.pumpWidget(createJournalEditApp(service, journal));

  await tester.tap(find.text('Buka Editor'));

  await tester.pumpAndSettle();
}

// Mengubah judul dan isi jurnal.
Future<void> enterJournalData(
  WidgetTester tester, {
  required String title,
  required String content,
}) async {
  final fields = find.byType(TextFormField);

  await tester.enterText(fields.at(0), title);

  await tester.enterText(fields.at(1), content);

  FocusManager.instance.primaryFocus?.unfocus();

  await tester.pumpAndSettle();
}

// Menekan tombol Simpan Perubahan.
Future<void> tapSaveChanges(WidgetTester tester) async {
  final button = find.text('Simpan Perubahan');

  await tester.ensureVisible(button);

  await tester.tap(button);

  await tester.pumpAndSettle();
}

void main() {
  final sampleJournal = JournalEntry(
    id: 25,
    devotionalId: 708,
    title: 'Refleksi Sebelum Diedit',
    content: 'Isi refleksi sebelum diperbarui.',
    createdAt: DateTime(2026, 11, 30, 9, 0),
    updatedAt: DateTime(2026, 11, 30, 9, 0),
  );

  late EditableJournalService service;

  setUp(() {
    service = EditableJournalService(sampleJournal);
  });

  group('US-05 Journal Edit Widget', () {
    // TEST 1: Mode Edit Jurnal.
    testWidgets('Editor menampilkan mode Edit Jurnal', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      expect(find.widgetWithText(AppBar, 'Edit Jurnal'), findsOneWidget);

      expect(find.text('Edit Refleksi Anda'), findsOneWidget);
    });

    // TEST 2: Judul otomatis terisi.
    testWidgets('Judul jurnal sebelumnya otomatis terisi', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      final titleField = tester.widget<TextFormField>(
        find.byType(TextFormField).at(0),
      );

      expect(titleField.controller!.text, sampleJournal.title);
    });

    // TEST 3: Isi refleksi otomatis terisi.
    testWidgets('Isi refleksi sebelumnya otomatis terisi', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      final contentField = tester.widget<TextFormField>(
        find.byType(TextFormField).at(1),
      );

      expect(contentField.controller!.text, sampleJournal.content);
    });

    // TEST 4: Tombol Simpan Perubahan.
    testWidgets('Tombol Simpan Perubahan tersedia', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      expect(find.text('Simpan Perubahan'), findsOneWidget);

      expect(find.text('Simpan Refleksi'), findsNothing);
    });

    // TEST 5: Validasi judul kosong.
    testWidgets('Update ditolak apabila judul kosong', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: '', content: 'Isi refleksi valid.');

      await tapSaveChanges(tester);

      expect(service.updateCallCount, 0);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      final titleField = tester.state<FormFieldState<String>>(
        find.byType(TextFormField).at(0),
      );

      expect(titleField.hasError, isTrue);
    });

    // TEST 6: Validasi isi refleksi kosong.
    testWidgets('Update ditolak apabila isi refleksi kosong', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul valid', content: '');

      await tapSaveChanges(tester);

      expect(service.updateCallCount, 0);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      final contentField = tester.state<FormFieldState<String>>(
        find.byType(TextFormField).at(1),
      );

      expect(contentField.hasError, isTrue);
    });

    // TEST 7: Update berhasil.
    testWidgets('Perubahan jurnal berhasil disimpan', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(
        tester,
        title: 'Judul Baru',
        content: 'Isi refleksi terbaru.',
      );

      await tapSaveChanges(tester);

      expect(service.updateCallCount, 1);

      expect(service.updatedJournal!.title, 'Judul Baru');

      expect(service.updatedJournal!.content, 'Isi refleksi terbaru.');

      expect(service.journalById!.title, 'Judul Baru');

      expect(service.journalById!.content, 'Isi refleksi terbaru.');

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.text('Buka Editor'), findsOneWidget);

      expect(service.navigationResult, isTrue);
    });

    // TEST 8: ID jurnal dipertahankan.
    testWidgets('Update mempertahankan ID jurnal', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      await tapSaveChanges(tester);

      expect(service.updatedJournal!.id, sampleJournal.id);
    });

    // TEST 9: Devotional ID dipertahankan.
    testWidgets('Update mempertahankan devotionalId', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      await tapSaveChanges(tester);

      expect(service.updatedJournal!.devotionalId, sampleJournal.devotionalId);
    });

    // TEST 10: Tanggal pembuatan dipertahankan.
    testWidgets('Update mempertahankan createdAt', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      await tapSaveChanges(tester);

      expect(service.updatedJournal!.createdAt, sampleJournal.createdAt);
    });

    // TEST 11: Tanggal pembaruan berubah.
    testWidgets('Update menghasilkan updatedAt yang baru', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      await tapSaveChanges(tester);

      expect(
        service.updatedJournal!.updatedAt.isAfter(sampleJournal.updatedAt),
        isTrue,
      );
    });

    // TEST 12: Membersihkan spasi berlebih.
    testWidgets('Update membersihkan spasi awal dan akhir', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(
        tester,
        title: '   Judul Baru   ',
        content: '   Isi baru.   ',
      );

      await tapSaveChanges(tester);

      expect(service.updatedJournal!.title, 'Judul Baru');

      expect(service.updatedJournal!.content, 'Isi baru.');
    });

    // TEST 13: Tidak menjalankan operasi Create.
    testWidgets('Mode Edit tidak membuat record jurnal baru', (tester) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      await tapSaveChanges(tester);

      expect(service.updateCallCount, 1);

      expect(service.saveCallCount, 0);

      expect(service.journals.length, 1);

      expect(service.journals.single.id, sampleJournal.id);
    });

    // TEST 14: Kegagalan update.
    testWidgets('Kegagalan update tidak menutup halaman editor', (
      tester,
    ) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      service.shouldFailUpdate = true;

      await tapSaveChanges(tester);

      expect(service.updateCallCount, 1);

      expect(service.navigationResult, isNull);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Gagal memperbarui jurnal refleksi.'), findsOneWidget);

      expect(service.updatedJournal, isNull);

      expect(service.journalById!.title, sampleJournal.title);
    });

    // TEST 15: Penyimpanan ulang setelah kegagalan.
    testWidgets('Pengguna dapat menyimpan ulang setelah kegagalan', (
      tester,
    ) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      service.shouldFailUpdate = true;

      await tapSaveChanges(tester);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      service.shouldFailUpdate = false;

      await tapSaveChanges(tester);

      expect(service.updatedJournal!.title, 'Judul Baru');

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(service.updateCallCount, 2);

      expect(service.navigationResult, isTrue);
    });

    // TEST 16: Loading dan pencegahan operasi ganda.
    testWidgets('Tombol simpan dinonaktifkan selama proses update', (
      tester,
    ) async {
      await openJournalEditor(tester, service, sampleJournal);

      await enterJournalData(tester, title: 'Judul Baru', content: 'Isi baru.');

      service.updateCompleter = Completer<void>();

      final saveFinder = find.text('Simpan Perubahan');

      await tester.ensureVisible(saveFinder);

      await tester.tap(saveFinder);

      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(find.text('Menyimpan...'), findsOneWidget);

      final savingButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Menyimpan...'),
      );

      expect(savingButton.onPressed, isNull);

      final fields = tester.widgetList<TextFormField>(
        find.byType(TextFormField),
      );

      for (final field in fields) {
        expect(field.enabled, isFalse);
      }

      expect(service.updateCallCount, 1);

      service.updateCompleter!.complete();

      await tester.pumpAndSettle();

      expect(service.updateCallCount, 1);

      expect(find.byType(JournalEditorScreen), findsNothing);
    });

    // TEST 17: Perlindungan terhadap jurnal tanpa ID.
    testWidgets('Update ditolak apabila ID jurnal tidak tersedia', (
      tester,
    ) async {
      final journalWithoutId = JournalEntry(
        id: null,
        devotionalId: sampleJournal.devotionalId,
        title: sampleJournal.title,
        content: sampleJournal.content,
        createdAt: sampleJournal.createdAt,
        updatedAt: sampleJournal.updatedAt,
      );

      await openJournalEditor(tester, service, journalWithoutId);

      expect(find.widgetWithText(AppBar, 'Edit Jurnal'), findsOneWidget);

      await enterJournalData(
        tester,
        title: 'Judul Refleksi Valid',
        content: 'Isi refleksi yang valid.',
      );

      await tapSaveChanges(tester);

      // Memastikan pesan kesalahan ditampilkan.
      expect(find.text('ID jurnal tidak tersedia.'), findsOneWidget);

      // Memastikan tidak ada operasi penyimpanan.
      expect(service.updateCallCount, 0);
      expect(service.saveCallCount, 0);
      expect(service.readByIdCallCount, 0);
      expect(service.deleteCallCount, 0);
      expect(service.updatedJournal, isNull);

      // Memastikan data sebelumnya tidak berubah.
      expect(service.journals.length, 1);
      expect(service.journals.single.id, sampleJournal.id);
      expect(service.journals.single.title, sampleJournal.title);
      expect(service.journals.single.content, sampleJournal.content);

      // Memastikan pengguna tetap berada pada editor.
      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(service.navigationResult, isNull);

      // Memastikan ViewModel belum menjalankan operasi CRUD.
      final editorContext = tester.element(find.byType(JournalEditorScreen));

      final viewModel = editorContext.read<JournalViewModel>();

      expect(viewModel.state, JournalState.initial);
      expect(viewModel.isBusy, isFalse);
      expect(viewModel.errorMessage, isNull);

      // Memastikan tidak ada exception dari Flutter.
      expect(tester.takeException(), isNull);
    });
  });
}
