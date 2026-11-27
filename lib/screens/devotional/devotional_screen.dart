import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/devotional_viewmodel.dart';
import '../bible/bible_books_screen.dart';

class DevotionalScreen extends StatelessWidget {
  const DevotionalScreen({super.key});

  static const List<String> daftarRenungan = [
    'Percaya kepada Tuhan',
    'Hidup dalam Kasih',
    'Jangan Takut',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Container(
              width: 320,

              // Jarak di luar Container
              margin: const EdgeInsets.all(20),

              // Jarak di dalam Container
              padding: const EdgeInsets.all(20),

              // Dekorasi kartu renungan
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green, width: 2),
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/master.png',
                    width: 150,
                    height: 100,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 10),

                  // Judul aplikasi
                  const Text(
                    'RENUNGAN HARIAN',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Menampilkan data melalui ViewModel
                  Consumer<DevotionalViewModel>(
                    builder: (context, viewModel, child) {
                      return _buildDevotionalContent(viewModel);
                    },
                  ),

                  // Tombol favorit
                  Consumer<DevotionalViewModel>(
                    builder: (context, viewModel, child) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: viewModel.toggleFavorite,
                            icon: Icon(
                              viewModel.isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: Colors.red,
                              size: 24,
                            ),
                          ),

                          const SizedBox(width: 8),

                          const Text(
                            'Favorit',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'DAFTAR RENUNGAN',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  // Daftar renungan sementara
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: daftarRenungan.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(
                          Icons.menu_book,
                          color: Colors.green,
                        ),
                        title: Text(daftarRenungan[index]),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  const SizedBox(height: 20),

                  // Tombol navigasi Alkitab
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BibleBooksScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book),
                      label: const Text('Baca Alkitab'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevotionalContent(DevotionalViewModel viewModel) {
    switch (viewModel.state) {
      case DevotionalState.initial:
      case DevotionalState.loading:
        return const Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        );

      case DevotionalState.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              viewModel.errorMessage ?? 'Gagal mengambil data renungan.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: () {
                viewModel.loadTodayDevotional();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        );

      case DevotionalState.empty:
        return const Text(
          'Renungan hari ini belum tersedia.',
          textAlign: TextAlign.center,
        );

      case DevotionalState.success:
        final renungan = viewModel.devotional!;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Judul renungan
            Text(
              renungan.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 20),

            // Referensi ayat
            Text(
              renungan.verseReference,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            // Teks ayat
            Text(
              renungan.verseText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          ],
        );
    }
  }
}
