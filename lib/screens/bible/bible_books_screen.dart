import 'package:flutter/material.dart';

import '../../models/bible_book.dart';
import '../../services/bible_database_service.dart';
import 'bible_chapters_screen.dart';

class BibleBooksScreen extends StatefulWidget {
  const BibleBooksScreen({super.key});

  @override
  State<BibleBooksScreen> createState() => _BibleBooksScreenState();
}

class _BibleBooksScreenState extends State<BibleBooksScreen> {
  static const Color darkGreen = Color(0xFF00513C);
  static const Color backgroundCream = Color(0xFFF8F5EE);
  static const Color lightGreen = Color(0xFFE4EFE8);
  static const Color textColor = Color(0xFF263238);

  static const Color gold = Color(0xFFE9C46A);
  static const Color lightGold = Color(0xFFFFF0C7);
  static const Color darkGold = Color(0xFF8A641B);

  late final Future<List<BibleBook>> _booksFuture;

  // Status masing-masing kelompok kitab.
  bool _oldTestamentExpanded = true;
  bool _newTestamentExpanded = false;

  @override
  void initState() {
    super.initState();
    _booksFuture = BibleDatabaseService.getBooks();
  }

  void _toggleSection(bool isOldTestament) {
    setState(() {
      if (isOldTestament) {
        _oldTestamentExpanded = !_oldTestamentExpanded;
      } else {
        _newTestamentExpanded = !_newTestamentExpanded;
      }
    });
  }

  Widget _buildSection({
    required String title,
    required List<BibleBook> books,
    required bool isOldTestament,
  }) {
    final bool isExpanded = isOldTestament
        ? _oldTestamentExpanded
        : _newTestamentExpanded;

    final Color headerColor = isOldTestament ? darkGreen : gold;

    final Color headerTextColor = isOldTestament ? gold : darkGreen;

    final Color avatarColor = isOldTestament ? lightGreen : lightGold;

    final Color accentColor = isOldTestament ? darkGreen : darkGold;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          // HEADER KELOMPOK KITAB
          Material(
            color: headerColor,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _toggleSection(isOldTestament),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$title (${books.length} kitab)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: headerTextColor,
                        ),
                      ),
                    ),

                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        color: headerTextColor,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // DAFTAR KITAB DENGAN ANIMASI BUKA/TUTUP
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: books.map((book) {
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: avatarColor,
                            child: Text(
                              '${book.id}',
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            book.name,
                            style: const TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${book.chapterCount} pasal',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 14,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: accentColor,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    BibleChaptersScreen(book: book),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,

      appBar: AppBar(
        title: const Text('Alkitab Digital AYT'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      body: FutureBuilder<List<BibleBook>>(
        future: _booksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: darkGreen),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat daftar kitab: ${snapshot.error}'),
            );
          }

          final books = snapshot.data ?? [];

          if (books.isEmpty) {
            return const Center(child: Text('Daftar kitab tidak ditemukan.'));
          }

          final oldTestament = books
              .where((book) => book.isOldTestament)
              .toList();

          final newTestament = books
              .where((book) => book.isNewTestament)
              .toList();

          return ListView(
            children: [
              const SizedBox(height: 12),

              _buildSection(
                title: 'PERJANJIAN LAMA',
                books: oldTestament,
                isOldTestament: true,
              ),

              _buildSection(
                title: 'PERJANJIAN BARU',
                books: newTestament,
                isOldTestament: false,
              ),

              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
