import 'package:flutter/material.dart';

class AppPalette {
  AppPalette._();

  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFF03DAC6);
  static const Color accent = Color(0xFFFF6B6B);
  static const Color background = Color(0xFF0D0D1A);
  static const Color surface = Color(0xFF1A1A2E);
  static const Color surfaceHigher = Color(0xFF252540);
  static const Color surfaceElevated = Color(0xFF2D2D4A);
  static const Color textPrimary = Color(0xFFE8E8F0);
  static const Color textSecondary = Color(0xFFA0A0B8);
  static const Color textHint = Color(0xFF6A6A82);
  static const Color divider = Color(0xFF3A3A5C);
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF03DAC6)],
  );

  static const Color timelineBackground = Color(0xFF0F0F1E);
  static const Color timelineTrack = Color(0xFF1E1E3A);
  static const Color timelineCursor = Color(0xFF6C63FF);
}
