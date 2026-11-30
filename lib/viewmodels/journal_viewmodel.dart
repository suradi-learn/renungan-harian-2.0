import 'package:flutter/foundation.dart';

import '../models/journal_entry.dart';
import '../repositories/journal_repository.dart';

enum JournalState { initial, loading, saving, success, empty, error }

class JournalViewModel extends ChangeNotifier {
  final JournalRepository _repository;

  JournalViewModel(this._repository);

  JournalState _state = JournalState.initial;

  List<JournalEntry> _journals = [];

  JournalEntry? _selectedJournal;

  String? _errorMessage;

  int? _lastSavedId;

  bool _isDisposed = false;

  // GETTERS

  JournalState get state => _state;

  List<JournalEntry> get journals => List.unmodifiable(_journals);

  JournalEntry? get selectedJournal => _selectedJournal;

  String? get errorMessage => _errorMessage;

  int? get lastSavedId => _lastSavedId;

  bool get isLoading => _state == JournalState.loading;

  bool get isSaving => _state == JournalState.saving;

  bool get isBusy => isLoading || isSaving;

  // STATE MANAGEMENT

  void _setState(JournalState state) {
    if (_isDisposed) return;

    _state = state;

    notifyListeners();
  }

  void _setError(String message) {
    if (_isDisposed) return;

    _errorMessage = message;

    _setState(JournalState.error);
  }

  // VALIDASI INPUT

  bool _validateInput(String title, String content) {
    if (title.trim().isEmpty) {
      _setError('Judul refleksi wajib diisi.');

      return false;
    }

    if (content.trim().isEmpty) {
      _setError('Isi refleksi wajib diisi.');

      return false;
    }

    return true;
  }

  // CREATE: Membuat jurnal refleksi baru.

  Future<bool> createJournal({
    int? devotionalId,
    required String title,
    required String content,
  }) async {
    if (_isDisposed || isBusy) return false;

    _errorMessage = null;
    _lastSavedId = null;

    if (!_validateInput(title, content)) {
      return false;
    }

    _setState(JournalState.saving);

    try {
      final now = DateTime.now();

      final journal = JournalEntry(
        devotionalId: devotionalId,
        title: title.trim(),
        content: content.trim(),
        createdAt: now,
        updatedAt: now,
      );

      final id = await _repository.saveJournal(journal);

      if (_isDisposed) return false;

      if (id <= 0) {
        throw StateError('Jurnal gagal disimpan.');
      }

      final savedJournal = JournalEntry(
        id: id,
        devotionalId: journal.devotionalId,
        title: journal.title,
        content: journal.content,
        createdAt: journal.createdAt,
        updatedAt: journal.updatedAt,
      );

      _lastSavedId = id;

      _selectedJournal = savedJournal;

      _journals = [savedJournal, ..._journals.where((item) => item.id != id)];

      _setState(JournalState.success);

      return true;
    } catch (error) {
      if (_isDisposed) return false;

      debugPrint('JournalViewModel Create Error: $error');

      _setError('Gagal menyimpan jurnal refleksi.');

      return false;
    }
  }

  // READ: Membaca seluruh jurnal.

  Future<void> loadJournals() async {
    if (_isDisposed || isBusy) return;

    _errorMessage = null;

    _setState(JournalState.loading);

    try {
      final results = await _repository.getJournals();

      if (_isDisposed) return;

      _journals = results;

      _setState(_journals.isEmpty ? JournalState.empty : JournalState.success);
    } catch (error) {
      if (_isDisposed) return;

      debugPrint('JournalViewModel Read Error: $error');

      _setError('Gagal memuat daftar jurnal.');
    }
  }

  // READ: Membaca jurnal berdasarkan ID.

  Future<void> loadJournalById(int id) async {
    if (_isDisposed || isBusy) return;

    _errorMessage = null;
    _selectedJournal = null;

    _setState(JournalState.loading);

    try {
      final journal = await _repository.getJournalById(id);

      if (_isDisposed) return;

      _selectedJournal = journal;

      _setState(journal == null ? JournalState.empty : JournalState.success);
    } catch (error) {
      if (_isDisposed) return;

      debugPrint('JournalViewModel Read by ID Error: $error');

      _setError('Gagal memuat jurnal refleksi.');
    }
  }

  // UPDATE: Memperbarui jurnal refleksi.

  Future<bool> updateJournal({
    required int id,
    required String title,
    required String content,
  }) async {
    if (_isDisposed || isBusy) return false;

    _errorMessage = null;

    if (!_validateInput(title, content)) {
      return false;
    }

    _setState(JournalState.saving);

    try {
      final originalJournal = await _repository.getJournalById(id);

      if (_isDisposed) return false;

      if (originalJournal == null) {
        _setError('Jurnal tidak ditemukan.');

        return false;
      }

      final updatedJournal = JournalEntry(
        id: originalJournal.id,
        devotionalId: originalJournal.devotionalId,
        title: title.trim(),
        content: content.trim(),
        createdAt: originalJournal.createdAt,
        updatedAt: DateTime.now(),
      );

      final affectedRows = await _repository.updateJournal(updatedJournal);

      if (_isDisposed) return false;

      if (affectedRows != 1) {
        _setError('Jurnal gagal diperbarui.');

        return false;
      }

      final savedJournal = await _repository.getJournalById(id);

      if (_isDisposed) return false;

      _selectedJournal = savedJournal ?? updatedJournal;

      _journals = _journals.map((journal) {
        return journal.id == id ? _selectedJournal! : journal;
      }).toList();

      _setState(JournalState.success);

      return true;
    } catch (error) {
      if (_isDisposed) return false;

      debugPrint('JournalViewModel Update Error: $error');

      _setError('Gagal memperbarui jurnal refleksi.');

      return false;
    }
  }

  // DELETE: Menghapus jurnal refleksi.

  Future<bool> deleteJournal(int id) async {
    if (_isDisposed || isBusy) return false;

    _errorMessage = null;

    _setState(JournalState.saving);

    try {
      final affectedRows = await _repository.deleteJournal(id);

      if (_isDisposed) return false;

      if (affectedRows != 1) {
        _setError('Jurnal tidak ditemukan atau gagal dihapus.');

        return false;
      }

      _journals = _journals.where((journal) => journal.id != id).toList();

      if (_selectedJournal?.id == id) {
        _selectedJournal = null;
      }

      _setState(JournalState.success);

      return true;
    } catch (error) {
      if (_isDisposed) return false;

      debugPrint('JournalViewModel Delete Error: $error');

      _setError('Gagal menghapus jurnal refleksi.');

      return false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    super.dispose();
  }
}
