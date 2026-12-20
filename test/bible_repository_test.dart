import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';

void main() {
  const genesis = BibleBook(
    id: 1,
    name: 'Kejadian',
    abbreviation: 'Kej',
    chapterCount: 50,
  );

  const exodus = BibleBook(
    id: 2,
    name: 'Keluaran',
    abbreviation: 'Kel',
    chapterCount: 40,
  );

  const matthew = BibleBook(
    id: 40,
    name: 'Matius',
    abbreviation: 'Mat',
    chapterCount: 28,
  );

  group('BibleRepository', () {
    test('dapat dibuat menggunakan constructor default', () {
      final repository = BibleRepository();

      expect(repository, isA<BibleRepository>());
    });

    test('mendukung dependency injection', () {
      final repository = BibleRepository(booksLoader: () async => [genesis]);

      expect(repository, isA<BibleRepository>());
    });

    test('mengembalikan daftar kitab dari loader', () async {
      final repository = BibleRepository(
        booksLoader: () async => [genesis, exodus, matthew],
      );

      final books = await repository.getBooks();

      expect(books.length, 3);
      expect(books, [genesis, exodus, matthew]);
    });

    test('mempertahankan seluruh informasi kitab', () async {
      final repository = BibleRepository(booksLoader: () async => [genesis]);

      final books = await repository.getBooks();

      expect(books.first.id, 1);
      expect(books.first.name, 'Kejadian');
      expect(books.first.abbreviation, 'Kej');
      expect(books.first.chapterCount, 50);
    });

    test('mempertahankan urutan kitab dari loader', () async {
      final repository = BibleRepository(
        booksLoader: () async => [matthew, genesis, exodus],
      );

      final books = await repository.getBooks();

      expect(books.map((book) => book.id).toList(), [40, 1, 2]);
    });

    test('mengembalikan daftar kosong jika loader kosong', () async {
      final repository = BibleRepository(booksLoader: () async => []);

      final books = await repository.getBooks();

      expect(books, isEmpty);
    });

    test('meneruskan exception dari loader', () async {
      final error = StateError('Database tidak tersedia.');

      final repository = BibleRepository(booksLoader: () async => throw error);

      await expectLater(repository.getBooks(), throwsA(same(error)));
    });

    test('mengembalikan daftar kitab yang immutable', () async {
      final repository = BibleRepository(booksLoader: () async => [genesis]);

      final books = await repository.getBooks();

      expect(() => books.add(exodus), throwsUnsupportedError);

      expect(() => books.removeAt(0), throwsUnsupportedError);

      expect(() => books[0] = matthew, throwsUnsupportedError);

      expect(books, [genesis]);
    });

    test('hasil repository tidak terpengaruh perubahan sumber', () async {
      final source = <BibleBook>[genesis];

      final repository = BibleRepository(booksLoader: () async => source);

      final books = await repository.getBooks();

      source.add(exodus);

      expect(source.length, 2);
      expect(books.length, 1);
      expect(books.first, genesis);
    });

    test('memanggil loader pada setiap permintaan data', () async {
      var callCount = 0;

      final repository = BibleRepository(
        booksLoader: () async {
          callCount++;

          return [genesis];
        },
      );

      expect(callCount, 0);

      await repository.getBooks();
      expect(callCount, 1);

      await repository.getBooks();
      expect(callCount, 2);

      await repository.getBooks();
      expect(callCount, 3);
    });
  });
}
