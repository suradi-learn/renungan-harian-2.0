class BibleReadingChapter {
  final int book;
  final int chapter;
  final int verses;

  const BibleReadingChapter({
    required this.book,
    required this.chapter,
    required this.verses,
  });

  factory BibleReadingChapter.fromJson(Map<String, dynamic> json) {
    return BibleReadingChapter(
      book: json['book'] as int,
      chapter: json['chapter'] as int,
      verses: json['verses'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {'book': book, 'chapter': chapter, 'verses': verses};
  }
}

class BibleReadingPlan {
  final int day;
  final int totalVerses;
  final List<BibleReadingChapter> oldTestament;
  final List<BibleReadingChapter> newTestament;

  BibleReadingPlan({
    required this.day,
    required this.totalVerses,
    required List<BibleReadingChapter> oldTestament,
    required List<BibleReadingChapter> newTestament,
  }) : oldTestament = List<BibleReadingChapter>.unmodifiable(oldTestament),
       newTestament = List<BibleReadingChapter>.unmodifiable(newTestament);

  factory BibleReadingPlan.fromJson(Map<String, dynamic> json) {
    return BibleReadingPlan(
      day: json['day'] as int,
      totalVerses: json['total_verses'] as int,
      oldTestament: (json['old_testament'] as List<dynamic>)
          .map(
            (item) =>
                BibleReadingChapter.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      newTestament: (json['new_testament'] as List<dynamic>)
          .map(
            (item) =>
                BibleReadingChapter.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'old_testament': oldTestament.map((chapter) => chapter.toJson()).toList(),
      'new_testament': newTestament.map((chapter) => chapter.toJson()).toList(),
      'total_verses': totalVerses,
    };
  }

  int get totalChapters => oldTestament.length + newTestament.length;

  bool get hasNewTestament => newTestament.isNotEmpty;
}
