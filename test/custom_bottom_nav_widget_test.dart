import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:renungan_harian_flutter/widgets/custom_bottom_nav.dart';

// Warna sesuai desain CustomBottomNav proyek utama.
const Color darkGreen = Color(0xFF00513C);
const Color gold = Color(0xFFE9C46A);

// Membuat aplikasi khusus pengujian CustomBottomNav.
Widget createBottomNavApp({
  int selectedIndex = 0,
  required ValueChanged<int> onTap,
}) {
  return MaterialApp(
    home: Scaffold(
      body: const Center(child: Text('Halaman Pengujian')),
      bottomNavigationBar: CustomBottomNav(
        selectedIndex: selectedIndex,
        onTap: onTap,
      ),
    ),
  );
}

// Menampilkan CustomBottomNav.
Future<void> openBottomNav(
  WidgetTester tester, {
  int selectedIndex = 0,
  required ValueChanged<int> onTap,
}) async {
  await tester.pumpWidget(
    createBottomNavApp(selectedIndex: selectedIndex, onTap: onTap),
  );

  await tester.pumpAndSettle();
}

// Memeriksa style teks menu aktif.
void expectSelectedMenu(WidgetTester tester, String label) {
  final text = tester.widget<Text>(find.text(label));

  expect(text.style?.color, darkGreen);

  expect(text.style?.fontWeight, FontWeight.bold);
}

// Memeriksa style teks menu tidak aktif.
void expectUnselectedMenu(WidgetTester tester, String label) {
  final text = tester.widget<Text>(find.text(label));

  expect(text.style?.color, Colors.white);

  expect(text.style?.fontWeight, FontWeight.w500);
}

void main() {
  group('US-05 Custom Bottom Navigation Widget', () {
    // TEST 1: Tampilan CustomBottomNav.
    testWidgets('CustomBottomNav berhasil ditampilkan', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      expect(find.byType(CustomBottomNav), findsOneWidget);
    });

    // TEST 2: Empat menu navigasi.
    testWidgets('CustomBottomNav menampilkan empat menu', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      expect(find.text('Beranda'), findsOneWidget);

      expect(find.text('Alkitab'), findsOneWidget);

      expect(find.text('Jurnal'), findsOneWidget);

      expect(find.text('Profil'), findsOneWidget);
    });

    // TEST 3: Ikon Beranda.
    testWidgets('Menu Beranda menampilkan ikon home', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    });

    // TEST 4: Ikon salib Alkitab.
    testWidgets('Menu Alkitab menampilkan ikon salib', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      final finder = find.byType(FaIcon);

      expect(finder, findsOneWidget);

      final icon = tester.widget<FaIcon>(finder);

      final expectedIcon = FaIcon(FontAwesomeIcons.cross).icon;

      expect(icon.icon, isNotNull);

      expect(expectedIcon, isNotNull);

      // Memastikan kode karakter ikon sesuai.
      expect(icon.icon!.codePoint, expectedIcon!.codePoint);

      // Memastikan font ikon sesuai.
      expect(icon.icon!.fontFamily, expectedIcon.fontFamily);

      // Memastikan package font sesuai.
      expect(icon.icon!.fontPackage, expectedIcon.fontPackage);
    });

    // TEST 5: Ikon Jurnal.
    testWidgets('Menu Jurnal menampilkan ikon edit note', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
    });

    // TEST 6: Ikon Profil.
    testWidgets('Menu Profil menampilkan ikon person', (tester) async {
      await openBottomNav(tester, onTap: (_) {});

      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    });

    // TEST 7: Callback menu Beranda.
    testWidgets('Menu Beranda mengirimkan index 0', (tester) async {
      final selectedIndexes = <int>[];

      await openBottomNav(tester, onTap: selectedIndexes.add);

      await tester.tap(find.text('Beranda'));

      await tester.pumpAndSettle();

      expect(selectedIndexes, [0]);
    });

    // TEST 8: Callback menu Alkitab.
    testWidgets('Menu Alkitab mengirimkan index 1', (tester) async {
      final selectedIndexes = <int>[];

      await openBottomNav(tester, onTap: selectedIndexes.add);

      await tester.tap(find.text('Alkitab'));

      await tester.pumpAndSettle();

      expect(selectedIndexes, [1]);
    });

    // TEST 9: Callback menu Jurnal.
    testWidgets('Menu Jurnal mengirimkan index 2', (tester) async {
      final selectedIndexes = <int>[];

      await openBottomNav(tester, onTap: selectedIndexes.add);

      await tester.tap(find.text('Jurnal'));

      await tester.pumpAndSettle();

      expect(selectedIndexes, [2]);
    });

    // TEST 10: Callback menu Profil.
    testWidgets('Menu Profil mengirimkan index 3', (tester) async {
      final selectedIndexes = <int>[];

      await openBottomNav(tester, onTap: selectedIndexes.add);

      await tester.tap(find.text('Profil'));

      await tester.pumpAndSettle();

      expect(selectedIndexes, [3]);
    });

    // TEST 11: Style menu aktif.
    testWidgets('Selected index menentukan style menu aktif', (tester) async {
      await openBottomNav(tester, selectedIndex: 0, onTap: (_) {});

      expectSelectedMenu(tester, 'Beranda');

      expectUnselectedMenu(tester, 'Alkitab');

      expectUnselectedMenu(tester, 'Jurnal');

      expectUnselectedMenu(tester, 'Profil');

      final selectedContainers = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(CustomBottomNav),
              matching: find.byType(Container),
            ),
          )
          .where(
            (container) =>
                container.decoration is BoxDecoration &&
                (container.decoration as BoxDecoration).color == gold,
          );

      expect(selectedContainers.length, 1);
    });

    // TEST 12: Perubahan selected index.
    testWidgets('Style menu berubah ketika selected index berubah', (
      tester,
    ) async {
      final selectedIndexes = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              final selectedIndex = selectedIndexes.isEmpty
                  ? 0
                  : selectedIndexes.last;

              return Scaffold(
                body: const Center(child: Text('Halaman Pengujian')),
                bottomNavigationBar: CustomBottomNav(
                  selectedIndex: selectedIndex,
                  onTap: (index) {
                    setState(() {
                      selectedIndexes.add(index);
                    });
                  },
                ),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expectSelectedMenu(tester, 'Beranda');

      // Berpindah ke menu Jurnal.
      await tester.tap(find.text('Jurnal'));

      await tester.pumpAndSettle();

      expectSelectedMenu(tester, 'Jurnal');

      expectUnselectedMenu(tester, 'Beranda');

      expectUnselectedMenu(tester, 'Alkitab');

      expectUnselectedMenu(tester, 'Profil');

      // Berpindah ke menu Alkitab.
      await tester.tap(find.text('Alkitab'));

      await tester.pumpAndSettle();

      expectSelectedMenu(tester, 'Alkitab');

      expectUnselectedMenu(tester, 'Jurnal');

      // Berpindah ke menu Profil.
      await tester.tap(find.text('Profil'));

      await tester.pumpAndSettle();

      expectSelectedMenu(tester, 'Profil');

      expectUnselectedMenu(tester, 'Alkitab');

      // Kembali ke menu Beranda.
      await tester.tap(find.text('Beranda'));

      await tester.pumpAndSettle();

      expectSelectedMenu(tester, 'Beranda');

      expectUnselectedMenu(tester, 'Profil');

      expect(selectedIndexes, [2, 1, 3, 0]);
    });
  });
}
