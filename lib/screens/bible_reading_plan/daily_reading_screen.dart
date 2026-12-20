import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/bible_reading_plan.dart';
import '../../viewmodels/daily_reading_viewmodel.dart';
import '../bible/bible_reader_screen.dart';

class DailyReadingScreen extends StatelessWidget {
  const DailyReadingScreen({super.key});

  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);
  static const Color lightGreen = Color(0xFFE4EFE8);

  @override
  Widget build(BuildContext context) {
    return Consumer<DailyReadingViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          backgroundColor: backgroundCream,
          appBar: AppBar(
            title: Text('Bacaan Hari ke-${viewModel.day}'),
            backgroundColor: darkGreen,
            foregroundColor: Colors.white,
          ),
          body: _buildBody(context, viewModel),
        );
      },
    );
  }

  /// Menampilkan halaman berdasarkan state ViewModel.
  Widget _buildBody(BuildContext context, DailyReadingViewModel viewModel) {
    switch (viewModel.state) {
      case DailyReadingState.initial:
      case DailyReadingState.loading:
        return const Center(child: CircularProgressIndicator());

      case DailyReadingState.empty:
        return _buildMessage(
          message: 'Daftar kitab Alkitab belum tersedia.',
          onRetry: viewModel.loadBooks,
        );

      case DailyReadingState.error:
        return _buildMessage(
          message:
              viewModel.errorMessage ?? 'Gagal memuat daftar kitab Alkitab.',
          onRetry: viewModel.loadBooks,
        );

      case DailyReadingState.success:
        return _buildReadingContent(context, viewModel);
    }
  }

  /// Menampilkan pesan dan tombol untuk memuat ulang data.
  Widget _buildMessage({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: darkGreen,
                foregroundColor: gold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan seluruh detail bacaan harian.
  Widget _buildReadingContent(
    BuildContext context,
    DailyReadingViewModel viewModel,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSummaryCard(viewModel),

        const SizedBox(height: 20),

        _buildReadingSection(
          context: context,
          viewModel: viewModel,
          title: 'Perjanjian Lama',
          readings: viewModel.oldTestament,
          cardColor: lightGreen,
        ),

        if (viewModel.hasNewTestament)
          _buildReadingSection(
            context: context,
            viewModel: viewModel,
            title: 'Perjanjian Baru',
            readings: viewModel.newTestament,
            cardColor: gold,
          ),

        const SizedBox(height: 20),
      ],
    );
  }

  /// Card informasi hari, jumlah pasal, dan jumlah ayat.
  Widget _buildSummaryCard(DailyReadingViewModel viewModel) {
    return Card(
      color: darkGreen,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Hari ke-${viewModel.day}',
              style: const TextStyle(
                color: gold,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${viewModel.totalChapters} pasal • '
              '${viewModel.totalVerses} ayat',
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan kelompok bacaan Perjanjian Lama atau Baru.
  Widget _buildReadingSection({
    required BuildContext context,
    required DailyReadingViewModel viewModel,
    required String title,
    required List<BibleReadingChapter> readings,
    required Color cardColor,
  }) {
    if (readings.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),

            const SizedBox(height: 8),

            ...readings.map((reading) {
              final book = viewModel.getBookById(reading.book)!;

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book, color: darkGreen),
                title: Text('${book.name} ${reading.chapter}'),
                subtitle: Text('${reading.verses} ayat'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BibleReaderScreen(
                        book: book,
                        chapter: reading.chapter,
                      ),
                    ),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
