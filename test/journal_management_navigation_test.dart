import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';

import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_list_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_detail_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';

import 'package:renungan_harian_flutter/services/journal_service.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

// Fake Service dengan penyimpanan CRUD dalam memori.
class NavigationJournalService extends JournalService {
  final Map<int, JournalEntry> _storage = {};

  int _nextId = 1;

  int saveCallCount = 0;
  int readCallCount = 0;
  int readByIdCallCount = 0;
  int updateCallCount = 0;
  int deleteCallCount = 0;

  int? lastRequestedId;
  int? lastDeletedId;

  NavigationJournalService({List<JournalEntry> initialJournals = const []}) {
    for (final journal in initialJournals) {
      final id = journal.id!;

      _storage[id] = journal;

      if (id >= _nextId) {
        _nextId = id + 1;
      }
    }
  }

  int get recordCount => _storage.length;

  JournalEntry? recordById(int id) {
    return _storage[id];
  }

  // CREATE
  @override
  Future<int> saveJournal(JournalEntry journal) async {
    saveCallCount++;

    final id = _nextId++;

    _storage[id] = JournalEntry(
      id: id,
      devotionalId: journal.devotionalId,
      title: journal.title,
      content: journal.content,
      createdAt: journal.createdAt,
      updatedAt: journal.updatedAt,
    );

    return id;
  }

  // READ ALL
  @override
  Future<List<JournalEntry>> getJournals() async {
    readCallCount++;

    final journals = _storage.values.toList();

    journals.sort((a, b) {
      final dateComparison = b.createdAt.compareTo(a.createdAt);

      if (dateComparison != 0) {
        return dateComparison;
      }

      return b.id!.compareTo(a.id!);
    });

    return journals;
  }

  // READ BY ID
  @override
  Future<JournalEntry?> getJournalById(int id) async {
    readByIdCallCount++;

    lastRequestedId = id;

    return _storage[id];
  }

  // UPDATE
  @override
  Future<int> updateJournal(JournalEntry journal) async {
    updateCallCount++;

    final id = journal.id;

    if (id == null || !_storage.containsKey(id)) {
      return 0;
    }

    final originalJournal = _storage[id]!;

    _storage[id] = JournalEntry(
      id: id,
      devotionalId: journal.devotionalId,
      title: journal.title,
      content: journal.content,
      createdAt: originalJournal.createdAt,
      updatedAt: DateTime.now(),
    );

    return 1;
  }

  // DELETE
  @override
  Future<int> deleteJournal(int id) async {
    deleteCallCount++;

    lastDeletedId = id;

    final deletedJournal = _storage.remove(id);

    return deletedJournal == null ? 0 : 1;
  }
}

// Membuat aplikasi pengujian dengan route sesuai main.dart.
Widget createJournalManagementApp(NavigationJournalService service) {
  return MultiProvider(
    providers: [
      Provider<JournalService>.value(value: service),
      Provider<JournalRepository>(
        create: (context) => JournalRepository(context.read<JournalService>()),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const DashboardScreen(),

      routes: {
        '/jurnal': (context) {
          return ChangeNotifierProvider<JournalViewModel>(
            create: (context) =>
                JournalViewModel(context.read<JournalRepository>())
                  ..loadJournals(),

            child: const JournalListScreen(),
          );
        },

        '/tulis-refleksi': (context) {
          final devotionalId =
              ModalRoute.of(context)?.settings.arguments as int?;

          return ChangeNotifierProvider<JournalViewModel>(
            create: (context) =>
                JournalViewModel(context.read<JournalRepository>()),

            child: JournalEditorScreen(devotionalId: devotionalId),
          );
        },

        '/detail-jurnal': (context) {
          final journalId = ModalRoute.of(context)!.settings.arguments as int;

          return ChangeNotifierProvider<JournalViewModel>(
            create: (context) =>
                JournalViewModel(context.read<JournalRepository>())
                  ..loadJournalById(journalId),

            child: JournalDetailScreen(journalId: journalId),
          );
        },

        '/edit-jurnal': (context) {
          final journal =
              ModalRoute.of(context)!.settings.arguments as JournalEntry;

          return ChangeNotifierProvider<JournalViewModel>(
            create: (context) =>
                JournalViewModel(context.read<JournalRepository>()),

            child: JournalEditorScreen(journal: journal),
          );
        },
      },
    ),
  );
}

// Membuka aplikasi pengujian.
Future<void> openApplication(
  WidgetTester tester,
  NavigationJournalService service,
) async {
  await tester.pumpWidget(createJournalManagementApp(service));

  await tester.pumpAndSettle();
}

// Membuka daftar jurnal melalui Dashboard.
Future<void> openJournalList(WidgetTester tester) async {
  await tester.tap(find.text('Jurnal'));

  await tester.pumpAndSettle();

  expect(find.byType(JournalListScreen), findsOneWidget);
}

// Menekan widget berdasarkan label.
Future<void> tapLabel(WidgetTester tester, String label) async {
  final finder = find.text(label);

  expect(finder, findsOneWidget);

  await tester.ensureVisible(finder);

  await tester.tap(finder);

  await tester.pumpAndSettle();
}

// Membuka editor Create.
Future<void> openCreateEditor(WidgetTester tester) async {
  await tapLabel(tester, 'Tulis Refleksi');

  expect(find.byType(JournalEditorScreen), findsOneWidget);
}

// Membuka detail jurnal berdasarkan judul.
Future<void> openJournalDetail(WidgetTester tester, String title) async {
  await tapLabel(tester, title);

  expect(find.byType(JournalDetailScreen), findsOneWidget);
}

// Membuka editor Update.
Future<void> openEditEditor(WidgetTester tester) async {
  await tapLabel(tester, 'Edit Jurnal');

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

// Kembali melalui tombol AppBar.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));

  await tester.pumpAndSettle();
}

// Mengonfirmasi penghapusan jurnal.
Future<void> deleteJournal(WidgetTester tester) async {
  await tapLabel(tester, 'Hapus Jurnal');

  expect(find.byType(AlertDialog), findsOneWidget);

  await tapLabel(tester, 'Hapus');
}

void main() {
  final firstJournal = JournalEntry(
    id: 25,
    devotionalId: 708,
    title: 'Refleksi Pertama',
    content: 'Isi refleksi pertama.',
    createdAt: DateTime(2026, 12, 1, 9, 0),
    updatedAt: DateTime(2026, 12, 1, 9, 0),
  );

  final secondJournal = JournalEntry(
    id: 26,
    devotionalId: 709,
    title: 'Refleksi Kedua',
    content: 'Isi refleksi kedua.',
    createdAt: DateTime(2026, 12, 2, 9, 0),
    updatedAt: DateTime(2026, 12, 2, 9, 0),
  );

  late NavigationJournalService service;

  setUp(() {
    service = NavigationJournalService(
      initialJournals: [firstJournal, secondJournal],
    );
  });

  group('US-05 Journal Management Navigation', () {
    // TEST 1
    testWidgets('Dashboard membuka halaman daftar jurnal', (tester) async {
      await openApplication(tester, service);

      expect(find.byType(DashboardScreen), findsOneWidget);

      await openJournalList(tester);

      expect(find.text('Jurnal Refleksi'), findsOneWidget);

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(find.text(secondJournal.title), findsOneWidget);

      expect(service.readCallCount, 1);
    });

    // TEST 2
    testWidgets('Kembali dari daftar jurnal menuju Dashboard', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await goBack(tester);

      expect(find.byType(JournalListScreen), findsNothing);

      expect(find.byType(DashboardScreen), findsOneWidget);
    });

    // TEST 3
    testWidgets('FAB membuka editor dalam mode Create', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openCreateEditor(tester);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(editor.journal, isNull);

      expect(editor.devotionalId, isNull);

      expect(find.text('Tuliskan Refleksi Anda'), findsOneWidget);

      expect(find.text('Simpan Refleksi'), findsOneWidget);
    });

    // TEST 4
    testWidgets('Create berhasil memperbarui daftar jurnal', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openCreateEditor(tester);

      await enterJournalData(
        tester,
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      await tapLabel(tester, 'Simpan Refleksi');

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Refleksi Baru'), findsOneWidget);

      expect(service.saveCallCount, 1);

      expect(service.recordCount, 3);

      expect(service.readCallCount, 2);

      expect(service.recordById(27)?.devotionalId, isNull);
    });

    // TEST 5
    testWidgets('Membatalkan Create tidak menambah jurnal', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openCreateEditor(tester);

      await enterJournalData(
        tester,
        title: 'Refleksi Dibatalkan',
        content: 'Data tidak disimpan.',
      );

      await goBack(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Refleksi Dibatalkan'), findsNothing);

      expect(service.saveCallCount, 0);

      expect(service.recordCount, 2);

      expect(service.readCallCount, 1);
    });

    // TEST 6
    testWidgets('Memilih kartu membuka detail jurnal yang benar', (
      tester,
    ) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(find.text(firstJournal.content), findsOneWidget);

      expect(find.text(secondJournal.title), findsNothing);
    });

    // TEST 7
    testWidgets('Named route meneruskan Journal ID yang benar', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, secondJournal.title);

      final detail = tester.widget<JournalDetailScreen>(
        find.byType(JournalDetailScreen),
      );

      expect(detail.journalId, 26);

      expect(service.lastRequestedId, 26);

      expect(service.readByIdCallCount, 1);
    });

    // TEST 8
    testWidgets('Tombol Edit membuka editor mode Update', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await openEditEditor(tester);

      expect(find.text('Edit Refleksi Anda'), findsOneWidget);

      expect(find.text('Simpan Perubahan'), findsOneWidget);

      expect(find.text('Simpan Refleksi'), findsNothing);
    });

    // TEST 9
    testWidgets('Data jurnal diteruskan kepada editor', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, secondJournal.title);

      await openEditEditor(tester);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(editor.journal?.id, 26);

      expect(editor.journal?.devotionalId, 709);

      expect(editor.journal?.title, secondJournal.title);

      expect(editor.journal?.content, secondJournal.content);
    });

    // TEST 10
    testWidgets('Update berhasil memperbarui halaman detail', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await openEditEditor(tester);

      await enterJournalData(
        tester,
        title: 'Refleksi Diperbarui',
        content: 'Isi refleksi yang diperbarui.',
      );

      await tapLabel(tester, 'Simpan Perubahan');

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(find.text('Refleksi Diperbarui'), findsOneWidget);

      expect(find.text('Isi refleksi yang diperbarui.'), findsOneWidget);

      expect(find.text(firstJournal.title), findsNothing);

      expect(service.updateCallCount, 1);

      expect(service.recordCount, 2);

      expect(service.readByIdCallCount, 4);

      expect(service.recordById(25)?.createdAt, firstJournal.createdAt);
    });

    // TEST 11
    testWidgets('Kembali dari detail memperbarui daftar jurnal', (
      tester,
    ) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await openEditEditor(tester);

      await enterJournalData(
        tester,
        title: 'Judul Terbaru',
        content: 'Isi terbaru.',
      );

      await tapLabel(tester, 'Simpan Perubahan');

      await goBack(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Judul Terbaru'), findsOneWidget);

      expect(find.text(firstJournal.title), findsNothing);

      expect(service.readCallCount, 2);
    });

    // TEST 12
    testWidgets('Delete berhasil kembali ke daftar jurnal', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await deleteJournal(tester);

      expect(find.byType(JournalDetailScreen), findsNothing);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(service.deleteCallCount, 1);

      expect(service.lastDeletedId, 25);

      expect(service.readCallCount, 2);
    });

    // TEST 13
    testWidgets('Jurnal yang dihapus tidak lagi ditampilkan', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await deleteJournal(tester);

      expect(find.text(firstJournal.title), findsNothing);

      expect(find.text(secondJournal.title), findsOneWidget);

      expect(service.recordById(25), isNull);

      expect(service.recordById(26), isNotNull);

      expect(service.recordCount, 1);
    });

    // TEST 14
    testWidgets('Membatalkan Delete mempertahankan jurnal', (tester) async {
      await openApplication(tester, service);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await tapLabel(tester, 'Hapus Jurnal');

      await tapLabel(tester, 'Batal');

      expect(find.byType(JournalDetailScreen), findsOneWidget);

      expect(service.deleteCallCount, 0);

      expect(service.recordCount, 2);

      await goBack(tester);

      expect(find.text(firstJournal.title), findsOneWidget);

      expect(find.text(secondJournal.title), findsOneWidget);
    });

    // TEST 15
    testWidgets('Menghapus jurnal terakhir menampilkan empty state', (
      tester,
    ) async {
      final singleJournalService = NavigationJournalService(
        initialJournals: [firstJournal],
      );

      await openApplication(tester, singleJournalService);

      await openJournalList(tester);

      await openJournalDetail(tester, firstJournal.title);

      await deleteJournal(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

      expect(find.text('Tulis Refleksi'), findsOneWidget);

      expect(singleJournalService.recordCount, 0);
    });

    // TEST 16
    testWidgets('Rangkaian Create Read Update Delete berhasil', (tester) async {
      final emptyService = NavigationJournalService();

      await openApplication(tester, emptyService);

      await openJournalList(tester);

      expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

      // CREATE
      await openCreateEditor(tester);

      await enterJournalData(
        tester,
        title: 'Jurnal Siklus CRUD',
        content: 'Isi awal jurnal.',
      );

      await tapLabel(tester, 'Simpan Refleksi');

      expect(emptyService.recordCount, 1);

      expect(find.text('Jurnal Siklus CRUD'), findsOneWidget);

      // READ
      await openJournalDetail(tester, 'Jurnal Siklus CRUD');

      expect(find.text('Isi awal jurnal.'), findsOneWidget);

      // UPDATE
      await openEditEditor(tester);

      await enterJournalData(
        tester,
        title: 'Jurnal CRUD Diperbarui',
        content: 'Isi jurnal setelah Update.',
      );

      await tapLabel(tester, 'Simpan Perubahan');

      expect(find.text('Jurnal CRUD Diperbarui'), findsOneWidget);

      expect(emptyService.recordCount, 1);

      // DELETE
      await deleteJournal(tester);

      expect(find.byType(JournalListScreen), findsOneWidget);

      expect(find.text('Belum ada jurnal refleksi.'), findsOneWidget);

      expect(emptyService.recordCount, 0);

      expect(emptyService.saveCallCount, 1);

      expect(emptyService.updateCallCount, 1);

      expect(emptyService.deleteCallCount, 1);

      expect(emptyService.lastDeletedId, 1);
    });
  });
}
