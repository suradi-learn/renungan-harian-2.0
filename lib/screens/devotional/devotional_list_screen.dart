import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/devotional.dart';
import '../../theme/monthly_colors.dart';
import '../../viewmodels/devotional_list_viewmodel.dart';
import 'devotional_detail_screen.dart';

class DevotionalListScreen extends StatelessWidget {
  const DevotionalListScreen({super.key});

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
    final currentMonth = DateTime.now().month;

    final cardColor = MonthlyColors.getCardColor(currentMonth);

    final titleColor = MonthlyColors.getTitleColor(currentMonth);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),

      appBar: AppBar(
        title: const Text('Renungan Sebelumnya'),
        centerTitle: true,
        backgroundColor: cardColor,
        foregroundColor: titleColor,
      ),

      body: Consumer<DevotionalListViewModel>(
        builder: (context, viewModel, child) {
          return _buildBody(viewModel);
        },
      ),
    );
  }

  Widget _buildBody(DevotionalListViewModel viewModel) {
    switch (viewModel.state) {
      case DevotionalListState.initial:
      case DevotionalListState.loading:
        return const Center(child: CircularProgressIndicator());

      case DevotionalListState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                viewModel.errorMessage ?? 'Gagal mengambil daftar renungan.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: () {
                  viewModel.loadPreviousDevotionals();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        );

      case DevotionalListState.empty:
        return const Center(child: Text('Belum ada renungan sebelumnya.'));

      case DevotionalListState.success:
        return _buildDevotionalList(viewModel.devotionals);
    }
  }

  Widget _buildDevotionalList(List<Devotional> devotionals) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: devotionals.length,

      itemBuilder: (context, index) {
        final devotional = devotionals[index];

        final title = devotional.title.isEmpty
            ? 'Tanpa Judul'
            : devotional.title;

        final day = devotional.day;
        final month = devotional.month;

        return Card(
          color: MonthlyColors.getCardColor(month),

          margin: const EdgeInsets.only(bottom: 12),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),

          child: ListTile(
            contentPadding: const EdgeInsets.all(16),

            title: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: MonthlyColors.getTitleColor(month),
              ),
            ),

            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('$day ${monthNames[month - 1]}'),
            ),

            trailing: Icon(
              Icons.chevron_right,
              color: MonthlyColors.getTitleColor(month),
            ),

            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      DevotionalDetailScreen(devotional: devotional),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
