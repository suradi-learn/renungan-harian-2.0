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
  late final Future<List<BibleBook>> _booksFuture;

  @override
  void initState() {
    super.initState();
    _booksFuture = BibleDatabaseService.getBooks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alkitab Digital AYT'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<BibleBook>>(
        future: _booksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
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
              _buildSection('PERJANJIAN LAMA', oldTestament),
              _buildSection('PERJANJIAN BARU', newTestament),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection(String title, List<BibleBook> books) {
    return ExpansionTile(
      title: Text(
        '$title (${books.length} kitab)',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
      initiallyExpanded: true,
      children: books.map((book) {
        return ListTile(
          leading: CircleAvatar(child: Text('${book.id}')),
          title: Text(book.name),
          subtitle: Text('${book.chapterCount} pasal'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BibleChaptersScreen(book: book),
              ),
            );
          },
        );
      }).toList(),
    );
  }
}
