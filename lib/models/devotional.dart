class Devotional {
  final int id;
  final String title;
  final String verseReference;
  final String verseText;
  final String content;
  final String closing;
  final int month;
  final int day;

  const Devotional({
    required this.id,
    required this.title,
    required this.verseReference,
    required this.verseText,
    required this.content,
    required this.closing,
    required this.month,
    required this.day,
  });

  factory Devotional.fromJson(Map<String, dynamic> json) {
    return Devotional(
      id: json['id'] as int,
      title: json['title']?.toString() ?? '',
      verseReference: json['verseReference']?.toString() ?? '',
      verseText: json['verseText']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      closing: json['closing']?.toString() ?? '',
      month: json['month'] as int,
      day: json['day'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'verseReference': verseReference,
      'verseText': verseText,
      'content': content,
      'closing': closing,
      'month': month,
      'day': day,
    };
  }
}
