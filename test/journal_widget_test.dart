import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;
import 'journal_viewmodel_test.dart' show DelayedJournalService;

// Membuat aplikasi khusus untuk pengujian JournalEditorScreen.
Widget createTestApp(FakeJournalService service, {int? devotionalId = 708}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) {
                      return ChangeNotifierProvider(
                        create: (_) =>
                            JournalViewModel(JournalRepository(service)),
                        child: JournalEditorScreen(devotionalId: devotionalId),
                      );
                    },
                  ),
                );
              },
              child: const Text('Buka Jurnal'),
            ),
          );
        },
      ),
    ),
  );
}

// Membuka halaman editor jurnal.
Future<void> openJournalEditor(
  WidgetTester tester,
  FakeJournalService service, {
  int? devotionalId = 708,
}) async {
  await tester.pumpWidget(createTestApp(service, devotionalId: devotionalId));

  await tester.tap(find.text('Buka Jurnal'));

  await tester.pumpAndSettle();
}

// Mengisi form jurnal.
Future<void> fillJournalForm(
  WidgetTester tester, {
  String title = 'Refleksi Pengujian',
  String content = 'Saya belajar untuk bertumbuh dalam iman.',
}) async {
  final fields = find.byType(TextFormField);

  await tester.enterText(fields.at(0), title);

  await tester.enterText(fields.at(1), content);

  await tester.pump();
}

// Menekan tombol Simpan Refleksi.
Future<void> tapSaveButton(WidgetTester tester) async {
  final button = find.widgetWithText(ElevatedButton, 'Simpan Refleksi');

  await tester.ensureVisible(button);

  await tester.tap(button);

  await tester.pump();
}

void main() {
  group('US-04 JournalEditor Widget', () {
    // TEST 1: Tampilan halaman editor.
    testWidgets('Halaman Jurnal Refleksi berhasil ditampilkan', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Jurnal Refleksi'), findsOneWidget);

      expect(find.text('Tuliskan Refleksi Anda'), findsOneWidget);

      expect(
        find.text(
          'Catat hal-hal yang Anda pelajari '
          'dan renungkan hari ini.',
        ),
        findsOneWidget,
      );
    });

    // TEST 2: Form input.
    testWidgets('Form judul dan isi refleksi tersedia', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      expect(find.byType(TextFormField), findsNWidgets(2));

      expect(find.text('Judul Refleksi'), findsOneWidget);

      expect(find.text('Isi Refleksi'), findsOneWidget);
    });

    // TEST 3: Tombol penyimpanan.
    testWidgets('Tombol Simpan Refleksi tersedia dan aktif', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      final finder = find.widgetWithText(ElevatedButton, 'Simpan Refleksi');

      expect(finder, findsOneWidget);

      final button = tester.widget<ElevatedButton>(finder);

      expect(button.onPressed, isNotNull);
    });

    // TEST 4: Seluruh form kosong.
    testWidgets('Validasi ketika seluruh form kosong', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      await tapSaveButton(tester);

      expect(find.text('Judul refleksi wajib diisi.'), findsOneWidget);

      expect(find.text('Isi refleksi wajib diisi.'), findsOneWidget);

      expect(service.saveCallCount, 0);
    });

    // TEST 5: Judul kosong.
    testWidgets('Validasi ketika judul kosong', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(
        tester,
        title: '   ',
        content: 'Isi refleksi pengujian.',
      );

      await tapSaveButton(tester);

      expect(find.text('Judul refleksi wajib diisi.'), findsOneWidget);

      expect(find.text('Isi refleksi wajib diisi.'), findsNothing);

      expect(service.saveCallCount, 0);
    });

    // TEST 6: Isi refleksi kosong.
    testWidgets('Validasi ketika isi refleksi kosong', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(
        tester,
        title: 'Refleksi Pengujian',
        content: '   ',
      );

      await tapSaveButton(tester);

      expect(find.text('Isi refleksi wajib diisi.'), findsOneWidget);

      expect(find.text('Judul refleksi wajib diisi.'), findsNothing);

      expect(service.saveCallCount, 0);
    });

    // TEST 7: Input valid.
    testWidgets('Input valid diteruskan kepada Service', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(
        tester,
        title: '  Refleksi Baru  ',
        content: '  Isi refleksi baru.  ',
      );

      await tapSaveButton(tester);

      await tester.pumpAndSettle();

      expect(service.saveCallCount, 1);

      expect(service.lastSavedJournal!.title, 'Refleksi Baru');

      expect(service.lastSavedJournal!.content, 'Isi refleksi baru.');
    });

    // TEST 8: Hubungan jurnal dengan renungan.
    testWidgets('devotionalId diteruskan dengan benar', (tester) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service, devotionalId: 999);

      await fillJournalForm(tester);

      await tapSaveButton(tester);

      await tester.pumpAndSettle();

      expect(service.saveCallCount, 1);

      expect(service.lastSavedJournal!.devotionalId, 999);
    });

    // TEST 9: Consumer menampilkan saving state.
    testWidgets('Consumer menampilkan indikator penyimpanan', (tester) async {
      final service = DelayedJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(tester);

      await tapSaveButton(tester);

      expect(find.text('Menyimpan...'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(service.saveCallCount, 1);

      service.saveCompleter.complete(1);

      await tester.pumpAndSettle();
    });

    // TEST 10: Form dan tombol dinonaktifkan.
    testWidgets('Form dan tombol dinonaktifkan selama penyimpanan', (
      tester,
    ) async {
      final service = DelayedJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(tester);

      await tapSaveButton(tester);

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Menyimpan...'),
      );

      expect(button.onPressed, isNull);

      final fields = tester.widgetList<TextFormField>(
        find.byType(TextFormField),
      );

      for (final field in fields) {
        expect(field.enabled, isFalse);
      }

      expect(service.saveCallCount, 1);

      service.saveCompleter.complete(1);

      await tester.pumpAndSettle();
    });

    // TEST 11: Penyimpanan berhasil.
    testWidgets('Penyimpanan berhasil dan kembali ke halaman sebelumnya', (
      tester,
    ) async {
      final service = FakeJournalService();

      await openJournalEditor(tester, service);

      await fillJournalForm(tester);

      await tapSaveButton(tester);

      await tester.pumpAndSettle();

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.text('Buka Jurnal'), findsOneWidget);

      expect(find.text('Jurnal refleksi berhasil disimpan.'), findsOneWidget);

      expect(service.saveCallCount, 1);
    });

    // TEST 12: Penyimpanan gagal.
    testWidgets('Penyimpanan gagal dan mempertahankan input', (tester) async {
      final service = FakeJournalService();

      service.shouldFail = true;

      await openJournalEditor(tester, service);

      await fillJournalForm(
        tester,
        title: 'Refleksi Pengujian',
        content: 'Isi refleksi pengujian.',
      );

      await tapSaveButton(tester);

      await tester.pumpAndSettle();

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Gagal menyimpan jurnal refleksi.'), findsOneWidget);

      final fields = find.byType(TextFormField);

      final titleField = tester.widget<TextFormField>(fields.at(0));

      final contentField = tester.widget<TextFormField>(fields.at(1));

      expect(titleField.controller!.text, 'Refleksi Pengujian');

      expect(contentField.controller!.text, 'Isi refleksi pengujian.');

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Simpan Refleksi'),
      );

      expect(button.onPressed, isNotNull);

      expect(service.saveCallCount, 1);
    });
  });
}
