import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/devotional.dart';
import '../../theme/monthly_colors.dart';
import '../../viewmodels/favorite_viewmodel.dart';
import 'devotional_detail_screen.dart';

class FavoriteDevotionalsScreen extends StatelessWidget {
  const FavoriteDevotionalsScreen({super.key});

  static const Color darkGreen = Color(0xFF00513C);
  static const Color backgroundCream = Color(0xFFF8F5EE);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,
      appBar: AppBar(
        title: const Text('Renungan Favorit'),
        centerTitle: true,
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: Consumer<FavoriteViewModel>(
        builder: (context, viewModel, child) {
          switch (viewModel.state) {
            case FavoriteState.initial:
            case FavoriteState.loading:
              return const Center(child: CircularProgressIndicator());

            case FavoriteState.error:
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Gagal memuat Renungan Favorit.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: viewModel.loadFavorites,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              );

            case FavoriteState.empty:
              return const Center(
                child: Text(
                  'Belum ada Renungan Favorit.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              );

            case FavoriteState.success:
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: viewModel.favorites.length,
                itemBuilder: (context, index) {
                  final devotional = viewModel.favorites[index];

                  return _buildFavoriteCard(context, devotional);
                },
              );
          }
        },
      ),
    );
  }

  Widget _buildFavoriteCard(BuildContext context, Devotional devotional) {
    final cardColor = MonthlyColors.getCardColor(devotional.month);

    final titleColor = MonthlyColors.getTitleColor(devotional.month);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: cardColor,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: const Icon(Icons.favorite_rounded, color: Colors.red),
        title: Text(
          devotional.title,
          style: TextStyle(fontWeight: FontWeight.bold, color: titleColor),
        ),
        subtitle: Text(
          devotional.verseReference,
          style: TextStyle(color: titleColor),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DevotionalDetailScreen(devotional: devotional),
            ),
          );
        },
      ),
    );
  }
}
