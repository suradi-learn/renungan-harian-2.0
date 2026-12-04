import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/custom_bottom_nav.dart';
import '../../widgets/dashboard_header.dart';
import '../../widgets/feature_card.dart';

import '../bible/bible_books_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  // Menampilkan pemberitahuan untuk fitur yang belum tersedia.
  void showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Fitur sedang dikembangkan')));
  }

  // Menangani navigasi melalui Bottom Navigation Bar.
  void onBottomNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        // Beranda: tetap berada pada Dashboard.
        break;

      case 1:
        // Alkitab: membuka daftar kitab Alkitab AYT.
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const BibleBooksScreen()),
        );
        break;

      case 2:
        // US-05: membuka daftar jurnal refleksi.
        Navigator.pushNamed(context, '/jurnal');
        break;

      case 3:
        // Profil: belum diimplementasikan.
        showComingSoon(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),

      child: Scaffold(
        backgroundColor: const Color(0xFFF8F5EE),

        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),

            child: Column(
              children: [
                const DashboardHeader(),

                const SizedBox(height: 0),

                // KUTIPAN INSPIRATIF
                Transform.translate(
                  offset: const Offset(0, 12),

                  child: const Text(
                    '“Bertumbuh dalam iman,\nhidup dalam kasih.”',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // JUDUL FITUR
                const Text(
                  'Fitur Utama',

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF064E3B),
                  ),
                ),

                const SizedBox(height: 12),

                // EMPAT KARTU FITUR
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.35,
                  shrinkWrap: true,

                  physics: const NeverScrollableScrollPhysics(),

                  children: [
                    // US-01: Renungan Harian
                    FeatureCard(
                      title: 'Renungan Harian',
                      icon: Icons.menu_book,
                      color: Colors.green,

                      onTap: () {
                        Navigator.pushNamed(context, '/renungan');
                      },
                    ),

                    // US-03: Tumbuh dalam Kasih
                    FeatureCard(
                      title: 'Tumbuh dalam Kasih',
                      icon: Icons.favorite,
                      color: Colors.pink,

                      onTap: () {
                        Navigator.pushNamed(context, '/tumbuh-dalam-kasih');
                      },
                    ),

                    // US-06: Baca Alkitab 365 Hari
                    FeatureCard(
                      title: 'Baca Alkitab 365 Hari',
                      icon: Icons.calendar_month_rounded,
                      color: Colors.blue,

                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BibleBooksScreen(),
                          ),
                        );
                      },
                    ),

                    // US-13: Renungan Favorit
                    FeatureCard(
                      title: 'Renungan Favorit',
                      icon: Icons.star_rounded,
                      color: Colors.amber,

                      onTap: () {
                        showComingSoon(context);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),

        // BOTTOM NAVIGATION BAR
        bottomNavigationBar: CustomBottomNav(
          selectedIndex: 0,

          onTap: (index) {
            onBottomNavTap(context, index);
          },
        ),
      ),
    );
  }
}
