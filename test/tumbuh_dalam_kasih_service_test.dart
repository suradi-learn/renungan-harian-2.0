import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/services/tumbuh_dalam_kasih_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TumbuhDalamKasihService service;

  setUp(() {
    service = TumbuhDalamKasihService();
  });

  group('US-03 Tumbuh dalam Kasih Service', () {
    // TEST 1
    test('Service berhasil membaca 53 postingan', () async {
      final postingan = await service.getPostingan();

      expect(postingan.length, 53);
    });

    // TEST 2
    test('Postingan terbaru memiliki data yang benar', () async {
      final postingan = await service.getPostingan();
      final firstPost = postingan.first;

      expect(firstPost.id, 1);
      expect(firstPost.tanggalUtc, '2026-11-01');
      expect(firstPost.referensiAyat, 'Titus 2:11-12');
      expect(
        firstPost.gambarAsset,
        'assets/images/tumbuh_dalam_kasih/janji53.png',
      );
    });

    // TEST 3
    test('Postingan terlama memiliki data yang benar', () async {
      final postingan = await service.getPostingan();
      final lastPost = postingan.last;

      expect(lastPost.id, 53);
      expect(lastPost.tanggalUtc, '2026-09-06');
      expect(lastPost.referensiAyat, 'Amsal 29:25');
      expect(
        lastPost.gambarAsset,
        'assets/images/tumbuh_dalam_kasih/janji01.png',
      );
    });

    // TEST 4
    test('Postingan diurutkan dari terbaru ke terlama', () async {
      final postingan = await service.getPostingan();

      for (int i = 0; i < postingan.length - 1; i++) {
        final currentDate = DateTime.parse(postingan[i].tanggalUtc);

        final nextDate = DateTime.parse(postingan[i + 1].tanggalUtc);

        expect(currentDate.isBefore(nextDate), isFalse);
      }
    });

    // TEST 5
    test('Seluruh postingan memiliki ID unik', () async {
      final postingan = await service.getPostingan();

      final uniqueIds = postingan.map((post) => post.id).toSet();

      expect(uniqueIds.length, postingan.length);
    });

    // TEST 6
    test('Seluruh postingan memiliki data penting yang lengkap', () async {
      final postingan = await service.getPostingan();

      for (final post in postingan) {
        expect(post.tanggalUtc.trim(), isNotEmpty);
        expect(post.refleksi.trim(), isNotEmpty);
        expect(post.referensiAyat.trim(), isNotEmpty);
        expect(post.gambarAsset.trim(), isNotEmpty);
      }
    });

    // TEST 7
    test('Seluruh postingan memiliki path gambar unik', () async {
      final postingan = await service.getPostingan();

      final uniqueImagePaths = postingan
          .map((post) => post.gambarAsset)
          .toSet();

      expect(uniqueImagePaths.length, 53);
    });

    // TEST 8
    test('Flutter berhasil membaca seluruh 53 aset gambar', () async {
      final postingan = await service.getPostingan();

      for (final post in postingan) {
        final imageData = await rootBundle.load(post.gambarAsset);

        expect(
          imageData.lengthInBytes,
          greaterThan(0),
          reason: 'Aset gambar: ${post.gambarAsset}',
        );
      }
    });

    // TEST 9
    test('Aset terdiri dari 52 PNG dan 1 JPEG', () async {
      final postingan = await service.getPostingan();

      final pngImages = postingan.where(
        (post) => post.gambarAsset.endsWith('.png'),
      );

      final jpegImages = postingan.where(
        (post) => post.gambarAsset.endsWith('.jpeg'),
      );

      expect(pngImages.length, 52);
      expect(jpegImages.length, 1);

      expect(
        jpegImages.single.gambarAsset,
        'assets/images/tumbuh_dalam_kasih/janji24.jpeg',
      );

      final imageData = await rootBundle.load(jpegImages.single.gambarAsset);

      expect(imageData.lengthInBytes, greaterThan(0));
    });
  });
}
