import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/services/favorite_service.dart';

const firstDevotional = Devotional(
  id: 1,
  title: 'Percaya kepada Tuhan',
  verseReference: 'Amsal 3:5',
  verseText: 'Percayalah kepada TUHAN.',
  content: 'Isi renungan pertama.',
  closing: 'Tetap percaya kepada Tuhan.',
  month: 11,
  day: 26,
);

const secondDevotional = Devotional(
  id: 2,
  title: 'Hidup dalam Kasih',
  verseReference: '1 Yohanes 4:7',
  verseText: 'Marilah kita saling mengasihi.',
  content: 'Isi renungan kedua.',
  closing: 'Hiduplah dalam kasih.',
  month: 11,
  day: 27,
);

void main() {
  late Directory tempDirectory;
  late String databasePath;
  late FavoriteService service;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('favorite_test_');

    databasePath = p.join(tempDirectory.path, FavoriteService.databaseName);

    service = FavoriteService(databasePath: databasePath);
  });

  tearDown(() async {
    await service.closeDatabase();

    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('US-13 Favorite SQLite Service', () {
    test('FT-01 Menyimpan seluruh data renungan', () async {
      expect(await service.getFavorites(), isEmpty);

      await service.saveFavorite(firstDevotional);

      final favorites = await service.getFavorites();

      expect(favorites, hasLength(1));

      expect(favorites.single.toJson(), firstDevotional.toJson());

      expect(await service.isFavorite(firstDevotional.id), isTrue);
    });

    test('FT-02 Mencegah duplikasi favorit', () async {
      await service.saveFavorite(firstDevotional);
      await service.saveFavorite(firstDevotional);

      final favorites = await service.getFavorites();

      expect(favorites, hasLength(1));
      expect(favorites.single.id, firstDevotional.id);
    });

    test('FT-03 Favorit terbaru berada di atas', () async {
      await service.saveFavorite(firstDevotional);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      await service.saveFavorite(secondDevotional);

      final favorites = await service.getFavorites();

      expect(favorites.map((item) => item.id).toList(), [
        secondDevotional.id,
        firstDevotional.id,
      ]);
    });

    test('FT-04 Favorit bertahan setelah database dibuka kembali', () async {
      await service.saveFavorite(firstDevotional);

      await service.closeDatabase();

      service = FavoriteService(databasePath: databasePath);

      final favorites = await service.getFavorites();

      expect(favorites, hasLength(1));

      expect(favorites.single.toJson(), firstDevotional.toJson());

      expect(await service.isFavorite(firstDevotional.id), isTrue);
    });

    test('FT-05 Penghapusan favorit bersifat permanen', () async {
      await service.saveFavorite(firstDevotional);
      await service.saveFavorite(secondDevotional);

      await service.removeFavorite(firstDevotional.id);

      expect(await service.isFavorite(firstDevotional.id), isFalse);

      await service.closeDatabase();

      service = FavoriteService(databasePath: databasePath);

      final favorites = await service.getFavorites();

      expect(favorites, hasLength(1));
      expect(favorites.single.id, secondDevotional.id);

      expect(await service.isFavorite(firstDevotional.id), isFalse);
    });
  });
}
