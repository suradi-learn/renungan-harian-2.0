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
      appBar: AppBar(
        title: Text('${widget.book.name} ${widget.chapter}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: widget.chapter > 1
                    ? () => _goToChapter(widget.chapter - 1)
                    : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Sebelumnya'),
              ),
              Text(
                'Pasal ${widget.chapter}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              OutlinedButton.icon(
                onPressed: widget.chapter < widget.book.chapterCount
                    ? () => _goToChapter(widget.chapter + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Berikutnya'),
              ),
            ],
          ),
        ),
      ),

      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _versesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final verses = snapshot.data ?? [];

          if (verses.isEmpty) {
            return const Center(child: Text('Ayat tidak ditemukan.'));
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${widget.book.name} ${widget.chapter} '
                  '— ${verses.length} ayat',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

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
                                color: Colors.blue,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              verseText,
                              style: const TextStyle(fontSize: 17, height: 1.6),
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
