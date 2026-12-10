import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/bible_reading_plan.dart';

typedef ReadingPlanAssetLoader = Future<String> Function(String path);

class BibleReadingPlanService {
  static const String assetPath = 'assets/database/bible_reading_plan.json';

  static const int totalDays = 365;
  static const int newTestamentDays = 260;

  final ReadingPlanAssetLoader _assetLoader;

  List<BibleReadingPlan>? _cachedPlans;

  BibleReadingPlanService({ReadingPlanAssetLoader? assetLoader})
    : _assetLoader = assetLoader ?? ((path) => rootBundle.loadString(path));

  Future<List<BibleReadingPlan>> getAllPlans() async {
    final cachedPlans = _cachedPlans;

    if (cachedPlans != null) {
      return cachedPlans;
    }

    final jsonString = await _assetLoader(assetPath);

    final decoded = jsonDecode(jsonString);

    if (decoded is! List<dynamic>) {
      throw const FormatException('Dataset rencana bacaan harus berupa List.');
    }

    final plans = decoded
        .map((item) => BibleReadingPlan.fromJson(item as Map<String, dynamic>))
        .toList();

    _validatePlans(plans);

    final immutablePlans = List<BibleReadingPlan>.unmodifiable(plans);

    _cachedPlans = immutablePlans;

    return immutablePlans;
  }

  Future<BibleReadingPlan> getPlanByDay(int day) async {
    if (day < 1 || day > totalDays) {
      throw RangeError.range(day, 1, totalDays, 'day');
    }

    final plans = await getAllPlans();

    return plans[day - 1];
  }

  void clearCache() {
    _cachedPlans = null;
  }

  void _validatePlans(List<BibleReadingPlan> plans) {
    if (plans.length != totalDays) {
      throw const FormatException(
        'Dataset harus memiliki tepat 365 sesi bacaan.',
      );
    }

    final chapterKeys = <String>{};
    final oldTestamentBooks = <int>{};
    final newTestamentBooks = <int>{};

    int oldTestamentChapters = 0;
    int newTestamentChapters = 0;
    int totalVerses = 0;

    int previousOldTestamentOrder = 0;
    int previousNewTestamentOrder = 0;

    for (int index = 0; index < plans.length; index++) {
      final plan = plans[index];
      final expectedDay = index + 1;

      if (plan.day != expectedDay) {
        throw FormatException(
          'Urutan hari tidak valid pada hari $expectedDay.',
        );
      }

      if (plan.oldTestament.isEmpty) {
        throw FormatException('Bacaan PL kosong pada hari ${plan.day}.');
      }

      if (plan.day <= newTestamentDays) {
        if (plan.newTestament.length != 1) {
          throw FormatException(
            'Hari ${plan.day} harus memiliki satu pasal PB.',
          );
        }
      } else if (plan.newTestament.isNotEmpty) {
        throw FormatException(
          'Bacaan PB tidak seharusnya tersedia '
          'pada hari ${plan.day}.',
        );
      }

      int dailyVerses = 0;

      for (final chapter in plan.oldTestament) {
        if (chapter.book < 1 || chapter.book > 39) {
          throw FormatException(
            'ID kitab PL tidak valid pada hari ${plan.day}.',
          );
        }

        _validateChapter(chapter, chapterKeys);

        final order = chapter.book * 1000 + chapter.chapter;

        if (order <= previousOldTestamentOrder) {
          throw const FormatException('Urutan pasal PL tidak valid.');
        }

        previousOldTestamentOrder = order;

        oldTestamentBooks.add(chapter.book);
        oldTestamentChapters++;
        dailyVerses += chapter.verses;
      }

      for (final chapter in plan.newTestament) {
        if (chapter.book < 40 || chapter.book > 66) {
          throw FormatException(
            'ID kitab PB tidak valid pada hari ${plan.day}.',
          );
        }

        _validateChapter(chapter, chapterKeys);

        final order = chapter.book * 1000 + chapter.chapter;

        if (order <= previousNewTestamentOrder) {
          throw const FormatException('Urutan pasal PB tidak valid.');
        }

        previousNewTestamentOrder = order;

        newTestamentBooks.add(chapter.book);
        newTestamentChapters++;
        dailyVerses += chapter.verses;
      }

      if (plan.totalVerses != dailyVerses) {
        throw FormatException('Total ayat tidak sesuai pada hari ${plan.day}.');
      }

      totalVerses += dailyVerses;
    }

    if (oldTestamentBooks.length != 39) {
      throw const FormatException('Dataset harus mencakup 39 kitab PL.');
    }

    if (newTestamentBooks.length != 27) {
      throw const FormatException('Dataset harus mencakup 27 kitab PB.');
    }

    if (oldTestamentChapters != 929) {
      throw const FormatException('Jumlah pasal PL harus tepat 929.');
    }

    if (newTestamentChapters != 260) {
      throw const FormatException('Jumlah pasal PB harus tepat 260.');
    }

    if (totalVerses != 31102) {
      throw const FormatException('Jumlah ayat harus tepat 31102.');
    }
  }

  void _validateChapter(BibleReadingChapter chapter, Set<String> chapterKeys) {
    if (chapter.chapter < 1 || chapter.chapter > 150) {
      throw FormatException(
        'Nomor pasal tidak valid: '
        '${chapter.book}:${chapter.chapter}.',
      );
    }

    if (chapter.verses < 1) {
      throw FormatException(
        'Jumlah ayat tidak valid: '
        '${chapter.book}:${chapter.chapter}.',
      );
    }

    final key = '${chapter.book}:${chapter.chapter}';

    if (!chapterKeys.add(key)) {
      throw FormatException('Duplikasi pasal ditemukan: $key.');
    }
  }
}
