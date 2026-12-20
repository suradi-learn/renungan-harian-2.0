import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/bible_book.dart';
import 'package:renungan_harian_flutter/models/bible_reading_plan.dart';
import 'package:renungan_harian_flutter/repositories/bible_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/daily_reading_viewmodel.dart';

void main() {
  const genesis = BibleBook(
    id: 1,
    name: 'Kejadian',
    abbreviation: 'Kej',
    chapterCount: 50,
  );

  const matthew = BibleBook(
    id: 40,
    name: 'Matius',
    abbreviation: 'Mat',
    chapterCount: 28,
  );

  const genesis1 = BibleReadingChapter(book: 1, chapter: 1, verses: 31);

  const genesis2 = BibleReadingChapter(book: 1, chapter: 2, verses: 25);

  const matthew1 = BibleReadingChapter(book: 40, chapter: 1, verses: 25);

  final samplePlan = BibleReadingPlan(
    day: 1,
    totalVerses: 81,
    oldTestament: [genesis1, genesis2],
    newTestament: [matthew1],
  );

  final oldTestamentOnlyPlan = BibleReadingPlan(
    day: 365,
    totalVerses: 31,
    oldTestament: [genesis1],
    newTestament: [],
  );

  DailyReadingViewModel createViewModel({
    BibleBooksLoader? loader,
    BibleReadingPlan? plan,
  }) {
    return DailyReadingViewModel(
      BibleRepository(booksLoader: loader ?? () async => [genesis, matthew]),
      plan: plan ?? samplePlan,
    );
  }

  group('DailyReadingViewModel - Initial State dan Getter', () {
    test('memiliki state initial sebelum loadBooks', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.state, DailyReadingState.initial);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.books, isEmpty);
    });

    test('mengembalikan hari bacaan yang benar', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.day, 1);
    });

    test('mengembalikan jumlah pasal yang benar', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.totalChapters, 3);
    });

    test('mengembalikan jumlah ayat yang benar', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.totalVerses, 81);
    });

    test('mengembalikan daftar bacaan Perjanjian Lama', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.oldTestament.length, 2);
      expect(viewModel.oldTestament, [genesis1, genesis2]);
    });

    test('mengembalikan daftar bacaan Perjanjian Baru', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.newTestament.length, 1);
      expect(viewModel.newTestament, [matthew1]);
    });

    test('mendeteksi ketersediaan Perjanjian Baru', () {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      expect(viewModel.hasNewTestament, isTrue);
    });

    test('mendukung jadwal tanpa Perjanjian Baru', () async {
      final viewModel = createViewModel(
        plan: oldTestamentOnlyPlan,
        loader: () async => [genesis],
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.success);
      expect(viewModel.day, 365);
      expect(viewModel.hasNewTestament, isFalse);
      expect(viewModel.newTestament, isEmpty);
    });
  });

  group('DailyReadingViewModel - State Transition', () {
    test('berubah dari initial ke loading dan success', () async {
      final completer = Completer<List<BibleBook>>();

      final viewModel = createViewModel(loader: () => completer.future);

      addTearDown(viewModel.dispose);

      final states = <DailyReadingState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      expect(viewModel.state, DailyReadingState.initial);

      final future = viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.loading);
      expect(viewModel.isLoading, isTrue);

      completer.complete([genesis, matthew]);

      await future;

      expect(viewModel.state, DailyReadingState.success);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);

      expect(states, [DailyReadingState.loading, DailyReadingState.success]);
    });

    test('berubah dari initial ke loading dan empty', () async {
      final viewModel = createViewModel(loader: () async => []);

      addTearDown(viewModel.dispose);

      final states = <DailyReadingState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.empty);
      expect(viewModel.books, isEmpty);
      expect(viewModel.errorMessage, isNull);

      expect(states, [DailyReadingState.loading, DailyReadingState.empty]);
    });

    test('berubah dari initial ke loading dan error', () async {
      final viewModel = createViewModel(
        loader: () async => throw StateError('Database error'),
      );

      addTearDown(viewModel.dispose);

      final states = <DailyReadingState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
      expect(viewModel.isLoading, isFalse);

      expect(viewModel.errorMessage, 'Gagal memuat daftar kitab Alkitab.');

      expect(states, [DailyReadingState.loading, DailyReadingState.error]);
    });
  });

  group('DailyReadingViewModel - Book Lookup', () {
    test('mengambil informasi kitab berdasarkan ID', () async {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.getBookById(1), genesis);
      expect(viewModel.getBookById(40), matthew);
      expect(viewModel.books.length, 2);
    });

    test('mengembalikan null untuk ID yang tidak tersedia', () async {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.getBookById(999), isNull);
    });

    test('menyediakan Map kitab yang immutable', () async {
      final viewModel = createViewModel();
      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(() => viewModel.books[2] = genesis, throwsUnsupportedError);

      expect(() => viewModel.books.remove(1), throwsUnsupportedError);

      expect(() => viewModel.books.clear(), throwsUnsupportedError);

      expect(viewModel.books.length, 2);
    });
  });

  group('DailyReadingViewModel - Data Validation', () {
    test('menolak duplikasi ID kitab', () async {
      final viewModel = createViewModel(
        loader: () async => [genesis, genesis, matthew],
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
      expect(viewModel.errorMessage, isNotNull);
    });

    test('menolak kitab Perjanjian Lama yang tidak tersedia', () async {
      final viewModel = createViewModel(loader: () async => [matthew]);

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
    });

    test('menolak kitab Perjanjian Baru yang tidak tersedia', () async {
      final viewModel = createViewModel(loader: () async => [genesis]);

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
    });

    test('menolak nomor pasal kurang dari satu', () async {
      final invalidPlan = BibleReadingPlan(
        day: 1,
        totalVerses: 31,
        oldTestament: [
          const BibleReadingChapter(book: 1, chapter: 0, verses: 31),
        ],
        newTestament: [],
      );

      final viewModel = createViewModel(plan: invalidPlan);

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
    });

    test('menolak nomor pasal melebihi jumlah pasal kitab', () async {
      final invalidPlan = BibleReadingPlan(
        day: 1,
        totalVerses: 31,
        oldTestament: [
          const BibleReadingChapter(book: 1, chapter: 51, verses: 31),
        ],
        newTestament: [],
      );

      final viewModel = createViewModel(plan: invalidPlan);

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.books, isEmpty);
    });
  });

  group('DailyReadingViewModel - Retry Mechanism', () {
    test('berhasil melakukan retry setelah error', () async {
      var callCount = 0;

      final viewModel = createViewModel(
        loader: () async {
          callCount++;

          if (callCount == 1) {
            throw StateError('Database error');
          }

          return [genesis, matthew];
        },
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.error);
      expect(viewModel.errorMessage, isNotNull);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.success);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.books.length, 2);
      expect(callCount, 2);
    });

    test('berhasil melakukan retry setelah empty', () async {
      var callCount = 0;

      final viewModel = createViewModel(
        loader: () async {
          callCount++;

          if (callCount == 1) {
            return [];
          }

          return [genesis, matthew];
        },
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.empty);

      await viewModel.loadBooks();

      expect(viewModel.state, DailyReadingState.success);
      expect(viewModel.books.length, 2);
      expect(callCount, 2);
    });
  });

  group('DailyReadingViewModel - Lifecycle Protection', () {
    test('mencegah concurrent loading', () async {
      var callCount = 0;

      final completer = Completer<List<BibleBook>>();

      final viewModel = createViewModel(
        loader: () {
          callCount++;
          return completer.future;
        },
      );

      addTearDown(viewModel.dispose);

      final firstLoad = viewModel.loadBooks();

      expect(viewModel.isLoading, isTrue);

      await viewModel.loadBooks();
      await viewModel.loadBooks();

      expect(callCount, 1);

      completer.complete([genesis, matthew]);

      await firstLoad;

      expect(viewModel.state, DailyReadingState.success);
      expect(callCount, 1);
    });

    test('mencegah loading setelah dispose', () async {
      var callCount = 0;

      final viewModel = createViewModel(
        loader: () async {
          callCount++;
          return [genesis, matthew];
        },
      );

      viewModel.dispose();

      await viewModel.loadBooks();

      expect(callCount, 0);
    });

    test('aman ketika dispose saat loading berlangsung', () async {
      final completer = Completer<List<BibleBook>>();

      final viewModel = createViewModel(loader: () => completer.future);

      var notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      final future = viewModel.loadBooks();

      expect(notificationCount, 1);

      viewModel.dispose();

      completer.complete([genesis, matthew]);

      await future;

      expect(notificationCount, 1);
    });

    test('aman ketika exception terjadi setelah dispose', () async {
      final completer = Completer<List<BibleBook>>();

      final viewModel = createViewModel(loader: () => completer.future);

      var notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      final future = viewModel.loadBooks();

      expect(notificationCount, 1);

      viewModel.dispose();

      completer.completeError(StateError('Database error'));

      await future;

      expect(notificationCount, 1);
    });
  });
}
