import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/devotional.dart';

class DevotionalService {
  static final Uri _url = Uri.https(
    'adaptable-patience-production-9bcf.up.railway.app',
    '/api/devotionals',
  );

  Future<List<Devotional>> getDevotionals() async {
    final response = await http.get(_url).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('API mengembalikan HTTP ${response.statusCode}');
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;

    return data
        .map((item) => Devotional.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
