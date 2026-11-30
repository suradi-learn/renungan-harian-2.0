import 'package:flutter/material.dart';

import '../../models/devotional.dart';
import '../../theme/monthly_colors.dart';

class DevotionalDetailScreen extends StatelessWidget {
  final Devotional devotional;

  const DevotionalDetailScreen({super.key, required this.devotional});

  static const monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final title = devotional.title;
    final verseReference = devotional.verseReference;
    final verseText = devotional.verseText;
    final content = devotional.content;
    final closing = devotional.closing;

    final day = devotional.day;
    final month = devotional.month;

    final validMonth = month >= 1 && month <= 12;

    final displayMonth = validMonth ? month : DateTime.now().month;

    final cardColor = MonthlyColors.getCardColor(displayMonth);

    final titleColor = MonthlyColors.getTitleColor(displayMonth);

    final devotionalDate = day >= 1 && day <= 31 && validMonth
        ? '$day ${monthNames[month - 1]}'
        : 'Tanggal tidak tersedia';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),

      appBar: AppBar(
        title: const Text('Detail Renungan'),
        centerTitle: true,
        backgroundColor: cardColor,
        foregroundColor: titleColor,
        actions: [
          IconButton(
            tooltip: 'Simpan ke Favorit',
            onPressed: null,
            icon: Icon(
              Icons.favorite_border_rounded,
              color: titleColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // JUDUL RENUNGAN
            SizedBox(
              width: double.infinity,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: titleColor,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // KARTU 1: AYAT ALKITAB
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: titleColor.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    verseReference,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: titleColor,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    verseText,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.7,
                      fontStyle: FontStyle.italic,
                      color: titleColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // KARTU 2: ISI RENUNGAN
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Renungan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: titleColor,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    content.isEmpty ? 'Isi renungan belum tersedia.' : content,
                    style: const TextStyle(fontSize: 16, height: 1.7),
                  ),

                  const SizedBox(height: 30),

                  const Divider(thickness: 1, color: Colors.black26),

                  const SizedBox(height: 20),

                  // KALIMAT PENUTUP
                  if (closing.isNotEmpty)
                    Text(
                      closing,
                      style: TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                        height: 1.5,
                      ),
                    ),

                  const SizedBox(height: 20),

                  // TANGGAL RENUNGAN
                  Text(
                    'Tanggal Renungan: $devotionalDate',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // US-04: TOMBOL TULIS REFLEKSI
            SizedBox(
              width: double.infinity,

              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    '/tulis-refleksi',
                    arguments: devotional.id,
                  );
                },

                icon: const Icon(Icons.edit_note_rounded),

                label: const Text('Tulis Refleksi'),

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00513C),
                  foregroundColor: const Color(0xFFE9C46A),

                  disabledBackgroundColor: const Color(0xFF00513C),

                  disabledForegroundColor: const Color(0xFFE9C46A),

                  padding: const EdgeInsets.symmetric(vertical: 16),

                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
