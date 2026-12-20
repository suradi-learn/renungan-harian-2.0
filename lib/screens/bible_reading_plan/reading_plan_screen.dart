import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/bible_reading_plan.dart';
import '../../viewmodels/bible_reading_plan_viewmodel.dart';

class ReadingPlanScreen extends StatelessWidget {
  const ReadingPlanScreen({super.key});

  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);
  static const Color lightGreen = Color(0xFFE4EFE8);
  static const Color borderGreen = Color(0xFFB7D3C3);

  // ============================================================
  // HALAMAN UTAMA BACA ALKITAB 365 HARI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,

      appBar: AppBar(
        title: const Text('Baca Alkitab 365 Hari'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      body: Consumer<BibleReadingPlanViewModel>(
        builder: (context, viewModel, child) {
          return _buildBody(context, viewModel);
        },
      ),
    );
  }

  // ============================================================
  // STATE MANAGEMENT
  // ============================================================

  Widget _buildBody(BuildContext context, BibleReadingPlanViewModel viewModel) {
    switch (viewModel.state) {
      case BibleReadingPlanState.initial:
      case BibleReadingPlanState.loading:
        return const Center(child: CircularProgressIndicator());

      case BibleReadingPlanState.empty:
        return _buildEmptyState(viewModel);

      case BibleReadingPlanState.error:
        return _buildErrorState(viewModel);

      case BibleReadingPlanState.success:
        return _buildReadingPlanList(context, viewModel);
    }
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState(BibleReadingPlanViewModel viewModel) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Rencana bacaan Alkitab belum tersedia.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            _buildRetryButton(viewModel),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _buildErrorState(BibleReadingPlanViewModel viewModel) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              viewModel.errorMessage ?? 'Gagal memuat rencana bacaan Alkitab.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            _buildRetryButton(viewModel),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TOMBOL COBA LAGI
  // ============================================================

  Widget _buildRetryButton(BibleReadingPlanViewModel viewModel) {
    return ElevatedButton.icon(
      onPressed: () {
        viewModel.loadPlans();
      },

      icon: const Icon(Icons.refresh),

      label: const Text('Coba Lagi'),

      style: ElevatedButton.styleFrom(
        backgroundColor: darkGreen,
        foregroundColor: gold,
      ),
    );
  }

  // ============================================================
  // DAFTAR PERIODE BACAAN
  // ============================================================

  Widget _buildReadingPlanList(
    BuildContext context,
    BibleReadingPlanViewModel viewModel,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),

      children: [
        const Text(
          'Daftar Periode Bacaan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),

        if (viewModel.hasProgressRepository && !viewModel.isProgressLoaded) ...[
          if (viewModel.isProgressLoading)
            const LinearProgressIndicator(color: darkGreen)
          else
            Column(
              children: [
                Text(
                  viewModel.progressErrorMessage ??
                      'Status penyelesaian belum tersedia.',
                  textAlign: TextAlign.center,
                ),
                TextButton.icon(
                  onPressed: viewModel.loadProgress,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  style: TextButton.styleFrom(foregroundColor: darkGreen),
                ),
              ],
            ),
        ],

        const SizedBox(height: 12),

        for (
          var periodIndex = 0;
          periodIndex < viewModel.totalPeriods;
          periodIndex++
        )
          _buildPeriod(context, periodIndex, viewModel),

        const SizedBox(height: 24),
      ],
    );
  }

  // ============================================================
  // CARD PERIODE BACAAN
  // ============================================================

  Widget _buildPeriod(
    BuildContext context,
    int periodIndex,
    BibleReadingPlanViewModel viewModel,
  ) {
    final startDay = viewModel.getPeriodStartDay(periodIndex);

    final endDay = viewModel.getPeriodEndDay(periodIndex);

    final periodPlans = viewModel.getPlansByPeriod(periodIndex);

    return Card(
      color: lightGreen,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderGreen, width: 1),
      ),

      clipBehavior: Clip.antiAlias,

      child: ExpansionTile(
        key: PageStorageKey('period_$periodIndex'),

        iconColor: darkGreen,
        collapsedIconColor: darkGreen,

        leading: const Icon(Icons.calendar_month, color: darkGreen),

        title: Text(
          'Periode ${periodIndex + 1}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),

        subtitle: Text(
          'Hari $startDay–$endDay • '
          '${periodPlans.length} sesi',
          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),

        children: periodPlans
            .map((plan) => _buildDayItem(context, plan, viewModel))
            .toList(),
      ),
    );
  }

  // ============================================================
  // ITEM SESI BACAAN HARIAN
  //
  // US-07: Navigasi menuju detail bacaan harian.
  // US-08: Indikator status penyelesaian bacaan harian.
  // ============================================================

  // Menampilkan indikator status penyelesaian bacaan.
  Widget _buildCompletionIndicator(
    BibleReadingPlan plan,
    BibleReadingPlanViewModel viewModel,
  ) {
    if (!viewModel.isProgressLoaded) {
      return const Icon(
        Icons.help_outline,
        color: Colors.grey,
        semanticLabel: 'Status bacaan belum tersedia',
      );
    }

    final isCompleted = viewModel.isDayCompleted(plan.day);

    return Icon(
      isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
      color: isCompleted ? darkGreen : Colors.grey,
      semanticLabel: isCompleted ? 'Bacaan selesai' : 'Bacaan belum selesai',
    );
  }

  // Membuka detail bacaan dan memperbarui status saat kembali.
  Future<void> _openDay(
    BuildContext context,
    BibleReadingPlan plan,
    BibleReadingPlanViewModel viewModel,
  ) async {
    await Navigator.pushNamed(
      context,
      '/detail-bacaan-harian',
      arguments: plan,
    );

    if (!context.mounted) return;

    if (viewModel.hasProgressRepository) {
      await viewModel.loadProgress();
    }
  }

  Widget _buildDayItem(
    BuildContext context,
    BibleReadingPlan plan,
    BibleReadingPlanViewModel viewModel,
  ) {
    return ListTile(
      leading: viewModel.hasProgressRepository
          ? _buildCompletionIndicator(plan, viewModel)
          : null,
      trailing: const Icon(Icons.chevron_right, color: darkGreen),
      onTap: () => _openDay(context, plan, viewModel),
      title: Text(
        'Hari ke-${plan.day}',
        style: const TextStyle(color: darkGreen, fontWeight: FontWeight.w500),
      ),

      subtitle: Text(
        '${plan.totalChapters} pasal • '
        '${plan.totalVerses} ayat',
      ),
    );
  }
}
