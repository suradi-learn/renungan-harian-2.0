import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/devotional.dart';
import '../../theme/monthly_colors.dart';
import '../../viewmodels/devotional_viewmodel.dart';

class DevotionalScreen extends StatelessWidget {
  const DevotionalScreen({super.key});

  static const List<String> monthNames = [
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
    final currentMonth = DateTime.now().month;

    final cardColor = MonthlyColors.getCardColor(currentMonth);
    final titleColor = MonthlyColors.getTitleColor(currentMonth);

    return Consumer<DevotionalViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF7F9F5),

          appBar: AppBar(
            title: const Text('Renungan Harian'),
            centerTitle: true,
            backgroundColor: cardColor,
            foregroundColor: titleColor,
            actions: [
              if (viewModel.state == DevotionalState.success)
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

          body: _buildBody(context, viewModel, cardColor, titleColor),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    DevotionalViewModel viewModel,
    Color cardColor,
    Color titleColor,
  ) {
    switch (viewModel.state) {
      case DevotionalState.initial:
      case DevotionalState.loading:
        return const Center(child: CircularProgressIndicator());

      case DevotionalState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                viewModel.errorMessage ?? 'Gagal mengambil data renungan.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: () {
                  viewModel.loadTodayDevotional();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        );

      case DevotionalState.empty:
        return const Center(child: Text('Renungan hari ini belum tersedia.'));

      case DevotionalState.success:
        return _buildDevotionalContent(
          context,
          viewModel.devotional!,
          cardColor,
          titleColor,
        );
    }
  }

  Widget _buildDevotionalContent(
    BuildContext context,
    Devotional devotional,
    Color cardColor,
    Color titleColor,
  ) {
    final devotionalDate =
        devotional.day >= 1 &&
            devotional.day <= 31 &&
            devotional.month >= 1 &&
            devotional.month <= 12
        ? '${devotional.day} ${monthNames[devotional.month - 1]}'
        : 'Tanggal tidak tersedia';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // JUDUL RENUNGAN
          SizedBox(
            width: double.infinity,
            child: Text(
              devotional.title,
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
                  devotional.verseReference,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  devotional.verseText,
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

          // KARTU 2: RENUNGAN HARI INI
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
                  'Renungan Hari Ini',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),

                const SizedBox(height: 16),

                // ISI RENUNGAN
                Text(
                  devotional.content.isEmpty
                      ? 'Isi renungan belum tersedia.'
                      : devotional.content,
                  style: const TextStyle(fontSize: 16, height: 1.7),
                ),

                const SizedBox(height: 30),

                const Divider(thickness: 1, color: Colors.black26),

                const SizedBox(height: 20),

                // KALIMAT PENUTUP
                if (devotional.closing.isNotEmpty)
                  Text(
                    devotional.closing,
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

          // TOMBOL TULIS REFLEKSI — US-04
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

          const SizedBox(height: 16),

          // TOMBOL RENUNGAN SEBELUMNYA — US-02
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/renungan-sebelumnya');
              },
              icon: const Icon(Icons.history),
              label: const Text('Renungan Sebelumnya'),
              style: ElevatedButton.styleFrom(
                backgroundColor: cardColor,
                foregroundColor: titleColor,
                disabledBackgroundColor: cardColor,
                disabledForegroundColor: titleColor,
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
    );
  }
}
