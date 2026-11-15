import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'screens/bible/bible_books_screen.dart';

import 'screens/dashboard/dashboard_screen.dart';

void main() {
  runApp(const AppRoot());
}

Future<Map<String, dynamic>?> cekRenunganHariIni() async {
  final url = Uri.https(
    'adaptable-patience-production-9bcf.up.railway.app',
    '/api/devotionals',
  );

  try {
    final response = await http.get(url).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('API mengembalikan HTTP ${response.statusCode}');
    }

    final daftar = jsonDecode(utf8.decode(response.bodyBytes)) as List;

    final hariIni = DateTime.now();

    debugPrint(
      'Tanggal perangkat: ${hariIni.day}/${hariIni.month}/${hariIni.year}',
    );

    for (final item in daftar) {
      final renungan = item as Map<String, dynamic>;

      if (renungan['month'] == hariIni.month &&
          renungan['day'] == hariIni.day) {
        debugPrint('Renungan ditemukan!');
        debugPrint('Judul: ${renungan['title']}');
        debugPrint('Referensi ayat: ${renungan['verseReference']}');
        debugPrint('Teks ayat: ${renungan['verseText']}');

        return renungan;
      }
    }

    debugPrint('Renungan untuk tanggal hari ini tidak ditemukan.');

    return null;
  } catch (error) {
    debugPrint('Gagal memuat renungan: $error');
    rethrow;
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool isFavorite = false;

  late Future<Map<String, dynamic>?> futureRenungan;

  @override
  void initState() {
    super.initState();

    futureRenungan = cekRenunganHariIni();
  }

  List<String> daftarRenungan = [
    'Percaya kepada Tuhan',
    'Hidup dalam Kasih',
    'Jangan Takut',
  ];

  void toggleFavorite() {
    debugPrint('Tombol Favorit ditekan');

    debugPrint(daftarRenungan[0]);
    debugPrint(daftarRenungan[1]);

    setState(() {
      isFavorite = !isFavorite;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,

        body: Center(
          child: Container(
            width: 320,

            // jarak di luar Container
            margin: const EdgeInsets.all(20),

            // jarak di dalam Container
            padding: const EdgeInsets.all(20),

            // Dekorasi kartu renungan
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green, width: 2),
            ),

            // Menyusun widget secara vertikal
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,

              children: [
                Image.asset(
                  'assets/images/master.png',
                  width: 150,
                  height: 100,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 10),
                // Judul aplikasi
                const Text(
                  'RENUNGAN HARIAN',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),

                const SizedBox(height: 15),

                // Menampilkan data renungan dari Railway API
                FutureBuilder<Map<String, dynamic>?>(
                  future: futureRenungan,
                  builder: (context, snapshot) {
                    // Kondisi 1: Data sedang dimuat
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      );
                    }

                    // Kondisi 2: Terjadi kesalahan
                    if (snapshot.hasError) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Gagal mengambil data renungan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.red),
                          ),

                          const SizedBox(height: 12),

                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                futureRenungan = cekRenunganHariIni();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      );
                    }

                    // Kondisi 3: Renungan tidak ditemukan
                    if (!snapshot.hasData) {
                      return const Text(
                        'Renungan hari ini belum tersedia.',
                        textAlign: TextAlign.center,
                      );
                    }

                    // Kondisi 4: Data berhasil diperoleh
                    final renungan = snapshot.data!;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Judul renungan
                        Text(
                          renungan['title']?.toString() ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Referensi ayat
                        Text(
                          renungan['verseReference']?.toString() ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Teks ayat
                        Text(
                          renungan['verseText']?.toString() ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                // Menyusun ikon dan teks secara horizontal
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: toggleFavorite,
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: Colors.red,
                        size: 24,
                      ),
                    ),

                    const SizedBox(width: 8),

                    const Text(
                      'Favorit',
                      style: TextStyle(fontSize: 18, color: Colors.black87),
                    ),
                  ],
                ), // Penutup Row

                const SizedBox(height: 20),

                const Text(
                  'DAFTAR RENUNGAN',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    itemCount: daftarRenungan.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(
                          Icons.menu_book,
                          color: Colors.green,
                        ),
                        title: Text(daftarRenungan[index]),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

               const SizedBox(height: 20),

                Builder(
                  builder: (navigatorContext) {
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            navigatorContext,
                            MaterialPageRoute(
                              builder: (context) => const BibleBooksScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.menu_book),
                        label: const Text('Baca Alkitab'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    );
                  },
                ),
              ], // Penutup children milik Column
            ), // Penutup Column
          ), // Penutup Container
        ), // Penutup Center
      ), // Penutup Scaffold
    ); // Penutup MaterialApp
  } // Penutup build()
} 

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Renungan Harian 2.0',
      home: const DashboardScreen(),
      routes: {
        '/renungan': (context) => const MyApp(),
      },
    );
  }
}
  // Penutup _MyAppStateconst SizedBox(height: 20),
