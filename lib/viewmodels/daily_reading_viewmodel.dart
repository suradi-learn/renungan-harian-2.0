import 'package:flutter/foundation.dart';

import '../models/bible_book.dart';
import '../models/bible_reading_plan.dart';
import '../repositories/bible_repository.dart';
import '../repositories/bible_reading_progress_repository.dart';

enum DailyReadingState { initial, loading, success, empty, error }

class DailyReadingViewModel extends ChangeNotifier {
  final BibleRepository _repository;
  final BibleReadingPlan plan;

  DailyReadingState _state = DailyReadingState.initial;

  Map<int, BibleBook> _books = const {};

  String? _errorMessage;

  bool _isDisposed = false;

  final BibleReadingProgressRepository? progressRepository;

  bool _isCompleted = false;
  DateTime? _completedAt;

  bool _isProgressLoaded = false;
  bool _isProgressLoading = false;
  bool _isSavingProgress = false;

  String? _progressErrorMessage;

  DailyReadingViewModel(
    this._repository, {
    required this.plan,
    this.progressRepository,
  });

  DailyReadingState get state => _state;

  String? get errorMessage => _errorMessage;

  bool get isLoading => _state == DailyReadingState.loading;

  int get day => plan.day;

  int get totalChapters => plan.totalChapters;

  int get totalVerses => plan.totalVerses;

  List<BibleReadingChapter> get oldTestament => plan.oldTestament;

  List<BibleReadingChapter> get newTestament => plan.newTestament;

  bool get hasNewTestament => plan.hasNewTestament;

  Map<int, BibleBook> get books => _books;

  /// Mengambil informasi kitab berdasarkan ID kitab.
  BibleBook? getBookById(int bookId) {
    return _books[bookId];
  }

  /// Memuat informasi kitab untuk bacaan harian.
  Future<void> loadBooks() async {
    if (_isDisposed || isLoading) return;

    _state = DailyReadingState.loading;
    _errorMessage = null;
    _books = const {};

    notifyListeners();

    try {
      final result = await _repository.getBooks();

      if (_isDisposed) return;

      if (result.isEmpty) {
        _state = DailyReadingState.empty;
        notifyListeners();
        return;
      }

      final bookMap = <int, BibleBook>{};

      for (final book in result) {
        if (bookMap.containsKey(book.id)) {
          throw FormatException('Terdapat duplikasi ID kitab: ${book.id}.');
        }

        bookMap[book.id] = book;
      }

      final readings = [...plan.oldTestament, ...plan.newTestament];

      for (final reading in readings) {
        final book = bookMap[reading.book];

        if (book == null) {
          throw FormatException(
            'Kitab dengan ID ${reading.book} tidak ditemukan.',
          );
        }

        if (reading.chapter < 1 || reading.chapter > book.chapterCount) {
          throw FormatException(
            'Nomor pasal tidak valid: '
            '${book.name} ${reading.chapter}.',
          );
        }
      }

      _books = Map<int, BibleBook>.unmodifiable(bookMap);

      _state = DailyReadingState.success;
    } catch (error) {
      if (_isDisposed) return;

      _books = const {};

      _errorMessage = 'Gagal memuat daftar kitab Alkitab.';

      _state = DailyReadingState.error;

      debugPrint('DailyReadingViewModel: $error');
    }

    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Mengetahui ketersediaan fitur penyelesaian bacaan.
  bool get hasProgressRepository => progressRepository != null;

  // Status penyelesaian bacaan.
  bool get isCompleted => _isCompleted;

  // Waktu penyelesaian bacaan.
  DateTime? get completedAt => _completedAt;

  // Status keberhasilan pembacaan progress.
  bool get isProgressLoaded => _isProgressLoaded;

  // Status pembacaan progress.
  bool get isProgressLoading => _isProgressLoading;

  // Status penyimpanan progress.
  bool get isSavingProgress => _isSavingProgress;

  // Pesan kesalahan progress.
  String? get progressErrorMessage => _progressErrorMessage;

  // Menentukan apakah tombol penyelesaian dapat digunakan.
  bool get canToggleCompletion =>
      !_isDisposed &&
      hasProgressRepository &&
      _isProgressLoaded &&
      !_isProgressLoading &&
      !_isSavingProgress;

  // Memuat status penyelesaian bacaan dari database.
  Future<void> loadProgress() async {
    final repository = progressRepository;

    if (_isDisposed ||
        repository == null ||
        _isProgressLoading ||
        _isSavingProgress) {
      return;
    }

    _isProgressLoading = true;
    _isProgressLoaded = false;
    _progressErrorMessage = null;

    notifyListeners();

    try {
      final progress = await repository.getProgressByDay(day);

      if (_isDisposed) return;

      _isCompleted = progress.isCompleted;
      _completedAt = progress.completedAt;
      _isProgressLoaded = true;
    } catch (error) {
      if (_isDisposed) return;

      _progressErrorMessage = 'Gagal memuat status penyelesaian bacaan.';

      debugPrint('DailyReadingViewModel loadProgress: $error');
    } finally {
      _isProgressLoading = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  // Mengubah status penyelesaian bacaan harian.
  Future<bool> toggleCompletion() async {
    final repository = progressRepository;

    if (repository == null || !canToggleCompletion) {
      return false;
    }

    _isSavingProgress = true;
    _progressErrorMessage = null;

    final targetCompleted = !_isCompleted;

    notifyListeners();

    try {
      if (targetCompleted) {
        await repository.markCompleted(day);
      } else {
        await repository.markIncomplete(day);
      }

      if (_isDisposed) return false;

      final progress = await repository.getProgressByDay(day);

      if (_isDisposed) return false;

      _isCompleted = progress.isCompleted;
      _completedAt = progress.completedAt;
      _isProgressLoaded = true;

      return true;
    } catch (error) {
      if (_isDisposed) return false;

      // Memuat ulang status diperlukan jika operasi database gagal.
      _isProgressLoaded = false;

      _progressErrorMessage = 'Gagal memperbarui status penyelesaian bacaan.';

      debugPrint('DailyReadingViewModel toggleCompletion: $error');

      return false;
    } finally {
      _isSavingProgress = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
