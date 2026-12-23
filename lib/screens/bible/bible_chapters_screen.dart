import 'package:flutter/material.dart';

import '../../models/bible_book.dart';
import 'bible_reader_screen.dart';

class BibleChaptersScreen extends StatelessWidget {
  final BibleBook book;

  const BibleChaptersScreen({super.key, required this.book});

  static const Color darkGreen = Color(0xFF00513C);
  static const Color backgroundCream = Color(0xFFF8F5EE);

  // Warna Perjanjian Lama
  static const Color lightGreen = Color(0xFFE4EFE8);
  static const Color borderGreen = Color(0xFFB7D3C3);

  // Warna Perjanjian Baru
  static const Color lightGold = Color(0xFFFFF0C7);
  static const Color gold = Color(0xFFE9C46A);
  static const Color darkGold = Color(0xFF8A641B);

  @override
  Widget build(BuildContext context) {
    // Menentukan warna berdasarkan kelompok kitab.
    final bool isOldTestament = book.isOldTestament;

    final Color cardColor = isOldTestament ? lightGreen : lightGold;

    final Color borderColor = isOldTestament ? borderGreen : gold;

    final Color numberColor = isOldTestament ? darkGreen : darkGold;

    return Scaffold(
      backgroundColor: backgroundCream,

      appBar: AppBar(
        title: Text(book.name),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          // JUDUL HALAMAN
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Text(
              'Pilih Pasal - ${book.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
          ),

          // GRID NOMOR PASAL
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 68,
              ),
              itemCount: book.chapterCount,
              itemBuilder: (context, index) {
                final chapter = index + 1;

                return Material(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BibleReaderScreen(book: book, chapter: chapter),
                        ),
                      );
                    },
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: Text(
                        '$chapter',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: numberColor,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
