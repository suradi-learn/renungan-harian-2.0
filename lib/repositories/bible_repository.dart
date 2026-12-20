import '../models/bible_book.dart';
import '../services/bible_database_service.dart';

typedef BibleBooksLoader = Future<List<BibleBook>> Function();

class BibleRepository {
  final BibleBooksLoader _booksLoader;

  BibleRepository({BibleBooksLoader? booksLoader})
    : _booksLoader = booksLoader ?? BibleDatabaseService.getBooks;

  /// Mengambil seluruh daftar kitab Alkitab.
  Future<List<BibleBook>> getBooks() async {
    final books = await _booksLoader();

    return List<BibleBook>.unmodifiable(books);
  }
}
