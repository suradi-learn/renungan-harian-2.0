import 'package:flutter/material.dart';

import 'services/bible_database_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const BibleDatabaseCheckApp());
}

class BibleDatabaseCheckApp extends StatelessWidget {
  const BibleDatabaseCheckApp({super.key});

  Future<List<Map<String, Object?>>> loadBible() async {
    return BibleDatabaseService.getVerses(book: 1, chapter: 1);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Pengujian Alkitab AYT'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: FutureBuilder<List<Map<String, Object?>>>(
          future: loadBible(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('ERROR: ${snapshot.error}'),
                ),
              );
            }

            final verses = snapshot.data ?? [];

            if (verses.isEmpty) {
              return const Center(child: Text('Tidak ada ayat ditemukan.'));
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Kejadian Pasal 1 — ${verses.length} ayat',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: verses.length,
                    itemBuilder: (context, index) {
                      final verse = verses[index];

                      final verseNumber = verse['verse'];
                      final verseText = (verse['text'] as String)
                          .replaceAll('<t />', '')
                          .trim();

                      return ListTile(
                        leading: CircleAvatar(child: Text('$verseNumber')),
                        title: Text(verseText),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
