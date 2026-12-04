import 'package:flutter/material.dart';

/// Design tokens taken from the ImuniKu Figma prototype.
class AppColors {
  static const teal = Color(0xFF00BFA6);
  static const cyan = Color(0xFF00B8D9);
  static const tealDark = Color(0xFF00897B);
  static const ink = Color(0xFF1E293B);
  static const muted = Color(0xFF64748B);
  static const bg = Color(0xFFF4F9F9);
  static const mint = Color(0xFFD5F7F0);
  static const yellowSoft = Color(0xFFFFF3C4);
  static const amber = Color(0xFFB7791F);
  static const whiteA20 = Color(0x33FFFFFF);
  static const whiteA70 = Color(0xB3FFFFFF);

  static const gradient = LinearGradient(
    colors: [teal, cyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.teal),
    scaffoldBackgroundColor: AppColors.bg,
  );
}