import 'package:flutter/material.dart';

import '../../models/tumbuh_dalam_kasih.dart';

class TumbuhDalamKasihDetailScreen extends StatelessWidget {
  final TumbuhDalamKasih post;

  const TumbuhDalamKasihDetailScreen({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5EE),

      appBar: AppBar(
        title: const Text('Refleksi Iman'),
        centerTitle: true,
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(post.gambarAsset, fit: BoxFit.contain),
            ),

            const SizedBox(height: 20),

            Text(
              post.referensiAyat,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF064E3B),
              ),
            ),

            const SizedBox(height: 24),

            Text(
              post.refleksi,
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontSize: 16,
                height: 1.7,
                color: Color(0xFF333333),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
