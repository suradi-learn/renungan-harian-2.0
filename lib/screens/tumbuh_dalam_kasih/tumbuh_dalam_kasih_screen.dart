import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/tumbuh_dalam_kasih.dart';
import '../../viewmodels/tumbuh_dalam_kasih_viewmodel.dart';
import 'tumbuh_dalam_kasih_detail_screen.dart';

class TumbuhDalamKasihScreen extends StatelessWidget {
  const TumbuhDalamKasihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5EE),
      appBar: AppBar(
        title: const Text('Tumbuh dalam Kasih'),
        centerTitle: true,
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
      ),
      body: Consumer<TumbuhDalamKasihViewModel>(
        builder: (context, viewModel, child) {
          return _buildBody(context, viewModel);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TumbuhDalamKasihViewModel viewModel) {
    switch (viewModel.state) {
      case TumbuhDalamKasihState.initial:
      case TumbuhDalamKasihState.loading:
        return const Center(child: CircularProgressIndicator());

      case TumbuhDalamKasihState.error:
        return Center(
          child: Text(viewModel.errorMessage ?? 'Gagal memuat postingan.'),
        );

      case TumbuhDalamKasihState.empty:
        return const Center(child: Text('Belum ada postingan.'));

      case TumbuhDalamKasihState.success:
        return _buildGallery(context, viewModel.postingan);
    }
  }

  Widget _buildGallery(BuildContext context, List<TumbuhDalamKasih> postingan) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: postingan.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemBuilder: (context, index) {
        final post = postingan[index];

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TumbuhDalamKasihDetailScreen(post: post),
              ),
            );
          },
          child: Card(
            elevation: 3,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Image.asset(post.gambarAsset, fit: BoxFit.cover),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    post.referensiAyat,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
