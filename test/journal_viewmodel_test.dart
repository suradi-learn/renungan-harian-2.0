import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

import 'journal_repository_test.dart' show FakeJournalService;

// Service untuk mengendalikan penyelesaian operasi asynchronous.
class DelayedJournalService extends FakeJournalService {
  final Completer<int> saveCompleter = Completer<int>();

  @override
  Future<int> saveJournal(JournalEntry journal) {
    saveCallCount++;

    lastSavedJournal = journal;

    return saveCompleter.future;
  }
}

void main() {
  late FakeJournalService service;
  late JournalRepository repository;
  late JournalViewModel viewModel;

  final createdAt = DateTime(2026, 11, 30, 9, 0);

  final sampleJournal = JournalEntry(
    id: 1,
    devotionalId: 708,
    title: 'Refleksi Pengujian',
    content: 'Saya belajar untuk bertumbuh dalam iman.',
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  final secondJournal = JournalEntry(
    id: 2,
    devotionalId: 709,
    title: 'Refleksi Kedua',
    content: 'Saya belajar untuk tetap bersyukur.',
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  setUp(() {
    service = FakeJournalService();

    repository = JournalRepository(service);

    viewModel = JournalViewModel(repository);
  });

  tearDown(() {
    viewModel.dispose();
  });

  group('US-04 JournalViewModel', () {
    // TEST 1: Initial state.
    test('Kondisi awal ViewModel sesuai rancangan', () {
      expect(viewModel.state, JournalState.initial);

      expect(viewModel.journals, isEmpty);

      expect(viewModel.selectedJournal, isNull);

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.lastSavedId, isNull);

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.isSaving, isFalse);

      expect(viewModel.isBusy, isFalse);
    });

    // TEST 2: Create success.
    test('Create berhasil menyimpan jurnal', () async {
      service.saveResult = 25;

      final success = await viewModel.createJournal(
        devotionalId: 708,
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(success, isTrue);

      expect(viewModel.state, JournalState.success);

      expect(viewModel.lastSavedId, 25);

      expect(viewModel.selectedJournal!.id, 25);

      expect(viewModel.journals.length, 1);

      expect(viewModel.journals.first.id, 25);

      expect(service.saveCallCount, 1);

      expect(viewModel.isBusy, isFalse);
    });

    // TEST 3: Trim input.
    test('Create membersihkan spasi pada input', () async {
      final success = await viewModel.createJournal(
        title: '  Refleksi Baru  ',
        content: '  Isi refleksi baru.  ',
      );

      expect(success, isTrue);

      expect(service.lastSavedJournal!.title, 'Refleksi Baru');

      expect(service.lastSavedJournal!.content, 'Isi refleksi baru.');
    });

    // TEST 4: Devotional relationship.
    test('Create mempertahankan devotionalId', () async {
      final success = await viewModel.createJournal(
        devotionalId: 708,
        title: 'Refleksi Renungan',
        content: 'Isi refleksi renungan.',
      );

      expect(success, isTrue);

      expect(service.lastSavedJournal!.devotionalId, 708);

      expect(viewModel.selectedJournal!.devotionalId, 708);
    });

    // TEST 5: Nullable devotionalId.
    test('Create mendukung devotionalId null', () async {
      final success = await viewModel.createJournal(
        title: 'Refleksi Pribadi',
        content: 'Isi refleksi pribadi.',
      );

      expect(success, isTrue);

      expect(service.lastSavedJournal!.devotionalId, isNull);
    });

    // TEST 6: Empty title.
    test('Create menolak judul kosong', () async {
      final success = await viewModel.createJournal(
        title: '   ',
        content: 'Isi refleksi.',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Judul refleksi wajib diisi.');

      expect(service.saveCallCount, 0);
    });

    // TEST 7: Empty content.
    test('Create menolak isi refleksi kosong', () async {
      final success = await viewModel.createJournal(
        title: 'Refleksi Baru',
        content: '   ',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Isi refleksi wajib diisi.');

      expect(service.saveCallCount, 0);
    });

    // TEST 8: Create exception.
    test('Create menangani kegagalan Service', () async {
      service.shouldFail = true;

      final success = await viewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Gagal menyimpan jurnal refleksi.');

      expect(viewModel.lastSavedId, isNull);

      expect(viewModel.journals, isEmpty);
    });

    // TEST 9: Invalid inserted ID.
    test('Create menolak ID hasil penyimpanan tidak valid', () async {
      service.saveResult = 0;

      final success = await viewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.lastSavedId, isNull);

      expect(viewModel.journals, isEmpty);
    });

    // TEST 10: State transition.
    test('State berubah dari saving menjadi success', () async {
      final states = <JournalState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      final future = viewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(viewModel.state, JournalState.saving);

      expect(viewModel.isSaving, isTrue);

      expect(viewModel.isBusy, isTrue);

      expect(await future, isTrue);

      expect(states, equals([JournalState.saving, JournalState.success]));

      expect(viewModel.isBusy, isFalse);
    });

    // TEST 11: Read all.
    test('Read berhasil memuat daftar jurnal', () async {
      service.journals = [sampleJournal, secondJournal];

      final future = viewModel.loadJournals();

      expect(viewModel.state, JournalState.loading);

      expect(viewModel.isLoading, isTrue);

      await future;

      expect(viewModel.state, JournalState.success);

      expect(viewModel.journals.length, 2);

      expect(viewModel.journals.first.id, 1);

      expect(service.readCallCount, 1);
    });

    // TEST 12: Empty list.
    test('Read menghasilkan state empty', () async {
      service.journals = [];

      await viewModel.loadJournals();

      expect(viewModel.state, JournalState.empty);

      expect(viewModel.journals, isEmpty);

      expect(viewModel.isBusy, isFalse);
    });

    // TEST 13: Read exception.
    test('Read menangani kegagalan Service', () async {
      service.shouldFail = true;

      await viewModel.loadJournals();

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Gagal memuat daftar jurnal.');
    });

    // TEST 14: Read by ID.
    test('Read by ID berhasil', () async {
      service.journalById = sampleJournal;

      await viewModel.loadJournalById(1);

      expect(viewModel.state, JournalState.success);

      expect(viewModel.selectedJournal, same(sampleJournal));

      expect(service.lastRequestedId, 1);
    });

    // TEST 15: Journal not found.
    test('Read by ID menghasilkan state empty', () async {
      service.journalById = null;

      await viewModel.loadJournalById(999999);

      expect(viewModel.state, JournalState.empty);

      expect(viewModel.selectedJournal, isNull);
    });

    // TEST 16: Read by ID exception.
    test('Read by ID menangani kegagalan', () async {
      service.shouldFail = true;

      await viewModel.loadJournalById(1);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Gagal memuat jurnal refleksi.');
    });

    // TEST 17: Update success.
    test('Update berhasil memperbarui jurnal', () async {
      service.journals = [sampleJournal];

      service.journalById = sampleJournal;

      await viewModel.loadJournals();

      final updatedJournal = JournalEntry(
        id: 1,
        devotionalId: 708,
        title: 'Judul Diperbarui',
        content: 'Isi refleksi diperbarui.',
        createdAt: createdAt,
        updatedAt: DateTime(2026, 11, 30, 10, 0),
      );

      final future = viewModel.updateJournal(
        id: 1,
        title: 'Judul Diperbarui',
        content: 'Isi refleksi diperbarui.',
      );

      // Fake Service mengembalikan data baru pada pembacaan ulang.
      await Future<void>.delayed(Duration.zero);

      // Operasi pembacaan ulang pada Fake Service sederhana
      // dapat selesai sebelum pergantian data simulasi.
      final success = await future;

      expect(success, isTrue);

      expect(viewModel.state, JournalState.success);

      expect(service.updateCallCount, 1);

      expect(service.lastUpdatedJournal!.title, updatedJournal.title);

      expect(service.lastUpdatedJournal!.content, updatedJournal.content);
    });

    // TEST 18: Preserve identity and creation date.
    test('Update mempertahankan identitas dan createdAt', () async {
      service.journalById = sampleJournal;

      final success = await viewModel.updateJournal(
        id: 1,
        title: '  Judul Baru  ',
        content: '  Isi Baru  ',
      );

      expect(success, isTrue);

      final updated = service.lastUpdatedJournal!;

      expect(updated.id, sampleJournal.id);

      expect(updated.devotionalId, sampleJournal.devotionalId);

      expect(updated.createdAt, sampleJournal.createdAt);

      expect(updated.title, 'Judul Baru');

      expect(updated.content, 'Isi Baru');
    });

    // TEST 19: Update empty title.
    test('Update menolak judul kosong', () async {
      final success = await viewModel.updateJournal(
        id: 1,
        title: '   ',
        content: 'Isi refleksi.',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Judul refleksi wajib diisi.');

      expect(service.updateCallCount, 0);

      expect(service.readByIdCallCount, 0);
    });

    // TEST 20: Update empty content.
    test('Update menolak isi refleksi kosong', () async {
      final success = await viewModel.updateJournal(
        id: 1,
        title: 'Judul Refleksi',
        content: '   ',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Isi refleksi wajib diisi.');

      expect(service.updateCallCount, 0);
    });

    // TEST 21: Update missing journal.
    test('Update menangani jurnal tidak ditemukan', () async {
      service.journalById = null;

      final success = await viewModel.updateJournal(
        id: 999999,
        title: 'Judul Baru',
        content: 'Isi Baru',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Jurnal tidak ditemukan.');

      expect(service.updateCallCount, 0);
    });

    // TEST 22: Update affected rows.
    test('Update menangani hasil affectedRows nol', () async {
      service.journalById = sampleJournal;

      service.updateResult = 0;

      final success = await viewModel.updateJournal(
        id: 1,
        title: 'Judul Baru',
        content: 'Isi Baru',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Jurnal gagal diperbarui.');
    });

    // TEST 23: Update exception.
    test('Update menangani exception', () async {
      service.shouldFail = true;

      final success = await viewModel.updateJournal(
        id: 1,
        title: 'Judul Baru',
        content: 'Isi Baru',
      );

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Gagal memperbarui jurnal refleksi.');
    });

    // TEST 24: Delete success.
    test('Delete berhasil menghapus jurnal', () async {
      service.journals = [sampleJournal, secondJournal];

      service.journalById = sampleJournal;

      await viewModel.loadJournals();

      await viewModel.loadJournalById(1);

      final success = await viewModel.deleteJournal(1);

      expect(success, isTrue);

      expect(viewModel.state, JournalState.success);

      expect(viewModel.journals.length, 1);

      expect(viewModel.journals.first.id, 2);

      expect(viewModel.selectedJournal, isNull);

      expect(service.lastDeletedId, 1);

      expect(service.deleteCallCount, 1);
    });

    // TEST 25: Delete missing journal.
    test('Delete menangani jurnal tidak ditemukan', () async {
      service.deleteResult = 0;

      final success = await viewModel.deleteJournal(999999);

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(
        viewModel.errorMessage,
        'Jurnal tidak ditemukan atau gagal dihapus.',
      );
    });

    // TEST 26: Delete exception.
    test('Delete menangani exception', () async {
      service.shouldFail = true;

      final success = await viewModel.deleteJournal(1);

      expect(success, isFalse);

      expect(viewModel.state, JournalState.error);

      expect(viewModel.errorMessage, 'Gagal menghapus jurnal refleksi.');
    });

    // TEST 27: Recovery after failure.
    test('Retry berhasil setelah kegagalan', () async {
      service.shouldFail = true;

      final firstResult = await viewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(firstResult, isFalse);

      expect(viewModel.state, JournalState.error);

      service.shouldFail = false;

      final secondResult = await viewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(secondResult, isTrue);

      expect(viewModel.state, JournalState.success);

      expect(viewModel.errorMessage, isNull);

      expect(service.saveCallCount, 2);
    });

    // TEST 28: Encapsulation.
    test('Daftar jurnal tidak dapat dimodifikasi dari luar', () async {
      service.journals = [sampleJournal];

      await viewModel.loadJournals();

      expect(
        () => viewModel.journals.add(secondJournal),
        throwsUnsupportedError,
      );

      expect(viewModel.journals.length, 1);
    });

    // TEST 29: Concurrent operation protection.
    test('Mencegah penyimpanan ganda secara bersamaan', () async {
      final delayedService = DelayedJournalService();

      final delayedViewModel = JournalViewModel(
        JournalRepository(delayedService),
      );

      addTearDown(delayedViewModel.dispose);

      final firstOperation = delayedViewModel.createJournal(
        title: 'Refleksi Pertama',
        content: 'Isi refleksi pertama.',
      );

      expect(delayedViewModel.isBusy, isTrue);

      final secondResult = await delayedViewModel.createJournal(
        title: 'Refleksi Kedua',
        content: 'Isi refleksi kedua.',
      );

      expect(secondResult, isFalse);

      expect(delayedService.saveCallCount, 1);

      delayedService.saveCompleter.complete(1);

      expect(await firstOperation, isTrue);

      expect(delayedViewModel.state, JournalState.success);
    });

    // TEST 30: Dispose during asynchronous operation.
    test('Dispose ketika operasi asynchronous masih berjalan', () async {
      final delayedService = DelayedJournalService();

      final delayedViewModel = JournalViewModel(
        JournalRepository(delayedService),
      );

      int notificationCount = 0;

      delayedViewModel.addListener(() {
        notificationCount++;
      });

      final operation = delayedViewModel.createJournal(
        title: 'Refleksi Baru',
        content: 'Isi refleksi baru.',
      );

      expect(delayedViewModel.state, JournalState.saving);

      expect(notificationCount, 1);

      delayedViewModel.dispose();

      delayedService.saveCompleter.complete(1);

      expect(await operation, isFalse);

      expect(notificationCount, 1);
    });
  });
}
