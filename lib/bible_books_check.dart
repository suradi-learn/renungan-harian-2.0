import 'package:flutter/material.dart';

import 'screens/bible/bible_books_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BibleBooksCheckApp());
}

class BibleBooksCheckApp extends StatelessWidget {
  const BibleBooksCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BibleBooksScreen(),
    );
  }
}
