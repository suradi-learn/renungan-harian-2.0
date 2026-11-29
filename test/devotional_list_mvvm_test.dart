import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_list_viewmodel.dart';

import 'devotional_mvvm_test.dart' show FakeDevotionalService;

// Membuat data renungan untuk pengujian US-02
Devotional createDevotional({
  required int id,
  required int month,
  required int day,
}) {
  return Devotional(
    id: id,
    title: 'Renungan $day/$month',
    verseReference: 'Amsal 3:5',
    verseText: 'Ayat untuk pengujian.',
    content: 'Isi renungan untuk pengujian.',
    closing: 'Tetap percaya kepada Tuhan.',
    month: month,
    day: day,
  );
}

// Service untuk pengujian retry
class RetryListDevotionalService extends FakeDevotionalService {
  int requestCount = 0;

  RetryListDevotionalService({required super.data});

  @override
  Future<List<Devotional>> getDevotionals() async {
    requestCount++;

    if (requestCount == 1) {
      throw Exception('Simulasi kegagalan API');
    }

    return data;
  }
}

// Service untuk pengujian permintaan bersamaan
class DelayedDevotionalService extends FakeDevotionalService {
  int requestCount = 0;

  final completer = Completer<List<Devotional>>();

  @override
  Future<List<Devotional>> getDevotionals() {
    requestCount++;

    return completer.future;
  }
}

void main() {
  final testDate = DateTime(2026, 11, 28);

  final today = createDevotional(id: 1, month: 11, day: 28);

  final yesterday = createDevotional(id: 2, month: 11, day: 27);

  final twoDaysAgo = createDevotional(id: 3, month: 11, day: 26);

  final nextDate = createDevotional(id: 4, month: 11, day: 29);

  group('US-02 Devotional Repository', () {
    // TEST 1
    test('Renungan hari ini tidak masuk daftar', () async {
      final repository = DevotionalRepository(
        FakeDevotionalService(data: [today, yesterday]),
      );

      final result = await repository.getPreviousDevotionals(date: testDate);

      expect(result.map((item) => item.id), [2]);
    });

    // TEST 2
    test('Daftar diurutkan berdasarkan tanggal sebelumnya', () async {
      final repository = DevotionalRepository(
        FakeDevotionalService(data: [nextDate, twoDaysAgo, today, yesterday]),
      );

      final result = await repository.getPreviousDevotionals(date: testDate);

      expect(result.map((item) => item.id), [2, 3, 4]);
    });

    // TEST 3
    test('Pengurutan tetap benar saat pergantian tahun', () async {
      final january1 = createDevotional(id: 10, month: 1, day: 1);

      final december31 = createDevotional(id: 11, month: 12, day: 31);

      final december30 = createDevotional(id: 12, month: 12, day: 30);

      final repository = DevotionalRepository(
        FakeDevotionalService(data: [december30, january1, december31]),
      );

      final result = await repository.getPreviousDevotionals(
        date: DateTime(2026, 1, 2),
      );

      expect(result.map((item) => item.id), [10, 11, 12]);
    });

    // TEST 4
    test('Tanggal 29 Februari tetap tersedia', () async {
      final february29 = createDevotional(id: 20, month: 2, day: 29);

      final february28 = createDevotional(id: 21, month: 2, day: 28);

      final repository = DevotionalRepository(
        FakeDevotionalService(data: [february28, february29]),
      );

      final result = await repository.getPreviousDevotionals(
        date: DateTime(2026, 3, 1),
      );

      expect(result.map((item) => item.id), [20, 21]);
    });

    // TEST 5
    test('Tanggal tidak valid dikeluarkan dari daftar', () async {
      final repository = DevotionalRepository(
        FakeDevotionalService(
          data: [
            yesterday,
            createDevotional(id: 30, month: 13, day: 1),
            createDevotional(id: 31, month: 2, day: 30),
            createDevotional(id: 32, month: 4, day: 31),
            createDevotional(id: 33, month: 11, day: 0),
          ],
        ),
      );

      final result = await repository.getPreviousDevotionals(date: testDate);

      expect(result.map((item) => item.id), [2]);
    });

    // TEST 6
    test('Mengembalikan daftar kosong jika data tidak tersedia', () async {
      final repository = DevotionalRepository(FakeDevotionalService());

      final result = await repository.getPreviousDevotionals(date: testDate);

      expect(result, isEmpty);
    });

    // TEST 7
    test('Repository meneruskan exception ketika API gagal', () async {
      final repository = DevotionalRepository(
        FakeDevotionalService(shouldFail: true),
      );

      await expectLater(
        repository.getPreviousDevotionals(date: testDate),
        throwsException,
      );
    });
  });

  group('US-02 Devotional List ViewModel', () {
    // TEST 1
    test('State awal adalah initial', () {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      expect(viewModel.state, DevotionalListState.initial);

      expect(viewModel.devotionals, isEmpty);
      expect(viewModel.errorMessage, isNull);
    });

    // TEST 2
    test('State berubah dari loading menjadi success', () async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(
          FakeDevotionalService(data: [today, twoDaysAgo, yesterday]),
        ),
      );

      addTearDown(viewModel.dispose);

      final states = <DevotionalListState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(states, [
        DevotionalListState.loading,
        DevotionalListState.success,
      ]);

      expect(viewModel.devotionals.map((item) => item.id), [2, 3]);
    });

    // TEST 3
    test('State menjadi empty ketika data tidak tersedia', () async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(viewModel.state, DevotionalListState.empty);

      expect(viewModel.devotionals, isEmpty);
    });

    // TEST 4
    test('State menjadi error ketika API gagal', () async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService(shouldFail: true)),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(viewModel.state, DevotionalListState.error);

      expect(viewModel.errorMessage, 'Gagal mengambil daftar renungan.');

      expect(viewModel.devotionals, isEmpty);
    });

    // TEST 5
    test('Retry berhasil setelah kegagalan API', () async {
      final service = RetryListDevotionalService(data: [yesterday]);

      final viewModel = DevotionalListViewModel(DevotionalRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(viewModel.state, DevotionalListState.error);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(viewModel.state, DevotionalListState.success);

      expect(viewModel.devotionals.length, 1);
      expect(viewModel.errorMessage, isNull);
      expect(service.requestCount, 2);
    });

    // TEST 6
    test('Daftar renungan tidak dapat dimodifikasi langsung', () async {
      final viewModel = DevotionalListViewModel(
        DevotionalRepository(FakeDevotionalService(data: [yesterday])),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(
        () => viewModel.devotionals.add(twoDaysAgo),
        throwsUnsupportedError,
      );

      expect(viewModel.devotionals.length, 1);
    });

    // TEST 7
    test('Mencegah permintaan data secara bersamaan', () async {
      final service = DelayedDevotionalService();

      final viewModel = DevotionalListViewModel(DevotionalRepository(service));

      addTearDown(viewModel.dispose);

      final firstRequest = viewModel.loadPreviousDevotionals(date: testDate);

      await viewModel.loadPreviousDevotionals(date: testDate);

      expect(service.requestCount, 1);

      expect(viewModel.state, DevotionalListState.loading);

      service.completer.complete([yesterday]);

      await firstRequest;

      expect(viewModel.state, DevotionalListState.success);

      expect(viewModel.devotionals.length, 1);
    });
  });
}
