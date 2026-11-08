import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool isFavorite = false;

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

                // Subjudul
                const Text(
                  'Tumbuh Dalam Kasih',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 20),

                // Referensi ayat
                const Text(
                  'Amsal 3:5',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                // Isi ayat sebagai teks latihan
                const Text(
                  'Percayalah kepada TUHAN dengan segenap hatimu '
                  'dan janganlah bersandar kepada pengertianmu sendiri.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 25),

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
                ), // Penutup SizedBox
              ], // Penutup children milik Column
            ), // Penutup Column
          ), // Penutup Container
        ), // Penutup Center
      ), // Penutup Scaffold
    ); // Penutup MaterialApp
  } // Penutup build()
} // Penutup _MyAppState
