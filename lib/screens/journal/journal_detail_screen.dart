import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/journal_entry.dart';
import '../../viewmodels/journal_viewmodel.dart';

class JournalDetailScreen extends StatefulWidget {
  final int journalId;

  const JournalDetailScreen({super.key, required this.journalId});

  @override
  State<JournalDetailScreen> createState() => _JournalDetailScreenState();
}

class _JournalDetailScreenState extends State<JournalDetailScreen> {
  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);

  // Memuat ulang detail jurnal melalui ViewModel.
  Future<void> refreshJournal() async {
    await context.read<JournalViewModel>().loadJournalById(widget.journalId);
  }

  // Membuka halaman edit jurnal.
  Future<void> openJournalEditor(JournalEntry journal) async {
    final updated = await Navigator.pushNamed(
      context,
      '/edit-jurnal',
      arguments: journal,
    );

    if (!mounted) return;

    if (updated == true) {
      await refreshJournal();
    }
  }

  // Konfirmasi dan penghapusan jurnal melalui ViewModel.
  Future<void> deleteJournal() async {
    final viewModel = context.read<JournalViewModel>();

    if (viewModel.isBusy) return;

    // Menampilkan dialog konfirmasi penghapusan.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Jurnal?'),

          content: const Text(
            'Apakah Anda yakin ingin menghapus jurnal refleksi ini? '
            'Jurnal yang sudah dihapus tidak dapat dikembalikan.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              style: TextButton.styleFrom(foregroundColor: Colors.red),

              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    if (viewModel.isBusy) return;

    // DELETE: Menghapus jurnal berdasarkan ID.
    final success = await viewModel.deleteJournal(widget.journalId);

    if (!mounted) return;

    if (success) {
      // Kembali ke halaman daftar jurnal.
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.errorMessage ?? 'Gagal menghapus jurnal refleksi.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Format tanggal dalam bahasa Indonesia.
  String formatDate(DateTime date) {
    const monthNames = [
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

    return '${date.day} ${monthNames[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,

      appBar: AppBar(
        title: const Text('Detail Jurnal'),
        centerTitle: true,
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      body: Consumer<JournalViewModel>(
        builder: (context, viewModel, child) {
          switch (viewModel.state) {
            case JournalState.initial:
            case JournalState.loading:
              return const Center(child: CircularProgressIndicator());

            case JournalState.empty:
              return const Center(child: Text('Jurnal tidak ditemukan.'));

            case JournalState.error:
              final journal = viewModel.selectedJournal;

              if (journal != null) {
                return _buildJournalContent(journal, viewModel);
              }

              return _buildErrorState(viewModel);

            case JournalState.saving:
            case JournalState.success:
              final journal = viewModel.selectedJournal;

              if (journal == null) {
                return const Center(child: Text('Jurnal tidak ditemukan.'));
              }

              return _buildJournalContent(journal, viewModel);
          }
        },
      ),
    );
  }

  // Tampilan ketika gagal memuat jurnal.
  Widget _buildErrorState(JournalViewModel viewModel) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Text(
              viewModel.errorMessage ?? 'Gagal memuat jurnal refleksi.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: refreshJournal,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Menampilkan isi lengkap jurnal.
  Widget _buildJournalContent(
    JournalEntry journal,
    JournalViewModel viewModel,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // Judul jurnal.
          SizedBox(
            width: double.infinity,

            child: Text(
              journal.title,
              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Tanggal pembuatan jurnal.
          Center(
            child: Text(
              formatDate(journal.createdAt),

              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),

          const SizedBox(height: 24),

          // Kartu isi jurnal.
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

            child: Text(
              journal.content,

              style: const TextStyle(fontSize: 16, height: 1.7),
            ),
          ),

          const SizedBox(height: 24),

          // Informasi perubahan terakhir.
          Text(
            'Terakhir diperbarui: '
            '${formatDate(journal.updatedAt)}',

            style: const TextStyle(fontSize: 13, color: Colors.grey),
          ),

          const SizedBox(height: 30),

          // Tombol Edit Jurnal.
          SizedBox(
            width: double.infinity,
            height: 52,

            child: ElevatedButton.icon(
              onPressed: viewModel.isBusy || journal.id == null
                  ? null
                  : () => openJournalEditor(journal),

              icon: const Icon(Icons.edit_rounded),

              label: const Text('Edit Jurnal'),

              style: ElevatedButton.styleFrom(
                backgroundColor: darkGreen,
                foregroundColor: gold,

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Tombol Hapus Jurnal.
          SizedBox(
            width: double.infinity,
            height: 52,

            child: OutlinedButton.icon(
              onPressed: viewModel.isBusy || journal.id == null
                  ? null
                  : deleteJournal,

              icon: const Icon(Icons.delete_outline_rounded),

              label: const Text('Hapus Jurnal'),

              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,

                side: const BorderSide(color: Colors.red),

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
