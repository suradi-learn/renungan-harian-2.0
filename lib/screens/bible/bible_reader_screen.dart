import 'package:flutter/material.dart';

import '../../models/bible_book.dart';
import '../../services/bible_database_service.dart';

class BibleReaderScreen extends StatefulWidget {
  final BibleBook book;
  final int chapter;

  const BibleReaderScreen({
    super.key,
    required this.book,
    required this.chapter,
  });

  @override
  State<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends State<BibleReaderScreen> {
  static const Color darkGreen = Color(0xFF00513C);
  static const Color backgroundCream = Color(0xFFF8F5EE);
  static const Color textColor = Color(0xFF263238);

  late final Future<List<Map<String, Object?>>> _versesFuture;

  @override
  void initState() {
    super.initState();

    _versesFuture = BibleDatabaseService.getVerses(
      book: widget.book.id,
      chapter: widget.chapter,
    );
  }

  void _goToChapter(int chapter) {
    if (chapter < 1 || chapter > widget.book.chapterCount) {
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BibleReaderScreen(book: widget.book, chapter: chapter),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,

      // APP BAR
      appBar: AppBar(
        title: Text('${widget.book.name} ${widget.chapter}'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      // NAVIGASI ANTAR-PASAL
      bottomNavigationBar: SafeArea(
        child: Container(
          color: backgroundCream,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // TOMBOL PASAL SEBELUMNYA
              SizedBox(
                width: 56,
                height: 44,
                child: OutlinedButton(
                  onPressed: widget.chapter > 1
                      ? () => _goToChapter(widget.chapter - 1)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: darkGreen,
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: darkGreen),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Icon(Icons.arrow_back, size: 22),
                ),
              ),

              // INFORMASI PASAL
              Text(
                'Pasal ${widget.chapter}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),

              // TOMBOL PASAL BERIKUTNYA
              SizedBox(
                width: 56,
                height: 44,
                child: OutlinedButton(
                  onPressed: widget.chapter < widget.book.chapterCount
                      ? () => _goToChapter(widget.chapter + 1)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: darkGreen,
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: darkGreen),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Icon(Icons.arrow_forward, size: 22),
                ),
              ),
            ],
          ),
        ),
      ),

      // ISI BACAAN ALKITAB
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _versesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: darkGreen),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat ayat: ${snapshot.error}'));
          }

          final verses = snapshot.data ?? [];

          if (verses.isEmpty) {
            return const Center(child: Text('Ayat tidak ditemukan.'));
          }

          return Column(
            children: [
              // JUDUL PASAL
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${widget.book.name} ${widget.chapter} '
                  '\u2014 ${verses.length} ayat',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
              ),

              // DAFTAR AYAT
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: verses.length,
                  itemBuilder: (context, index) {
                    final verse = verses[index];

                    final verseNumber = verse['verse'] as int;

                    final verseText = (verse['text'] as String)
                        .replaceAll('<t />', '')
                        .trim();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 36,
                            child: Text(
                              '$verseNumber',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: darkGreen,
                              ),
                            ),
                          ),

                          Expanded(
                            child: Text(
                              verseText,
                              style: const TextStyle(
                                fontSize: 17,
                                height: 1.6,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
