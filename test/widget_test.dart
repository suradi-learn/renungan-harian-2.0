import 'package:flutter_test/flutter_test.dart';
import 'package:renungan_harian_flutter/screens/devotional/favorite_devotionals_screen.dart';

import 'helpers/fake_favorite_service.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/widgets/feature_card.dart';

void main() {
  testWidgets('Dashboard berhasil ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const AppRoot());

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('Renungan Harian 2.0'), findsOneWidget);
    expect(find.text('Fitur Utama'), findsOneWidget);
  });

  testWidgets('Dashboard memiliki empat kartu fitur utama', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AppRoot());

    expect(find.byType(FeatureCard), findsNWidgets(4));

    expect(find.text('Renungan Harian'), findsOneWidget);
    expect(find.text('Tumbuh dalam Kasih'), findsNWidgets(2));
    expect(find.text('Baca Alkitab 365 Hari'), findsOneWidget);
    expect(find.text('Renungan Favorit'), findsOneWidget);
  });

  testWidgets('Kartu Renungan Favorit membuka halaman favorit', (
    WidgetTester tester,
  ) async {
    final service = FakeFavoriteService();

    await tester.pumpWidget(AppRoot(favoriteService: service));

    final favoriteCard = find.widgetWithText(FeatureCard, 'Renungan Favorit');

    expect(favoriteCard, findsOneWidget);

    await tester.ensureVisible(favoriteCard);
    await tester.tap(favoriteCard);
    await tester.pumpAndSettle();

    expect(find.byType(FavoriteDevotionalsScreen), findsOneWidget);

    expect(find.text('Belum ada Renungan Favorit.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
