import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_detail_screen.dart';
import 'package:renungan_harian_flutter/screens/devotional/favorite_devotionals_screen.dart';
import 'package:renungan_harian_flutter/widgets/feature_card.dart';

import 'helpers/fake_favorite_service.dart';

const devotional = Devotional(
  id: 1,
  title: 'Percaya kepada Tuhan',
  verseReference: 'Amsal 3:5',
  verseText: 'Percayalah kepada TUHAN.',
  content: 'Isi renungan yang tersimpan secara lokal.',
  closing: 'Tetap percaya kepada Tuhan.',
  month: 11,
  day: 26,
);

void main() {
  testWidgets('FT-08 dan FT-09 Membaca detail dan sinkronisasi favorit', (
    tester,
  ) async {
    final service = FakeFavoriteService(initialFavorites: [devotional]);

    await tester.pumpWidget(AppRoot(favoriteService: service));

    await tester.pumpAndSettle();

    final favoriteCard = find.widgetWithText(FeatureCard, 'Renungan Favorit');

    expect(favoriteCard, findsOneWidget);

    await tester.ensureVisible(favoriteCard);
    await tester.tap(favoriteCard);
    await tester.pumpAndSettle();

    expect(find.byType(FavoriteDevotionalsScreen), findsOneWidget);

    expect(find.text(devotional.title), findsOneWidget);
    expect(find.text(devotional.verseReference), findsOneWidget);

    await tester.tap(find.text(devotional.title));
    await tester.pumpAndSettle();

    expect(find.byType(DevotionalDetailScreen), findsOneWidget);

    expect(find.text(devotional.title), findsOneWidget);
    expect(find.text(devotional.verseReference), findsOneWidget);
    expect(find.text(devotional.verseText), findsOneWidget);
    expect(find.text(devotional.content), findsOneWidget);
    expect(find.text(devotional.closing), findsOneWidget);

    final activeFavorite = find.widgetWithIcon(
      IconButton,
      Icons.favorite_rounded,
    );

    expect(activeFavorite, findsOneWidget);

    await tester.tap(activeFavorite);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithIcon(IconButton, Icons.favorite_border_rounded),
      findsOneWidget,
    );

    expect(activeFavorite, findsNothing);
    expect(await service.isFavorite(devotional.id), isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(FavoriteDevotionalsScreen), findsOneWidget);

    expect(find.text('Belum ada Renungan Favorit.'), findsOneWidget);

    expect(find.text(devotional.title), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
