import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/journal_entry.dart';
import 'package:renungan_harian_flutter/repositories/journal_repository.dart';
import 'package:renungan_harian_flutter/services/journal_service.dart';

// Fake Service untuk mengisolasi pengujian Repository.
class FakeJournalService extends JournalService {
  List<JournalEntry> journals = [];

  JournalEntry? journalById;

  JournalEntry? lastSavedJournal;
  JournalEntry? lastUpdatedJournal;

  int? lastRequestedId;
  int? lastDeletedId;

  int saveResult = 1;
  int updateResult = 1;
  int deleteResult = 1;

  int saveCallCount = 0;
  int readCallCount = 0;
  int readByIdCallCount = 0;
  int updateCallCount = 0;
  int deleteCallCount = 0;

  bool shouldFail = false;

  final Exception simulatedException = Exception(
    'Simulasi kegagalan JournalService',
  );

  void _checkFailure() {
    if (shouldFail) {
      throw simulatedException;
    }
  }

  @override
  Future<int> saveJournal(JournalEntry journal) async {
    saveCallCount++;

    lastSavedJournal = journal;

    _checkFailure();

    return saveResult;
  }

  @override
  Future<List<JournalEntry>> getJournals() async {
    readCallCount++;

    _checkFailure();

    return journals;
  }

  @override
  Future<JournalEntry?> getJournalById(int id) async {
    readByIdCallCount++;

    lastRequestedId = id;

    _checkFailure();

    return journalById;
  }

  @override
  Future<int> updateJournal(JournalEntry journal) async {
    updateCallCount++;

    lastUpdatedJournal = journal;

    _checkFailure();

    return updateResult;
  }

  @override
  Future<int> deleteJournal(int id) async {
    deleteCallCount++;

    lastDeletedId = id;

    _checkFailure();

    return deleteResult;
  }
}

void main() {
  late FakeJournalService service;
  late JournalRepository repository;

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
  });

  group('US-04 JournalRepository', () {
    // TEST 1: Create delegation.
    test('Repository meneruskan operasi penyimpanan kepada Service', () async {
      await repository.saveJournal(sampleJournal);

      expect(service.saveCallCount, 1);

      expect(service.lastSavedJournal, same(sampleJournal));
    });

    // TEST 2: Create return value.
    test('Repository mengembalikan ID hasil penyimpanan', () async {
      service.saveResult = 25;

      final id = await repository.saveJournal(sampleJournal);

      expect(id, 25);

      expect(service.saveCallCount, 1);
    });

    // TEST 3: Read all.
    test('Repository mengembalikan seluruh daftar jurnal', () async {
      service.journals = [sampleJournal, secondJournal];

      final journals = await repository.getJournals();

      expect(journals.length, 2);

      expect(journals, equals([sampleJournal, secondJournal]));

      expect(service.readCallCount, 1);
    });

    // TEST 4: Empty data.
    test('Repository mengembalikan daftar kosong', () async {
      service.journals = [];

      final journals = await repository.getJournals();

      expect(journals, isEmpty);

      expect(service.readCallCount, 1);
    });

    // TEST 5: Read by ID.
    test('Repository meneruskan ID pada pencarian jurnal', () async {
      service.journalById = sampleJournal;

      final journal = await repository.getJournalById(1);

      expect(service.lastRequestedId, 1);

      expect(service.readByIdCallCount, 1);

      expect(journal, same(sampleJournal));
    });

    // TEST 6: Journal not found.
    test('Repository mengembalikan null jika jurnal tidak ditemukan', () async {
      service.journalById = null;

      final journal = await repository.getJournalById(999999);

      expect(journal, isNull);

      expect(service.lastRequestedId, 999999);

      expect(service.readByIdCallCount, 1);
    });

    // TEST 7: Update delegation.
    test('Repository meneruskan data pembaruan kepada Service', () async {
      final updatedJournal = JournalEntry(
        id: sampleJournal.id,
        devotionalId: sampleJournal.devotionalId,
        title: 'Refleksi Diperbarui',
        content: 'Isi refleksi telah diperbarui.',
        createdAt: sampleJournal.createdAt,
        updatedAt: DateTime(2026, 11, 30, 10, 0),
      );

      final affectedRows = await repository.updateJournal(updatedJournal);

      expect(affectedRows, 1);

      expect(service.updateCallCount, 1);

      expect(service.lastUpdatedJournal, same(updatedJournal));
    });

    // TEST 8: Update unknown ID.
    test(
      'Repository mengembalikan 0 jika pembaruan tidak menemukan jurnal',
      () async {
        service.updateResult = 0;

        final affectedRows = await repository.updateJournal(sampleJournal);

        expect(affectedRows, 0);

        expect(service.updateCallCount, 1);
      },
    );

    // TEST 9: Delete delegation.
    test('Repository meneruskan ID penghapusan kepada Service', () async {
      final affectedRows = await repository.deleteJournal(1);

      expect(affectedRows, 1);

      expect(service.lastDeletedId, 1);

      expect(service.deleteCallCount, 1);
    });

    // TEST 10: Delete unknown ID.
    test(
      'Repository mengembalikan 0 jika penghapusan tidak menemukan jurnal',
      () async {
        service.deleteResult = 0;

        final affectedRows = await repository.deleteJournal(999999);

        expect(affectedRows, 0);

        expect(service.lastDeletedId, 999999);

        expect(service.deleteCallCount, 1);
      },
    );

    // TEST 11: Create exception.
    test('Repository meneruskan exception operasi Create', () async {
      service.shouldFail = true;

      await expectLater(
        repository.saveJournal(sampleJournal),
        throwsA(same(service.simulatedException)),
      );

      expect(service.saveCallCount, 1);
    });

    // TEST 12: Read exception.
    test('Repository meneruskan exception operasi Read', () async {
      service.shouldFail = true;

      await expectLater(
        repository.getJournals(),
        throwsA(same(service.simulatedException)),
      );

      expect(service.readCallCount, 1);
    });

    // TEST 13: Read by ID exception.
    test('Repository meneruskan exception operasi Read by ID', () async {
      service.shouldFail = true;

      await expectLater(
        repository.getJournalById(1),
        throwsA(same(service.simulatedException)),
      );

      expect(service.readByIdCallCount, 1);
    });

    // TEST 14: Update exception.
    test('Repository meneruskan exception operasi Update', () async {
      service.shouldFail = true;

      await expectLater(
        repository.updateJournal(sampleJournal),
        throwsA(same(service.simulatedException)),
      );

      expect(service.updateCallCount, 1);
    });

    // TEST 15: Delete exception.
    test('Repository meneruskan exception operasi Delete', () async {
      service.shouldFail = true;

      await expectLater(
        repository.deleteJournal(1),
        throwsA(same(service.simulatedException)),
      );

      expect(service.deleteCallCount, 1);
    });
  });
}
