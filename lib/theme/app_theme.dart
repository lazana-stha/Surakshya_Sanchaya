import 'package:flutter/material.dart';

class AppTheme {
  static const Color green = Color(0xFF176B55);
  static const Color background = Color(0xFFF5F8F6);
  static const Color red = Color(0xFFB3261E);

  static ThemeData get light {
    return ThemeData(
      // This family name matches pubspec.yaml.
      fontFamily: 'NotoSansDevanagari',
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(seedColor: green),
      useMaterial3: true,
    );
  }
}
