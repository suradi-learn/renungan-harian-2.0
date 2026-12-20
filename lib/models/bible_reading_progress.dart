class BibleReadingProgress {
  final int day;
  final bool isCompleted;
  final DateTime? completedAt;

  const BibleReadingProgress({
    required this.day,
    required this.isCompleted,
    this.completedAt,
  });

  // Mengubah objek progress menjadi data SQLite.
  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'is_completed': isCompleted ? 1 : 0,
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  // Membentuk objek progress dari data SQLite.
  factory BibleReadingProgress.fromMap(Map<String, dynamic> map) {
    final completedAt = map['completed_at'] as String?;

    return BibleReadingProgress(
      day: map['day'] as int,
      isCompleted: (map['is_completed'] as int) == 1,
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
    );
  }
}
