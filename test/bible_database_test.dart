import 'package:flutter_test/flutter_test.dart';
import 'package:renungan_harian_flutter/services/bible_database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Membaca Kejadian pasal 1', () async {
    final verses = await BibleDatabaseService.getVerses(book: 1, chapter: 1);

    expect(verses.length, 31);

    expect(verses.first['verse'], 1);

    expect(verses.first['text'], contains('Pada mulanya'));

    await BibleDatabaseService.closeDatabase();
  });
}
