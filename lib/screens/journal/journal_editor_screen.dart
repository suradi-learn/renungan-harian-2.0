import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/journal_viewmodel.dart';

class JournalEditorScreen extends StatefulWidget {
  final int? devotionalId;

  const JournalEditorScreen({super.key, this.devotionalId});

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);

  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();

  final _contentController = TextEditingController();

  // Menyimpan jurnal melalui ViewModel.
  Future<void> _saveJournal() async {
    final viewModel = context.read<JournalViewModel>();

    if (viewModel.isBusy) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await viewModel.createJournal(
      devotionalId: widget.devotionalId,
      title: _titleController.text,
      content: _contentController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jurnal refleksi berhasil disimpan.'),
          backgroundColor: darkGreen,
        ),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.errorMessage ?? 'Gagal menyimpan jurnal refleksi.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();

    super.dispose();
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

      body: SafeArea(
        child: Consumer<JournalViewModel>(
          builder: (context, viewModel, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),

              child: Form(
                key: _formKey,

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Tuliskan Refleksi Anda',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Catat hal-hal yang Anda pelajari '
                      'dan renungkan hari ini.',
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),

                    const SizedBox(height: 24),

                    // Input judul refleksi.
                    TextFormField(
                      controller: _titleController,
                      enabled: !viewModel.isBusy,

                      textCapitalization: TextCapitalization.sentences,

                      decoration: InputDecoration(
                        labelText: 'Judul Refleksi',
                        hintText: 'Masukkan judul refleksi',

                        prefixIcon: const Icon(Icons.title, color: darkGreen),

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),

                        filled: true,
                        fillColor: Colors.white,
                      ),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul refleksi wajib diisi.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // Input isi refleksi.
                    TextFormField(
                      controller: _contentController,
                      enabled: !viewModel.isBusy,

                      minLines: 6,
                      maxLines: 10,

                      textCapitalization: TextCapitalization.sentences,

                      decoration: InputDecoration(
                        labelText: 'Isi Refleksi',
                        hintText: 'Tuliskan refleksi pribadi Anda...',

                        alignLabelWithHint: true,

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),

                        filled: true,
                        fillColor: Colors.white,
                      ),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Isi refleksi wajib diisi.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 30),

                    // Tombol Simpan Refleksi.
                    SizedBox(
                      width: double.infinity,
                      height: 52,

                      child: ElevatedButton.icon(
                        onPressed: viewModel.isBusy ? null : _saveJournal,

                        icon: viewModel.isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_rounded),

                        label: Text(
                          viewModel.isSaving
                              ? 'Menyimpan...'
                              : 'Simpan Refleksi',
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: darkGreen,
                          foregroundColor: gold,
                          disabledBackgroundColor: Colors.grey,

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
