import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('Fitur yang belum tersedia menampilkan notifikasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AppRoot());

    final favoriteCard = find.widgetWithText(FeatureCard, 'Renungan Favorit');

    await tester.ensureVisible(favoriteCard);
    await tester.tap(favoriteCard);
    await tester.pump();

    expect(find.text('Fitur sedang dikembangkan'), findsOneWidget);
  });
}
