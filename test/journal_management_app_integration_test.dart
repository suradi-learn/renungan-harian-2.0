import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'package:renungan_harian_flutter/repositories/journal_repository.dart';

import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_list_screen.dart';

import 'package:renungan_harian_flutter/services/journal_service.dart';

import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';

import 'package:renungan_harian_flutter/screens/journal/journal_detail_screen.dart';

import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';

// Menjalankan AppRoot aplikasi sebenarnya.
Future<void> openApplication(
  WidgetTester tester,
  JournalService service,
) async {
  await tester.pumpWidget(AppRoot(journalService: service));

  await tester.pumpAndSettle();
}

// Mengambil context Dashboard.
BuildContext getDashboardContext(WidgetTester tester) {
  return tester.element(find.byType(DashboardScreen));
}

// Mengambil context halaman daftar jurnal.
BuildContext getJournalListContext(WidgetTester tester) {
  return tester.element(find.byType(JournalListScreen));
}

// Menunggu operasi asynchronous SQLite selesai.
Future<void> waitForJournalList(WidgetTester tester) async {
  for (int attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));

    final finder = find.byType(JournalListScreen);

    if (finder.evaluate().isNotEmpty) {
      final context = tester.element(finder);

      final viewModel = context.read<JournalViewModel>();

      if (viewModel.state != JournalState.initial && !viewModel.isBusy) {
        await tester.pumpAndSettle();

        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  fail('Operasi SQLite pada daftar jurnal tidak selesai.');
}

// Membuka daftar jurnal melalui Bottom Navigation.
Future<void> openJournalList(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.tap(find.text('Jurnal'));

    await waitForJournalList(tester);
  });

  await tester.pumpAndSettle();
}

// Membuka editor jurnal melalui FAB.
Future<void> openCreateEditor(WidgetTester tester) async {
  final finder = find.text('Tulis Refleksi');

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.tap(finder);

  await tester.pumpAndSettle();

  expect(find.byType(JournalEditorScreen), findsOneWidget);
}

// Mengisi form jurnal.
Future<void> enterJournalData(
  WidgetTester tester, {
  required String title,
  required String content,
}) async {
  final fields = find.byType(TextFormField);

  expect(fields, findsNWidgets(2));

  await tester.enterText(fields.at(0), title);

  await tester.enterText(fields.at(1), content);

  FocusManager.instance.primaryFocus?.unfocus();

  await tester.pumpAndSettle();
}

// Menunggu halaman dan kondisi pengujian yang diharapkan.
Future<void> waitForCondition(
  WidgetTester tester,
  bool Function() condition, {
  required String failureMessage,
}) async {
  for (int attempt = 0; attempt < 200; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));

    if (condition()) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  fail(failureMessage);
}

// Menyimpan jurnal melalui UI dan menunggu refresh daftar.
Future<void> saveNewJournal(
  WidgetTester tester, {
  required String title,
}) async {
  final finder = find.text('Simpan Refleksi');

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.runAsync(() async {
    await tester.tap(finder);

    await waitForCondition(tester, () {
      final listFinder = find.byType(JournalListScreen);

      if (listFinder.evaluate().isEmpty ||
          find.byType(JournalEditorScreen).evaluate().isNotEmpty) {
        return false;
      }

      final context = tester.element(listFinder);

      final viewModel = context.read<JournalViewModel>();

      return viewModel.state == JournalState.success &&
          viewModel.journals.any((journal) => journal.title == title);
    }, failureMessage: 'Create jurnal atau refresh daftar tidak selesai.');
  });

  await tester.pumpAndSettle();
}

// Membuka detail jurnal dan menunggu pembacaan SQLite.
Future<void> openJournalDetail(WidgetTester tester, String title) async {
  final finder = find.text(title);

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.runAsync(() async {
    await tester.tap(finder);

    await waitForCondition(tester, () {
      final detailFinder = find.byType(JournalDetailScreen);

      if (detailFinder.evaluate().isEmpty) {
        return false;
      }

      final context = tester.element(detailFinder);

      final viewModel = context.read<JournalViewModel>();

      return viewModel.state == JournalState.success &&
          viewModel.selectedJournal?.title == title;
    }, failureMessage: 'Pembacaan detail jurnal dari SQLite tidak selesai.');
  });

  await tester.pumpAndSettle();
}

// Membuat data awal jurnal untuk pengujian.
Future<int> seedJournal(
  WidgetTester tester,
  JournalService service, {
  required String title,
  required String content,
  int? devotionalId = 708,
  DateTime? createdAt,
}) async {
  final timestamp = createdAt ?? DateTime(2026, 12, 1, 9, 0);

  final id = await tester.runAsync(() async {
    return service.saveJournal(
      JournalEntry(
        devotionalId: devotionalId,
        title: title,
        content: content,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    );
  });

  expect(id, isNotNull);
  expect(id!, greaterThan(0));

  return id;
}

// Membuka editor dalam mode Update.
Future<void> openEditEditor(WidgetTester tester) async {
  final finder = find.text('Edit Jurnal');

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.tap(finder);

  await tester.pumpAndSettle();

  expect(find.byType(JournalEditorScreen), findsOneWidget);
}

// Menyimpan perubahan jurnal dan menunggu refresh detail.
Future<void> saveJournalChanges(
  WidgetTester tester, {
  required String title,
  required String content,
}) async {
  final finder = find.text('Simpan Perubahan');

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.runAsync(() async {
    await tester.tap(finder);

    await waitForCondition(tester, () {
      final detailFinder = find.byType(JournalDetailScreen);

      if (detailFinder.evaluate().isEmpty ||
          find.byType(JournalEditorScreen).evaluate().isNotEmpty) {
        return false;
      }

      final context = tester.element(detailFinder);

      final viewModel = context.read<JournalViewModel>();

      return viewModel.state == JournalState.success &&
          viewModel.selectedJournal?.title == title &&
          viewModel.selectedJournal?.content == content;
    }, failureMessage: 'Update jurnal atau refresh detail tidak selesai.');
  });

  await tester.pumpAndSettle();
}

// Kembali dari halaman detail dan menunggu refresh daftar.
Future<void> returnToJournalList(
  WidgetTester tester, {
  required String expectedTitle,
}) async {
  await tester.runAsync(() async {
    await tester.tap(find.byType(BackButton));

    await waitForCondition(tester, () {
      final listFinder = find.byType(JournalListScreen);

      if (listFinder.evaluate().isEmpty ||
          find.byType(JournalDetailScreen).evaluate().isNotEmpty) {
        return false;
      }

      final context = tester.element(listFinder);

      final viewModel = context.read<JournalViewModel>();

      return viewModel.state == JournalState.success &&
          viewModel.journals.any((journal) => journal.title == expectedTitle);
    }, failureMessage: 'Refresh daftar jurnal setelah Update tidak selesai.');
  });

  await tester.pumpAndSettle();
}

// Menghapus jurnal melalui dialog konfirmasi.
Future<void> deleteJournalThroughUI(
  WidgetTester tester, {
  required int deletedId,
  required int expectedCount,
}) async {
  final deleteButton = find.text('Hapus Jurnal');

  expect(deleteButton, findsOneWidget);

  await tester.ensureVisible(deleteButton);

  await tester.tap(deleteButton);

  await tester.pumpAndSettle();

  expect(find.byType(AlertDialog), findsOneWidget);

  expect(find.text('Hapus Jurnal?'), findsOneWidget);

  final confirmButton = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Hapus'),
  );

  expect(confirmButton, findsOneWidget);

  await tester.runAsync(() async {
    await tester.tap(confirmButton);

    await waitForCondition(tester, () {
      final listFinder = find.byType(JournalListScreen);

      if (listFinder.evaluate().isEmpty ||
          find.byType(JournalDetailScreen).evaluate().isNotEmpty ||
          find.byType(AlertDialog).evaluate().isNotEmpty) {
        return false;
      }

      final context = tester.element(listFinder);

      final viewModel = context.read<JournalViewModel>();

      final expectedState = expectedCount == 0
          ? JournalState.empty
          : JournalState.success;

      return viewModel.state == expectedState &&
          viewModel.journals.length == expectedCount &&
          viewModel.journals.every((journal) => journal.id != deletedId);
    }, failureMessage: 'Delete jurnal atau refresh daftar tidak selesai.');
  });

  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  late String databasePath;

  late JournalService service;

  // Inisialisasi SQLite FFI.
  setUpAll(() {
    sqfliteFfiInit();

    databaseFactory = databaseFactoryFfi;
  });

  // Membuat database terisolasi sebelum setiap test.
  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'us05_app_integration_',
    );

    databasePath = p.join(tempDirectory.path, 'journal_test.db');

    service = JournalService(databasePath: databasePath);
  });

  // Membersihkan database setelah setiap test.
  tearDown(() async {
    await service.closeDatabase();

    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('US-05 Journal Management App Integration', () {
    // TEST 1: Dependency Injection.
    testWidgets('AppRoot menerima JournalService khusus pengujian', (
      tester,
    ) async {
      await openApplication(tester, service);

      expect(find.byType(AppRoot), findsOneWidget);

      expect(find.byType(DashboardScreen), findsOneWidget);

      final context = getDashboardContext(tester);

      final providedService = context.read<JournalService>();

      expect(providedService, same(service));

      expect(context.read<JournalRepository>(), isA<JournalRepository>());

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 2: Database isolation.
    testWidgets('JournalService menggunakan database SQLite sementara', (
      tester,
    ) async {
      await openApplication(tester, service);

      final context = getDashboardContext(tester);

      final providedService = context.read<JournalService>();

      expect(providedService.databasePath, databasePath);

      await tester.runAsync(() async {
        final db = await providedService.database;

        expect(db.isOpen, isTrue);

        expect(p.normalize(db.path), p.normalize(databasePath));

        expect(p.isWithin(tempDirectory.path, db.path), isTrue);

        expect(await File(databasePath).exists(), isTrue);

        final journals = await providedService.getJournals();

        expect(journals, isEmpty);
      });

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 3: Named Route aktual.
    testWidgets('Bottom Navigation membuka named route jurnal aktual', (
      tester,
    ) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      final context = getJournalListContext(tester);

      expect(ModalRoute.of(context)?.settings.name, '/jurnal');

      expect(context.read<JournalService>(), same(service));

      expect(context.read<JournalViewModel>(), isA<JournalViewModel>());

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 4: Empty state dari database aktual.
    testWidgets('Database SQLite kosong menampilkan empty state jurnal', (
      tester,
    ) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      final context = getJournalListContext(tester);

      final viewModel = context.read<JournalViewModel>();

      expect(viewModel.state, JournalState.empty);

      expect(viewModel.journals, isEmpty);

      expect(viewModel.errorMessage, isNull);

      expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

      expect(
        find.text('Mulailah menuliskan refleksi pribadi Anda.'),
        findsOneWidget,
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 5: Named Route Create aktual.
    testWidgets('FAB membuka named route editor aktual', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openCreateEditor(tester);

      final context = tester.element(find.byType(JournalEditorScreen));

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(ModalRoute.of(context)?.settings.name, '/tulis-refleksi');

      expect(editor.journal, isNull);

      expect(editor.devotionalId, isNull);

      expect(context.read<JournalService>(), same(service));

      expect(context.read<JournalViewModel>().state, JournalState.initial);

      expect(find.text('Tuliskan Refleksi Anda'), findsOneWidget);

      expect(find.text('Simpan Refleksi'), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 6: Create melalui UI dan SQLite aktual.
    testWidgets('Create melalui UI menyimpan jurnal ke SQLite', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openCreateEditor(tester);

      await enterJournalData(
        tester,
        title: 'Refleksi Integrasi SQLite',
        content: 'Isi refleksi yang disimpan melalui UI.',
      );

      await saveNewJournal(tester, title: 'Refleksi Integrasi SQLite');

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Refleksi Integrasi SQLite'), findsOneWidget);

      expect(find.text('Belum ada jurnal refleksi.'), findsNothing);

      // Memverifikasi data langsung dari SQLite.
      await tester.runAsync(() async {
        final journals = await service.getJournals();

        expect(journals, hasLength(1));

        final journal = journals.single;

        expect(journal.id, isNotNull);

        expect(journal.id!, greaterThan(0));

        expect(journal.devotionalId, isNull);

        expect(journal.title, 'Refleksi Integrasi SQLite');

        expect(journal.content, 'Isi refleksi yang disimpan melalui UI.');

        expect(journal.createdAt, journal.updatedAt);
      });

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 7: Read All dari SQLite aktual.
    testWidgets('Daftar jurnal membaca SQLite dengan urutan terbaru', (
      tester,
    ) async {
      final olderJournal = JournalEntry(
        devotionalId: 708,
        title: 'Refleksi Lama',
        content: 'Isi refleksi lama.',
        createdAt: DateTime(2026, 12, 1, 9, 0),
        updatedAt: DateTime(2026, 12, 1, 9, 0),
      );

      final newerJournal = JournalEntry(
        devotionalId: 709,
        title: 'Refleksi Terbaru',
        content: 'Isi refleksi terbaru.',
        createdAt: DateTime(2026, 12, 3, 9, 0),
        updatedAt: DateTime(2026, 12, 3, 9, 0),
      );

      // Menyiapkan data awal langsung melalui JournalService.
      await tester.runAsync(() async {
        await service.saveJournal(newerJournal);

        await service.saveJournal(olderJournal);
      });

      await openApplication(tester, service);

      await openJournalList(tester);

      final context = getJournalListContext(tester);

      final viewModel = context.read<JournalViewModel>();

      expect(viewModel.state, JournalState.success);

      expect(viewModel.journals, hasLength(2));

      expect(viewModel.journals.first.title, newerJournal.title);

      expect(viewModel.journals.last.title, olderJournal.title);

      expect(find.text(newerJournal.title), findsOneWidget);

      expect(find.text(olderJournal.title), findsOneWidget);

      expect(find.text(newerJournal.content), findsOneWidget);

      expect(find.text(olderJournal.content), findsOneWidget);

      final newerPosition = tester.getTopLeft(find.text(newerJournal.title));

      final olderPosition = tester.getTopLeft(find.text(olderJournal.title));

      expect(newerPosition.dy, lessThan(olderPosition.dy));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 8: Read By ID dari SQLite aktual.
    testWidgets('Detail jurnal membaca record SQLite berdasarkan ID', (
      tester,
    ) async {
      final firstJournal = JournalEntry(
        devotionalId: 708,
        title: 'Refleksi Pertama SQLite',
        content: 'Isi refleksi pertama.',
        createdAt: DateTime(2026, 12, 1, 9, 0),
        updatedAt: DateTime(2026, 12, 1, 9, 0),
      );

      final secondJournal = JournalEntry(
        devotionalId: 709,
        title: 'Refleksi Kedua SQLite',
        content: 'Isi refleksi kedua.',
        createdAt: DateTime(2026, 12, 2, 9, 0),
        updatedAt: DateTime(2026, 12, 2, 9, 0),
      );

      late int secondJournalId;

      await tester.runAsync(() async {
        await service.saveJournal(firstJournal);

        secondJournalId = await service.saveJournal(secondJournal);
      });

      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, secondJournal.title);

      final context = tester.element(find.byType(JournalDetailScreen));

      final detail = tester.widget<JournalDetailScreen>(
        find.byType(JournalDetailScreen),
      );

      final viewModel = context.read<JournalViewModel>();

      expect(ModalRoute.of(context)?.settings.name, '/detail-jurnal');

      expect(ModalRoute.of(context)?.settings.arguments, secondJournalId);

      expect(detail.journalId, secondJournalId);

      expect(viewModel.state, JournalState.success);

      expect(viewModel.selectedJournal?.id, secondJournalId);

      expect(viewModel.selectedJournal?.devotionalId, 709);

      expect(find.text(secondJournal.title), findsOneWidget);

      expect(find.text(secondJournal.content), findsOneWidget);

      expect(find.text(firstJournal.title), findsNothing);

      expect(find.text(firstJournal.content), findsNothing);

      expect(context.read<JournalService>(), same(service));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 9: Named Route Edit aktual.
    testWidgets('Named route Edit menerima JournalEntry dari SQLite', (
      tester,
    ) async {
      final journalId = await seedJournal(
        tester,
        service,
        title: 'Refleksi Sebelum Edit',
        content: 'Isi refleksi sebelum diedit.',
        devotionalId: 708,
      );

      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, 'Refleksi Sebelum Edit');

      await openEditEditor(tester);

      final context = tester.element(find.byType(JournalEditorScreen));

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      final arguments = ModalRoute.of(context)?.settings.arguments;

      expect(ModalRoute.of(context)?.settings.name, '/edit-jurnal');

      expect(arguments, isA<JournalEntry>());

      final journal = arguments as JournalEntry;

      expect(journal.id, journalId);

      expect(journal.devotionalId, 708);

      expect(journal.title, 'Refleksi Sebelum Edit');

      expect(journal.content, 'Isi refleksi sebelum diedit.');

      expect(editor.journal, same(journal));

      expect(context.read<JournalService>(), same(service));

      expect(context.read<JournalViewModel>().state, JournalState.initial);

      expect(find.text('Edit Refleksi Anda'), findsOneWidget);

      expect(find.text('Simpan Perubahan'), findsOneWidget);

      final fields = find.byType(TextFormField);

      expect(fields, findsNWidgets(2));

      final titleField = tester.widget<TextFormField>(fields.at(0));

      final contentField = tester.widget<TextFormField>(fields.at(1));

      expect(titleField.controller?.text, journal.title);

      expect(contentField.controller?.text, journal.content);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    // TEST 10: Update melalui UI dan SQLite aktual.
    testWidgets(
      'Update melalui UI memperbarui SQLite dan mempertahankan identitas jurnal',
      (tester) async {
        final originalDate = DateTime(2020, 1, 1, 9, 0);

        final journalId = await seedJournal(
          tester,
          service,
          title: 'Refleksi Awal SQLite',
          content: 'Isi refleksi awal.',
          devotionalId: 708,
          createdAt: originalDate,
        );

        await openApplication(tester, service);

        await openJournalList(tester);

        await openJournalDetail(tester, 'Refleksi Awal SQLite');

        await openEditEditor(tester);

        await enterJournalData(
          tester,
          title: 'Refleksi Diperbarui SQLite',
          content: 'Isi refleksi setelah diperbarui.',
        );

        await saveJournalChanges(
          tester,
          title: 'Refleksi Diperbarui SQLite',
          content: 'Isi refleksi setelah diperbarui.',
        );

        expect(find.byType(JournalEditorScreen), findsNothing);

        expect(find.byType(JournalDetailScreen), findsOneWidget);

        expect(find.text('Refleksi Diperbarui SQLite'), findsOneWidget);

        expect(find.text('Isi refleksi setelah diperbarui.'), findsOneWidget);

        expect(find.text('Refleksi Awal SQLite'), findsNothing);

        // Memverifikasi hasil Update langsung dari SQLite.
        await tester.runAsync(() async {
          final journals = await service.getJournals();

          expect(journals, hasLength(1));

          final journal = await service.getJournalById(journalId);

          expect(journal, isNotNull);

          expect(journal!.id, journalId);

          expect(journal.devotionalId, 708);

          expect(journal.title, 'Refleksi Diperbarui SQLite');

          expect(journal.content, 'Isi refleksi setelah diperbarui.');

          expect(journal.createdAt, originalDate);

          expect(journal.updatedAt.isAfter(originalDate), isTrue);
        });

        // Memastikan daftar jurnal juga diperbarui.
        await returnToJournalList(
          tester,
          expectedTitle: 'Refleksi Diperbarui SQLite',
        );

        expect(find.byType(JournalListScreen), findsOneWidget);

        expect(find.text('Refleksi Diperbarui SQLite'), findsOneWidget);

        expect(find.text('Isi refleksi setelah diperbarui.'), findsOneWidget);

        expect(find.text('Refleksi Awal SQLite'), findsNothing);

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    // TEST 11: Delete melalui UI dan SQLite aktual.
    testWidgets(
      'Delete melalui UI hanya menghapus record SQLite yang dipilih',
      (tester) async {
        final deletedId = await seedJournal(
          tester,
          service,
          title: 'Refleksi Akan Dihapus',
          content: 'Isi jurnal yang akan dihapus.',
          devotionalId: 708,
          createdAt: DateTime(2026, 12, 1, 9, 0),
        );

        final retainedId = await seedJournal(
          tester,
          service,
          title: 'Refleksi Dipertahankan',
          content: 'Isi jurnal yang tidak boleh terhapus.',
          devotionalId: 709,
          createdAt: DateTime(2026, 12, 2, 9, 0),
        );

        await openApplication(tester, service);

        await openJournalList(tester);

        await openJournalDetail(tester, 'Refleksi Akan Dihapus');

        await deleteJournalThroughUI(
          tester,
          deletedId: deletedId,
          expectedCount: 1,
        );

        expect(find.byType(JournalDetailScreen), findsNothing);

        expect(find.byType(JournalListScreen), findsOneWidget);

        expect(find.text('Refleksi Akan Dihapus'), findsNothing);

        expect(find.text('Refleksi Dipertahankan'), findsOneWidget);

        expect(
          find.text('Isi jurnal yang tidak boleh terhapus.'),
          findsOneWidget,
        );

        // Memverifikasi penghapusan langsung dari SQLite.
        await tester.runAsync(() async {
          final deletedJournal = await service.getJournalById(deletedId);

          final retainedJournal = await service.getJournalById(retainedId);

          final journals = await service.getJournals();

          expect(deletedJournal, isNull);

          expect(retainedJournal, isNotNull);

          expect(journals, hasLength(1));

          expect(retainedJournal!.id, retainedId);

          expect(retainedJournal.devotionalId, 709);

          expect(retainedJournal.title, 'Refleksi Dipertahankan');

          expect(
            retainedJournal.content,
            'Isi jurnal yang tidak boleh terhapus.',
          );

          expect(retainedJournal.createdAt, DateTime(2026, 12, 2, 9, 0));

          expect(retainedJournal.updatedAt, DateTime(2026, 12, 2, 9, 0));
        });

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    // TEST 12: Delete jurnal terakhir dari SQLite.
    testWidgets(
      'Delete jurnal terakhir mengosongkan SQLite dan menampilkan empty state',
      (tester) async {
        final journalId = await seedJournal(
          tester,
          service,
          title: 'Refleksi Terakhir',
          content: 'Isi jurnal terakhir.',
        );

        await openApplication(tester, service);

        await openJournalList(tester);

        await openJournalDetail(tester, 'Refleksi Terakhir');

        await deleteJournalThroughUI(
          tester,
          deletedId: journalId,
          expectedCount: 0,
        );

        final context = getJournalListContext(tester);

        final viewModel = context.read<JournalViewModel>();

        expect(viewModel.state, JournalState.empty);

        expect(viewModel.journals, isEmpty);

        expect(viewModel.errorMessage, isNull);

        expect(find.byType(JournalDetailScreen), findsNothing);

        expect(find.text('Refleksi Terakhir'), findsNothing);

        expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

        expect(
          find.text('Mulailah menuliskan refleksi pribadi Anda.'),
          findsOneWidget,
        );

        expect(find.byType(FloatingActionButton), findsOneWidget);

        expect(find.text('Tulis Refleksi'), findsOneWidget);

        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Memastikan tabel journals benar-benar kosong.
        await tester.runAsync(() async {
          final journals = await service.getJournals();

          expect(journals, isEmpty);

          expect(await service.getJournalById(journalId), isNull);

          final db = await service.database;

          final result = await db.rawQuery(
            'SELECT COUNT(*) AS total FROM journals',
          );

          expect(result.single['total'], 0);
        });

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    // TEST 13: Shared application-level dependencies.
    testWidgets(
      'Seluruh halaman jurnal menggunakan Service dan Repository yang sama',
      (tester) async {
        await seedJournal(
          tester,
          service,
          title: 'Refleksi Shared Dependency',
          content: 'Pengujian dependency tingkat aplikasi.',
        );

        await openApplication(tester, service);

        final dashboardContext = getDashboardContext(tester);

        final originalService = dashboardContext.read<JournalService>();

        final originalRepository = dashboardContext.read<JournalRepository>();

        expect(originalService, same(service));

        // Halaman daftar jurnal.
        await openJournalList(tester);

        final listContext = getJournalListContext(tester);

        expect(listContext.read<JournalService>(), same(originalService));

        expect(listContext.read<JournalRepository>(), same(originalRepository));

        // Halaman Create.
        await openCreateEditor(tester);

        final createContext = tester.element(find.byType(JournalEditorScreen));

        expect(createContext.read<JournalService>(), same(originalService));

        expect(
          createContext.read<JournalRepository>(),
          same(originalRepository),
        );

        // Kembali ke daftar tanpa menyimpan.
        await tester.tap(find.byType(BackButton));

        await tester.pumpAndSettle();

        // Halaman Detail.
        await openJournalDetail(tester, 'Refleksi Shared Dependency');

        final detailContext = tester.element(find.byType(JournalDetailScreen));

        expect(detailContext.read<JournalService>(), same(originalService));

        expect(
          detailContext.read<JournalRepository>(),
          same(originalRepository),
        );

        // Halaman Edit.
        await openEditEditor(tester);

        final editContext = tester.element(find.byType(JournalEditorScreen));

        expect(editContext.read<JournalService>(), same(originalService));

        expect(editContext.read<JournalRepository>(), same(originalRepository));

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    // TEST 14: Independent route-level ViewModel.
    testWidgets(
      'Setiap halaman jurnal memiliki ViewModel dan state independen',
      (tester) async {
        final journalId = await seedJournal(
          tester,
          service,
          title: 'Refleksi Independent ViewModel',
          content: 'Pengujian pemisahan state ViewModel.',
        );

        await openApplication(tester, service);

        await openJournalList(tester);

        final listViewModel = getJournalListContext(tester)
            .read<JournalViewModel>();

        expect(listViewModel.state, JournalState.success);

        expect(listViewModel.journals, hasLength(1));

        expect(listViewModel.selectedJournal, isNull);

        // ViewModel halaman Create.
        await openCreateEditor(tester);

        final createViewModel = tester
            .element(find.byType(JournalEditorScreen))
            .read<JournalViewModel>();

        expect(createViewModel, isNot(same(listViewModel)));

        expect(createViewModel.state, JournalState.initial);

        expect(createViewModel.journals, isEmpty);

        expect(createViewModel.selectedJournal, isNull);

        await tester.tap(find.byType(BackButton));

        await tester.pumpAndSettle();

        // ViewModel halaman Detail.
        await openJournalDetail(tester, 'Refleksi Independent ViewModel');

        final detailViewModel = tester
            .element(find.byType(JournalDetailScreen))
            .read<JournalViewModel>();

        expect(detailViewModel, isNot(same(listViewModel)));

        expect(detailViewModel, isNot(same(createViewModel)));

        expect(detailViewModel.state, JournalState.success);

        expect(detailViewModel.selectedJournal?.id, journalId);

        // ViewModel halaman Edit.
        await openEditEditor(tester);

        final editViewModel = tester
            .element(find.byType(JournalEditorScreen))
            .read<JournalViewModel>();

        expect(editViewModel, isNot(same(listViewModel)));

        expect(editViewModel, isNot(same(createViewModel)));

        expect(editViewModel, isNot(same(detailViewModel)));

        expect(editViewModel.state, JournalState.initial);

        expect(editViewModel.journals, isEmpty);

        expect(editViewModel.selectedJournal, isNull);

        expect(editViewModel.errorMessage, isNull);

        // State daftar dan detail tidak tercampur.
        expect(listViewModel.state, JournalState.success);

        expect(listViewModel.journals, hasLength(1));

        expect(listViewModel.selectedJournal, isNull);

        expect(detailViewModel.selectedJournal?.id, journalId);

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    // TEST 15: ViewModel disposal dan recreation.
    testWidgets('ViewModel di-dispose ketika route ditutup dan dibuat ulang', (
      tester,
    ) async {
      await seedJournal(
        tester,
        service,
        title: 'Refleksi Lifecycle',
        content: 'Pengujian lifecycle JournalViewModel.',
      );

      await openApplication(tester, service);

      await openJournalList(tester);

      final firstListViewModel = getJournalListContext(tester)
          .read<JournalViewModel>();

      // Membuka Create Editor.
      await openCreateEditor(tester);

      final firstCreateViewModel = tester
          .element(find.byType(JournalEditorScreen))
          .read<JournalViewModel>();

      // Menutup Create Editor.
      await tester.tap(find.byType(BackButton));

      await tester.pumpAndSettle();

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(() => firstCreateViewModel.addListener(() {}), throwsFlutterError);

      // Membuka kembali Create Editor.
      await openCreateEditor(tester);

      final secondCreateViewModel = tester
          .element(find.byType(JournalEditorScreen))
          .read<JournalViewModel>();

      expect(secondCreateViewModel, isNot(same(firstCreateViewModel)));

      expect(secondCreateViewModel.state, JournalState.initial);

      await tester.tap(find.byType(BackButton));

      await tester.pumpAndSettle();

      expect(
        () => secondCreateViewModel.addListener(() {}),
        throwsFlutterError,
      );

      // Membuka Detail.
      await openJournalDetail(tester, 'Refleksi Lifecycle');

      final firstDetailViewModel = tester
          .element(find.byType(JournalDetailScreen))
          .read<JournalViewModel>();

      // Membuka Edit Editor.
      await openEditEditor(tester);

      final editViewModel = tester
          .element(find.byType(JournalEditorScreen))
          .read<JournalViewModel>();

      // Menutup Edit Editor tanpa perubahan.
      await tester.tap(find.byType(BackButton));

      await tester.pumpAndSettle();

      expect(() => editViewModel.addListener(() {}), throwsFlutterError);

      // Menutup Detail dan menunggu refresh daftar.
      await returnToJournalList(tester, expectedTitle: 'Refleksi Lifecycle');

      expect(() => firstDetailViewModel.addListener(() {}), throwsFlutterError);

      // Membuka kembali Detail.
      await openJournalDetail(tester, 'Refleksi Lifecycle');

      final secondDetailViewModel = tester
          .element(find.byType(JournalDetailScreen))
          .read<JournalViewModel>();

      expect(secondDetailViewModel, isNot(same(firstDetailViewModel)));

      expect(secondDetailViewModel.state, JournalState.success);

      await returnToJournalList(tester, expectedTitle: 'Refleksi Lifecycle');

      expect(
        () => secondDetailViewModel.addListener(() {}),
        throwsFlutterError,
      );

      // Menutup daftar jurnal.
      await tester.tap(find.byType(BackButton));

      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(() => firstListViewModel.addListener(() {}), throwsFlutterError);

      // Membuka kembali daftar jurnal.
      await openJournalList(tester);

      final secondListViewModel = getJournalListContext(tester)
          .read<JournalViewModel>();

      expect(secondListViewModel, isNot(same(firstListViewModel)));

      expect(secondListViewModel.state, JournalState.success);

      expect(secondListViewModel.journals, hasLength(1));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(() => secondListViewModel.addListener(() {}), throwsFlutterError);
    });

    // TEST 16: Persistensi SQLite setelah AppRoot dibuat ulang.
    testWidgets(
      'Jurnal tetap tersedia setelah AppRoot dan JournalService dibuat ulang',
      (tester) async {
        const journalTitle = 'Refleksi Persistensi SQLite';

        const journalContent =
            'Data jurnal harus tetap tersedia setelah aplikasi dibuat ulang.';

        // Menjalankan AppRoot pertama.
        await openApplication(tester, service);

        final firstAppRoot = tester.widget<AppRoot>(find.byType(AppRoot));

        final firstService = service;

        final firstRepository = getDashboardContext(tester)
            .read<JournalRepository>();

        await openJournalList(tester);

        final firstViewModel = getJournalListContext(tester)
            .read<JournalViewModel>();

        expect(firstViewModel.state, JournalState.empty);

        // Membuat jurnal melalui UI.
        await openCreateEditor(tester);

        await enterJournalData(
          tester,
          title: journalTitle,
          content: journalContent,
        );

        await saveNewJournal(tester, title: journalTitle);

        expect(find.text(journalTitle), findsOneWidget);

        late JournalEntry originalJournal;

        // Membaca record sebelum AppRoot dilepaskan.
        await tester.runAsync(() async {
          final journals = await service.getJournals();

          expect(journals, hasLength(1));

          originalJournal = journals.single;

          expect(originalJournal.id, isNotNull);

          expect(originalJournal.title, journalTitle);

          expect(originalJournal.content, journalContent);

          expect(await File(databasePath).exists(), isTrue);
        });

        // Melepaskan AppRoot pertama.
        await tester.pumpWidget(const SizedBox.shrink());

        await tester.pumpAndSettle();

        expect(find.byType(AppRoot), findsNothing);

        expect(() => firstViewModel.addListener(() {}), throwsFlutterError);

        // Menutup koneksi database pertama.
        await tester.runAsync(() async {
          final oldDatabase = await firstService.database;

          await firstService.closeDatabase();

          expect(oldDatabase.isOpen, isFalse);

          expect(await File(databasePath).exists(), isTrue);
        });

        // Membuat JournalService baru dengan file database yang sama.
        service = JournalService(databasePath: databasePath);

        expect(service, isNot(same(firstService)));

        // Menjalankan AppRoot kedua.
        await openApplication(tester, service);

        final secondAppRoot = tester.widget<AppRoot>(find.byType(AppRoot));

        final secondDashboardContext = getDashboardContext(tester);

        final secondRepository = secondDashboardContext
            .read<JournalRepository>();

        expect(secondAppRoot, isNot(same(firstAppRoot)));

        expect(secondRepository, isNot(same(firstRepository)));

        expect(secondDashboardContext.read<JournalService>(), same(service));

        // Membaca kembali jurnal melalui UI.
        await openJournalList(tester);

        final secondViewModel = getJournalListContext(tester)
            .read<JournalViewModel>();

        expect(secondViewModel, isNot(same(firstViewModel)));

        expect(secondViewModel.state, JournalState.success);

        expect(secondViewModel.journals, hasLength(1));

        expect(find.text(journalTitle), findsOneWidget);

        expect(find.text(journalContent), findsOneWidget);

        // Memeriksa seluruh atribut record SQLite.
        await tester.runAsync(() async {
          final journals = await service.getJournals();

          expect(journals, hasLength(1));

          final restoredJournal = journals.single;

          expect(restoredJournal.toMap(), equals(originalJournal.toMap()));

          final db = await service.database;

          final integrityResult = await db.rawQuery('PRAGMA integrity_check');

          expect(integrityResult.single.values.single, 'ok');
        });

        // Memastikan detail jurnal juga dapat dibuka kembali.
        await openJournalDetail(tester, journalTitle);

        final detailViewModel = tester
            .element(find.byType(JournalDetailScreen))
            .read<JournalViewModel>();

        expect(detailViewModel.selectedJournal?.id, originalJournal.id);

        expect(
          detailViewModel.selectedJournal?.toMap(),
          equals(originalJournal.toMap()),
        );

        expect(find.text(journalContent), findsOneWidget);

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
