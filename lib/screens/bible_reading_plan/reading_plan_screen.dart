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
    return Consumer<BibleReadingPlanViewModel>(
      builder: (context, viewModel, child) {
        return PopScope(
          canPop: !viewModel.isResettingProgress,
          child: Scaffold(
            backgroundColor: backgroundCream,

            appBar: AppBar(
              title: const Text('Baca Alkitab 365 Hari'),
              backgroundColor: darkGreen,
              foregroundColor: Colors.white,

              actions: [
                if (viewModel.hasProgressRepository)
                  _buildProgressMenu(context, viewModel),
              ],
            ),

            body: _buildBody(context, viewModel),
          ),
        );
      },
    );
  }

  // ============================================================
  // MENU PENGATURAN PROGRES
  // ============================================================

  Widget _buildProgressMenu(
    BuildContext context,
    BibleReadingPlanViewModel viewModel,
  ) {
    if (viewModel.isResettingProgress) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SizedBox(
          key: ValueKey('reading_progress_reset_loading'),
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }

    return PopupMenuButton<String>(
      key: const ValueKey('reading_progress_menu'),
      tooltip: 'Pengaturan progres',
      enabled: viewModel.canResetProgress,
      onSelected: (value) {
        if (value == 'reset') {
          _confirmResetProgress(context, viewModel);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'reset',
          child: Row(
            children: [
              Icon(Icons.restart_alt, color: Colors.red),
              SizedBox(width: 8),
              Text('Reset Progres'),
            ],
          ),
        ),
      ],
    );
  }

  // Menampilkan konfirmasi dan menjalankan reset progres bacaan.
  Future<void> _confirmResetProgress(
    BuildContext context,
    BibleReadingPlanViewModel viewModel,
  ) async {
    if (!viewModel.canResetProgress) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const ValueKey('reading_progress_reset_dialog'),

          title: const Text('Reset Progres Bacaan?'),

          content: const Text(
            'Seluruh riwayat penyelesaian bacaan 365 hari '
            'akan dikembalikan menjadi nol.\n\n'
            'Jadwal bacaan dan teks Alkitab tidak akan dihapus.\n\n'
            'Tindakan ini tidak dapat dibatalkan.',
          ),

          actions: [
            TextButton(
              key: const ValueKey('cancel_reset_progress_button'),
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Batal'),
            ),

            TextButton(
              key: const ValueKey('confirm_reset_progress_button'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Reset Progres'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) return;

    if (!viewModel.canResetProgress) return;

    final success = await viewModel.resetAllProgress();

    if (!context.mounted) return;

    final message = success
        ? 'Progres berhasil dikembalikan menjadi nol.'
        : viewModel.progressErrorMessage ?? 'Gagal mereset progres bacaan.';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
  // CARD PROGRES MEMBACA ALKITAB
  // ============================================================

  Widget _buildProgressCard(BibleReadingPlanViewModel viewModel) {
    return Card(
      key: const ValueKey('reading_progress_card'),
      color: darkGreen,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Progres Membaca Alkitab',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: gold,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              '${viewModel.completedCount} / ${viewModel.totalDays} Hari',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 12),

            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                key: const ValueKey('reading_progress_bar'),
                value: viewModel.progressFraction,
                minHeight: 10,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(gold),
              ),
            ),

            const SizedBox(height: 10),

            Text(
              '${viewModel.progressPercentage.toStringAsFixed(2)}% selesai',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARD REKOMENDASI BACAAN
  // ============================================================

  Widget _buildRecommendationCard(
    BuildContext context,
    BibleReadingPlanViewModel viewModel,
  ) {
    final plan = viewModel.recommendedPlan;

    if (plan == null) {
      return const SizedBox.shrink();
    }

    return Card(
      key: const ValueKey('reading_recommendation_card'),
      color: gold,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Lanjutkan Bacaan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Rekomendasi: Hari ke-${plan.day}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: darkGreen),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              key: const ValueKey('start_reading_button'),
              onPressed: viewModel.isResettingProgress
                  ? null
                  : () => _openDay(context, plan, viewModel),
              icon: const Icon(Icons.menu_book, size: 20),
              label: const Text(
                'Mulai Membaca',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: darkGreen,
                foregroundColor: gold,
                elevation: 2,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARD PENCAPAIAN BACAAN 365 HARI
  // ============================================================

  Widget _buildAchievementCard() {
    return Card(
      key: const ValueKey('reading_achievement_card'),
      color: gold,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, color: darkGreen, size: 40),

            const SizedBox(height: 12),

            const Text(
              'Selamat!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Seluruh 365 hari telah diselesaikan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: darkGreen),
            ),
          ],
        ),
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
        if (viewModel.hasProgressRepository && viewModel.isProgressLoaded) ...[
          _buildProgressCard(viewModel),
          const SizedBox(height: 12),

          if (viewModel.isAllCompleted) ...[
            _buildAchievementCard(),
            const SizedBox(height: 24),
          ] else if (viewModel.recommendedPlan != null) ...[
            _buildRecommendationCard(context, viewModel),
            const SizedBox(height: 24),
          ],
        ],

        const Text(
          'Daftar Periode Bacaan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),

        if (viewModel.hasProgressRepository && !viewModel.isProgressLoaded) ...[
          if (viewModel.isResettingProgress)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Sedang mereset progres bacaan...',
                textAlign: TextAlign.center,
                style: TextStyle(color: darkGreen),
              ),
            )
          else if (viewModel.isProgressLoading)
            const LinearProgressIndicator(
              key: ValueKey('reading_progress_loading'),
              color: darkGreen,
            )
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

    // Menampilkan progres periode setelah data berhasil dimuat.
    final periodSubtitle =
        viewModel.hasProgressRepository && viewModel.isProgressLoaded
        ? 'Hari $startDay–$endDay • '
              '${viewModel.getCompletedCountByPeriod(periodIndex)}/${periodPlans.length} selesai'
        : 'Hari $startDay–$endDay • ${periodPlans.length} sesi';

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
          periodSubtitle,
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
    if (viewModel.isResettingProgress) return;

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
      onTap: viewModel.isResettingProgress
          ? null
          : () => _openDay(context, plan, viewModel),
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
