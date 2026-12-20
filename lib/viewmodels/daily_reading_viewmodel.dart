import 'package:flutter/foundation.dart';

import '../models/bible_book.dart';
import '../models/bible_reading_plan.dart';
import '../repositories/bible_repository.dart';

enum DailyReadingState { initial, loading, success, empty, error }

class DailyReadingViewModel extends ChangeNotifier {
  final BibleRepository _repository;
  final BibleReadingPlan plan;

  DailyReadingState _state = DailyReadingState.initial;

  Map<int, BibleBook> _books = const {};

  String? _errorMessage;

  bool _isDisposed = false;

  DailyReadingViewModel(this._repository, {required this.plan});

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

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
