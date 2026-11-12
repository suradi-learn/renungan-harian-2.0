class BibleBook {
  final int id;
  final String name;
  final String abbreviation;
  final int chapterCount;

  const BibleBook({
    required this.id,
    required this.name,
    required this.abbreviation,
    required this.chapterCount,
  });

  // Menentukan kelompok Perjanjian
  bool get isOldTestament => id >= 1 && id <= 39;

  bool get isNewTestament => id >= 40 && id <= 66;

  String get testament =>
      isOldTestament ? 'Perjanjian Lama' : 'Perjanjian Baru';

  // Mengubah hasil query SQLite menjadi objek BibleBook
  factory BibleBook.fromMap(Map<String, Object?> map, {required String name}) {
    return BibleBook(
      id: map['book'] as int,
      name: name,
      abbreviation: map['abbr'] as String,
      chapterCount: map['total_chapters'] as int,
    );
  }
}
