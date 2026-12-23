import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/devotional.dart';
import '../viewmodels/favorite_viewmodel.dart';

class FavoriteButton extends StatelessWidget {
  final Devotional devotional;
  final Color titleColor;

  const FavoriteButton({
    super.key,
    required this.devotional,
    required this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<FavoriteViewModel>();

    final isFavorite = viewModel.isFavorite(devotional.id);

    final isLoading =
        viewModel.state == FavoriteState.initial || viewModel.isBusy;

    final hasError = viewModel.state == FavoriteState.error;

    return IconButton(
      tooltip: hasError
          ? 'Coba Lagi'
          : isFavorite
          ? 'Hapus dari Favorit'
          : 'Simpan ke Favorit',
      onPressed: isLoading
          ? null
          : hasError
          ? () => _retryLoad(context, viewModel)
          : () => _toggleFavorite(context, viewModel),
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isFavorite ? Colors.red : titleColor,
              size: 28,
            ),
    );
  }

  // Memuat kembali status favorit apabila terjadi kegagalan.
  Future<void> _retryLoad(
    BuildContext context,
    FavoriteViewModel viewModel,
  ) async {
    await viewModel.loadFavorites();

    if (!context.mounted) return;

    if (viewModel.state == FavoriteState.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memeriksa status favorit')),
      );
    }
  }

  // Menambahkan atau menghapus renungan favorit.
  Future<void> _toggleFavorite(
    BuildContext context,
    FavoriteViewModel viewModel,
  ) async {
    if (viewModel.isBusy || !viewModel.isLoaded) {
      return;
    }

    final success = await viewModel.toggleFavorite(devotional);

    if (!context.mounted) return;

    final String message;

    if (success) {
      message = viewModel.isFavorite(devotional.id)
          ? 'Renungan berhasil disimpan ke Favorit'
          : 'Renungan dihapus dari Favorit';
    } else {
      message = viewModel.errorMessage ?? 'Gagal memperbarui Renungan Favorit';
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
