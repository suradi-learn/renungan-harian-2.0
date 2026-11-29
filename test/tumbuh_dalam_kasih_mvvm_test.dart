import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/models/tumbuh_dalam_kasih.dart';
import 'package:renungan_harian_flutter/repositories/tumbuh_dalam_kasih_repository.dart';
import 'package:renungan_harian_flutter/services/tumbuh_dalam_kasih_service.dart';
import 'package:renungan_harian_flutter/viewmodels/tumbuh_dalam_kasih_viewmodel.dart';

// Data simulasi untuk pengujian US-03.
const samplePostingan = TumbuhDalamKasih(
  id: 1,
  tanggalUtc: '2026-11-01',
  judul: 'Bertumbuh dalam Kasih',
  refleksi: 'Kasih Tuhan menuntun kita setiap hari.',
  referensiAyat: 'Titus 2:11-12',
  gambarAsset: 'assets/images/tumbuh_dalam_kasih/janji53.png',
);

const samplePostinganKedua = TumbuhDalamKasih(
  id: 2,
  tanggalUtc: '2026-10-31',
  judul: 'Hidup dalam Pengharapan',
  refleksi: 'Tuhan selalu menyertai perjalanan hidup kita.',
  referensiAyat: 'Roma 15:13',
  gambarAsset: 'assets/images/tumbuh_dalam_kasih/janji52.png',
);

Map<String, dynamic> createSampleJson() {
  return {
    'id': 1,
    'tanggal_utc': '2026-11-01',
    'judul': 'Bertumbuh dalam Kasih',
    'refleksi': 'Kasih Tuhan menuntun kita setiap hari.',
    'referensi_ayat': 'Titus 2:11-12',
    'gambar_asset': 'assets/images/tumbuh_dalam_kasih/janji53.png',
  };
}

class FakeTumbuhDalamKasihService extends TumbuhDalamKasihService {
  final List<TumbuhDalamKasih> data;
  final bool shouldFail;

  int requestCount = 0;

  FakeTumbuhDalamKasihService({this.data = const [], this.shouldFail = false});

  @override
  Future<List<TumbuhDalamKasih>> getPostingan() async {
    requestCount++;

    if (shouldFail) {
      throw Exception('Simulasi kegagalan Service');
    }

    return data;
  }
}

class DelayedTumbuhDalamKasihService extends FakeTumbuhDalamKasihService {
  final Completer<List<TumbuhDalamKasih>> completer =
      Completer<List<TumbuhDalamKasih>>();

  @override
  Future<List<TumbuhDalamKasih>> getPostingan() {
    requestCount++;

    return completer.future;
  }
}

class RetryTumbuhDalamKasihService extends FakeTumbuhDalamKasihService {
  @override
  Future<List<TumbuhDalamKasih>> getPostingan() async {
    requestCount++;

    if (requestCount == 1) {
      throw Exception('Simulasi kegagalan pertama');
    }

    return [samplePostingan];
  }
}

class ReloadTumbuhDalamKasihService extends FakeTumbuhDalamKasihService {
  @override
  Future<List<TumbuhDalamKasih>> getPostingan() async {
    requestCount++;

    if (requestCount == 1) {
      return [samplePostingan];
    }

    return [samplePostinganKedua];
  }
}

void main() {
  group('US-03 Tumbuh dalam Kasih Model', () {
    // TEST 1
    test('Constructor menghasilkan objek dengan atribut yang benar', () {
      expect(samplePostingan.id, 1);
      expect(samplePostingan.tanggalUtc, '2026-11-01');
      expect(samplePostingan.judul, 'Bertumbuh dalam Kasih');

      expect(
        samplePostingan.refleksi,
        'Kasih Tuhan menuntun kita setiap hari.',
      );

      expect(samplePostingan.referensiAyat, 'Titus 2:11-12');

      expect(
        samplePostingan.gambarAsset,
        'assets/images/tumbuh_dalam_kasih/janji53.png',
      );
    });

    // TEST 2
    test('fromJson berhasil mengonversi seluruh atribut', () {
      final json = createSampleJson();

      final post = TumbuhDalamKasih.fromJson(json);

      expect(post.id, samplePostingan.id);
      expect(post.tanggalUtc, samplePostingan.tanggalUtc);
      expect(post.judul, samplePostingan.judul);
      expect(post.refleksi, samplePostingan.refleksi);
      expect(post.referensiAyat, samplePostingan.referensiAyat);
      expect(post.gambarAsset, samplePostingan.gambarAsset);
    });

    // TEST 3
    test('fromJson mendukung atribut judul_sementara', () {
      final json = createSampleJson();

      json.remove('judul');

      json['judul_sementara'] = 'Judul dari Instagram';

      final post = TumbuhDalamKasih.fromJson(json);

      expect(post.judul, 'Judul dari Instagram');
    });

    // TEST 4
    test('fromJson memprioritaskan atribut judul', () {
      final json = createSampleJson();

      json['judul_sementara'] = 'Judul Sementara';

      final post = TumbuhDalamKasih.fromJson(json);

      expect(post.judul, 'Bertumbuh dalam Kasih');
    });

    // TEST 5
    test('Judul menjadi string kosong jika tidak tersedia', () {
      final json = createSampleJson();

      json.remove('judul');

      final post = TumbuhDalamKasih.fromJson(json);

      expect(post.judul, isEmpty);
    });

    // TEST 6
    test('Atribut teks opsional menggunakan string kosong', () {
      final json = createSampleJson();

      json.remove('refleksi');
      json.remove('referensi_ayat');
      json.remove('gambar_asset');

      final post = TumbuhDalamKasih.fromJson(json);

      expect(post.refleksi, isEmpty);
      expect(post.referensiAyat, isEmpty);
      expect(post.gambarAsset, isEmpty);
    });

    // TEST 7
    test('toJson menghasilkan struktur JSON yang benar', () {
      final json = samplePostingan.toJson();

      expect(json, equals(createSampleJson()));
    });

    // TEST 8
    test('Round-trip serialization mempertahankan seluruh atribut', () {
      final json = samplePostingan.toJson();

      final restoredPost = TumbuhDalamKasih.fromJson(json);

      expect(restoredPost.id, samplePostingan.id);

      expect(restoredPost.tanggalUtc, samplePostingan.tanggalUtc);

      expect(restoredPost.judul, samplePostingan.judul);

      expect(restoredPost.refleksi, samplePostingan.refleksi);

      expect(restoredPost.referensiAyat, samplePostingan.referensiAyat);

      expect(restoredPost.gambarAsset, samplePostingan.gambarAsset);
    });
  });

  group('US-03 Tumbuh dalam Kasih Repository', () {
    // TEST 1
    test('Repository berhasil mengembalikan satu postingan', () async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final repository = TumbuhDalamKasihRepository(service);

      final result = await repository.getPostingan();

      expect(result.length, 1);
      expect(result.first.id, samplePostingan.id);
      expect(result.first.judul, samplePostingan.judul);
      expect(result.first.refleksi, samplePostingan.refleksi);
    });

    // TEST 2
    test('Repository berhasil mengembalikan beberapa postingan', () async {
      final service = FakeTumbuhDalamKasihService(
        data: [samplePostingan, samplePostinganKedua],
      );

      final repository = TumbuhDalamKasihRepository(service);

      final result = await repository.getPostingan();

      expect(result.length, 2);

      expect(result.map((post) => post.id).toList(), [1, 2]);

      expect(result, equals([samplePostingan, samplePostinganKedua]));
    });

    // TEST 3
    test('Repository mengembalikan List kosong jika tidak ada data', () async {
      final service = FakeTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final result = await repository.getPostingan();

      expect(result, isEmpty);
    });

    // TEST 4
    test('Repository meneruskan exception dari Service', () async {
      final service = FakeTumbuhDalamKasihService(shouldFail: true);

      final repository = TumbuhDalamKasihRepository(service);

      await expectLater(repository.getPostingan(), throwsA(isA<Exception>()));
    });

    // TEST 5
    test('Repository memanggil Service tepat satu kali', () async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final repository = TumbuhDalamKasihRepository(service);

      expect(service.requestCount, 0);

      await repository.getPostingan();

      expect(service.requestCount, 1);
    });
  });

  group('US-03 Tumbuh dalam Kasih ViewModel', () {
    // TEST 1
    test('ViewModel memiliki initial state yang benar', () {
      final service = FakeTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      expect(viewModel.state, TumbuhDalamKasihState.initial);

      expect(viewModel.postingan, isEmpty);
      expect(viewModel.errorMessage, isNull);
      expect(service.requestCount, 0);
    });

    // TEST 2
    test('State berubah menjadi loading saat mengambil data', () async {
      final service = DelayedTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      final future = viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.loading);

      expect(viewModel.postingan, isEmpty);
      expect(viewModel.errorMessage, isNull);

      service.completer.complete([samplePostingan]);

      await future;
    });

    // TEST 3
    test('State berubah menjadi success ketika data tersedia', () async {
      final service = FakeTumbuhDalamKasihService(
        data: [samplePostingan, samplePostinganKedua],
      );

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.success);

      expect(viewModel.postingan.length, 2);

      expect(
        viewModel.postingan,
        equals([samplePostingan, samplePostinganKedua]),
      );

      expect(viewModel.errorMessage, isNull);
    });

    // TEST 4
    test('State berubah menjadi empty ketika data kosong', () async {
      final service = FakeTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.empty);

      expect(viewModel.postingan, isEmpty);
      expect(viewModel.errorMessage, isNull);
    });

    // TEST 5
    test('State berubah menjadi error ketika Service gagal', () async {
      final service = FakeTumbuhDalamKasihService(shouldFail: true);

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.error);

      expect(viewModel.postingan, isEmpty);

      expect(viewModel.errorMessage, 'Gagal memuat postingan.');
    });

    // TEST 6
    test('Pengambilan ulang berhasil setelah kegagalan pertama', () async {
      final service = RetryTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.error);

      expect(viewModel.errorMessage, isNotNull);

      await viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.success);

      expect(viewModel.postingan.length, 1);
      expect(viewModel.errorMessage, isNull);
      expect(service.requestCount, 2);
    });

    // TEST 7
    test('Listener menerima notifikasi perubahan state', () async {
      final service = DelayedTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      final states = <TumbuhDalamKasihState>[];

      viewModel.addListener(() {
        states.add(viewModel.state);
      });

      final future = viewModel.loadPostingan();

      service.completer.complete([samplePostingan]);

      await future;

      expect(
        states,
        equals([TumbuhDalamKasihState.loading, TumbuhDalamKasihState.success]),
      );
    });

    // TEST 8
    test('List postingan tidak dapat dimodifikasi dari luar', () async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(
        () => viewModel.postingan.add(samplePostinganKedua),
        throwsUnsupportedError,
      );

      expect(() => viewModel.postingan.clear(), throwsUnsupportedError);

      expect(viewModel.postingan.length, 1);
    });

    // TEST 9
    test('ViewModel mencegah permintaan data bersamaan', () async {
      final service = DelayedTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      final firstRequest = viewModel.loadPostingan();

      final secondRequest = viewModel.loadPostingan();

      expect(service.requestCount, 1);

      expect(viewModel.state, TumbuhDalamKasihState.loading);

      service.completer.complete([samplePostingan]);

      await Future.wait([firstRequest, secondRequest]);

      expect(service.requestCount, 1);

      expect(viewModel.state, TumbuhDalamKasihState.success);
    });

    // TEST 10
    test('ViewModel tidak mengambil data setelah dispose', () async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      viewModel.dispose();

      await viewModel.loadPostingan();

      expect(service.requestCount, 0);
    });

    // TEST 11
    test('Dispose saat loading tidak menyebabkan exception', () async {
      final service = DelayedTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      final future = viewModel.loadPostingan();

      expect(viewModel.state, TumbuhDalamKasihState.loading);

      expect(notificationCount, 1);

      viewModel.dispose();

      service.completer.complete([samplePostingan]);

      await expectLater(future, completes);

      expect(notificationCount, 1);
    });

    // TEST 12
    test('Pengambilan ulang menggantikan data sebelumnya', () async {
      final service = ReloadTumbuhDalamKasihService();

      final repository = TumbuhDalamKasihRepository(service);

      final viewModel = TumbuhDalamKasihViewModel(repository);

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      expect(viewModel.postingan.length, 1);
      expect(viewModel.postingan.first.id, 1);

      await viewModel.loadPostingan();

      expect(viewModel.postingan.length, 1);
      expect(viewModel.postingan.first.id, 2);
      expect(service.requestCount, 2);

      expect(viewModel.state, TumbuhDalamKasihState.success);
    });
  });
}
