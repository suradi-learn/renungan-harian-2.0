import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/tumbuh_dalam_kasih.dart';

class TumbuhDalamKasihService {
  static const String _jsonPath =
      'assets/database/tumbuh_dalam_kasih_flutter.json';

  Future<List<TumbuhDalamKasih>> getPostingan() async {
    final String jsonString = await rootBundle.loadString(_jsonPath);

    final dynamic decoded = jsonDecode(jsonString);

    if (decoded is! List) {
      throw const FormatException(
        'Format JSON Tumbuh dalam Kasih harus berupa List.',
      );
    }

    final List<TumbuhDalamKasih> postingan = decoded.map((item) {
      return TumbuhDalamKasih.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();

    // Postingan terbaru ditampilkan terlebih dahulu.
    postingan.sort((a, b) => b.tanggalUtc.compareTo(a.tanggalUtc));

    return postingan;
  }
}
