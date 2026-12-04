import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/journal_entry.dart';
import '../../viewmodels/journal_viewmodel.dart';

class JournalListScreen extends StatefulWidget {
  const JournalListScreen({super.key});

  @override
  State<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends State<JournalListScreen> {
  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);
  static const Color lightGreen = Color(0xFFE4EFE8);

  // Memuat ulang daftar jurnal melalui ViewModel.
  Future<void> refreshJournals() async {
    await context.read<JournalViewModel>().loadJournals();
  }

  // Membuka halaman tambah jurnal.
  Future<void> openJournalEditor() async {
    final saved = await Navigator.pushNamed(context, '/tulis-refleksi');

    if (!mounted) return;

    if (saved == true) {
      await refreshJournals();
    }
  }

  // Membuka halaman detail jurnal.
  Future<void> openJournalDetail(JournalEntry journal) async {
    final journalId = journal.id;

    if (journalId == null) return;

    await Navigator.pushNamed(context, '/detail-jurnal', arguments: journalId);

    if (!mounted) return;

    await refreshJournals();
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
        title: const Text('Jurnal Refleksi'),
        centerTitle: true,
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      // Mendengarkan perubahan state dari JournalViewModel.
      body: Consumer<JournalViewModel>(
        builder: (context, viewModel, child) {
          switch (viewModel.state) {
            case JournalState.initial:
            case JournalState.loading:
            case JournalState.saving:
              return const Center(child: CircularProgressIndicator());

            case JournalState.error:
              return _buildErrorState();

            case JournalState.empty:
              return _buildEmptyState();

            case JournalState.success:
              if (viewModel.journals.isEmpty) {
                return _buildEmptyState();
              }

              return _buildJournalList(viewModel.journals);
          }
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: openJournalEditor,
        backgroundColor: darkGreen,
        foregroundColor: gold,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Tulis Refleksi'),
      ),
    );
  }

  // Tampilan ketika terjadi kesalahan.
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Gagal memuat jurnal refleksi.'),

          const SizedBox(height: 16),

          ElevatedButton(
            onPressed: refreshJournals,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Tampilan ketika belum terdapat jurnal.
  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: refreshJournals,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),

        children: const [
          SizedBox(height: 180),

          Icon(Icons.menu_book_outlined, size: 70, color: darkGreen),

          SizedBox(height: 20),

          Center(
            child: Text(
              'Belum ada jurnal refleksi.',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),

          SizedBox(height: 8),

          Center(
            child: Text(
              'Mulailah menuliskan refleksi pribadi Anda.',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  // Menampilkan daftar jurnal.
  Widget _buildJournalList(List<JournalEntry> journals) {
    return RefreshIndicator(
      onRefresh: refreshJournals,

      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: journals.length,

        itemBuilder: (context, index) {
          final journal = journals[index];

          return InkWell(
            onTap: () => openJournalDetail(journal),
            borderRadius: BorderRadius.circular(16),

            child: Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: lightGreen,
              elevation: 3,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),

              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    // Judul jurnal.
                    Text(
                      journal.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Tanggal pembuatan jurnal.
                    Text(
                      formatDate(journal.createdAt),
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),

                    const SizedBox(height: 12),

                    // Preview isi jurnal.
                    Text(
                      journal.content,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
