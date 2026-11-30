import '../models/journal_entry.dart';
import '../services/journal_service.dart';

class JournalRepository {
  final JournalService _service;

  JournalRepository(this._service);

  // CREATE: Menyimpan jurnal refleksi baru.
  Future<int> saveJournal(JournalEntry journal) {
    return _service.saveJournal(journal);
  }

  // READ: Membaca seluruh jurnal refleksi.
  Future<List<JournalEntry>> getJournals() {
    return _service.getJournals();
  }

  // READ: Membaca jurnal berdasarkan ID.
  Future<JournalEntry?> getJournalById(int id) {
    return _service.getJournalById(id);
  }

  // UPDATE: Memperbarui jurnal refleksi.
  Future<int> updateJournal(JournalEntry journal) {
    return _service.updateJournal(journal);
  }

  // DELETE: Menghapus jurnal refleksi.
  Future<int> deleteJournal(int id) {
    return _service.deleteJournal(id);
  }
}
