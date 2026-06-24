import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const background = Color(0xFFF8F9FA);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF1A1A2E);
  static const accent = Color(0xFF4361EE);
  static const textPrimary = Color(0xFF1A1A2E);
  /// #495057 on #F8F9FA ≈ 7:1 — đạt WCAG AA
  static const textSecondary = Color(0xFF495057);
  static const divider = Color(0xFFE9ECEF);

  static const darkBackground = Color(0xFF0D0D1A);
  static const darkSurface = Color(0xFF1A1A2E);
  static const darkTextPrimary = Color(0xFFF8F9FA);
  static const darkTextSecondary = Color(0xFFADB5BD);
}

const categoryColors = <String, Color>{
  'technology': Color(0xFF4361EE),
  'economy': Color(0xFF2EC4B6),
  'gaming': Color(0xFFE63946),
  'sports': Color(0xFF06D6A0),
  'science': Color(0xFF8338EC),
  'world': Color(0xFFFF9F1C),
};

Color categoryColorFor(String slug) {
  return categoryColors[slug] ?? AppColors.accent;
}
