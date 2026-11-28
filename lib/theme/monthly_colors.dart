import 'package:flutter/material.dart';

class MonthlyColors {
  static Color getCardColor(int month) {
    return switch (month) {
      1 => const Color(0xFFD6E3F0),
      2 => const Color(0xFFE8C9CE),
      3 => const Color(0xFFE0CFC5),
      4 => const Color(0xFFDCC9D6),
      5 => const Color(0xFFD6DBC8),
      6 => const Color(0xFFE6CFC9),
      7 => const Color(0xFFD3DFEA),
      8 => const Color(0xFFEBC6C6),
      9 => const Color(0xFFE0CFC8),
      10 => const Color(0xFFE3CDD3),
      11 => const Color(0xFFD5DCCD),
      12 => const Color(0xFFE7CFCB),
      _ => Colors.white,
    };
  }

  static Color getTitleColor(int month) {
    return switch (month) {
      1 => const Color(0xFF3A5A80),
      2 => const Color(0xFF7A2632),
      3 => const Color(0xFF5A3326),
      4 => const Color(0xFF6A3E5C),
      5 => const Color(0xFF3F4A30),
      6 => const Color(0xFF7A3227),
      7 => const Color(0xFF2F4C68),
      8 => const Color(0xFFB03030),
      9 => const Color(0xFF5A231C),
      10 => const Color(0xFF5A343E),
      11 => const Color(0xFF2F3B29),
      12 => const Color(0xFF8C3B30),
      _ => Colors.black,
    };
  }

  static Color get currentCardColor {
    return getCardColor(DateTime.now().month);
  }

  static Color get currentTitleColor {
    return getTitleColor(DateTime.now().month);
  }
}