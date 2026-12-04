import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/journal_entry.dart';
import '../../viewmodels/journal_viewmodel.dart';

class JournalEditorScreen extends StatefulWidget {
  final int? devotionalId;
  final JournalEntry? journal;

  const JournalEditorScreen({super.key, this.devotionalId, this.journal});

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

  // Menentukan apakah editor berada dalam mode edit.
  bool get isEditMode => widget.journal != null;

  @override
  void initState() {
    super.initState();

    if (isEditMode) {
      _titleController.text = widget.journal!.title;
      _contentController.text = widget.journal!.content;
    }
  }

  // Menyimpan atau memperbarui jurnal melalui ViewModel.
  Future<void> _saveJournal() async {
    final viewModel = context.read<JournalViewModel>();

    if (viewModel.isBusy) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    bool success;

    if (isEditMode) {
      final journalId = widget.journal!.id;

      if (journalId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ID jurnal tidak tersedia.'),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      // UPDATE: Memperbarui jurnal yang sudah tersedia.
      success = await viewModel.updateJournal(
        id: journalId,
        title: _titleController.text,
        content: _contentController.text,
      );
    } else {
      // CREATE: Menyimpan jurnal baru.
      success = await viewModel.createJournal(
        devotionalId: widget.devotionalId,
        title: _titleController.text,
        content: _contentController.text,
      );
    }

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditMode
                ? 'Jurnal refleksi berhasil diperbarui.'
                : 'Jurnal refleksi berhasil disimpan.',
          ),
          backgroundColor: darkGreen,
        ),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.errorMessage ??
                (isEditMode
                    ? 'Gagal memperbarui jurnal refleksi.'
                    : 'Gagal menyimpan jurnal refleksi.'),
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
        title: Text(isEditMode ? 'Edit Jurnal' : 'Jurnal Refleksi'),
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
                    Text(
                      isEditMode
                          ? 'Edit Refleksi Anda'
                          : 'Tuliskan Refleksi Anda',
                      style: const TextStyle(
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
                              : isEditMode
                              ? 'Simpan Perubahan'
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
