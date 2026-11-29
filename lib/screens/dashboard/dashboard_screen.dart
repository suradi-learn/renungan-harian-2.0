import 'package:flutter/material.dart';

import '../../widgets/feature_card.dart';
import '../bible/bible_books_screen.dart';
import '../../widgets/dashboard_header.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Fitur sedang dikembangkan')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  fontSize: 18,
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
                  FeatureCard(
                    title: 'Renungan Harian',
                    icon: Icons.menu_book,
                    color: Colors.green,
                    onTap: () {
                      Navigator.pushNamed(context, '/renungan');
                    },
                  ),

                  FeatureCard(
                    title: 'Tumbuh dalam Kasih',
                    icon: Icons.favorite,
                    color: Colors.pink,
                    onTap: () {
                      Navigator.pushNamed(context, '/tumbuh-dalam-kasih');
                    },
                  ),

                  FeatureCard(
                    title: 'Baca Alkitab 365 Hari',
                    icon: Icons.auto_stories,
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

                  FeatureCard(
                    title: 'Favorit Saya',
                    icon: Icons.bookmark,
                    color: Colors.amber,
                    onTap: () {
                      showComingSoon(context);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
