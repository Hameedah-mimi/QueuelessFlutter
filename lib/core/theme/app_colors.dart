import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand (refined, non-neon)
  static const Color navy = Color(0xFF102A43);
  static const Color teal = Color(0xFF0F9690);
  static const Color tealBright = Color(
    0xFF34A89E,
  ); // Calm sage-teal for dark mode accents
  static const Color darkPrimary = Color(
    0xFF15857F,
  ); // Rich deep teal for dark buttons
  static const Color lightTeal = Color(0xFFE6F6F5);

  // Light surfaces
  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  // Dark surfaces (calm slate-charcoal instead of harsh neon-blue black)
  static const Color darkBg = Color(0xFF0E141B);
  static const Color darkSurface = Color(0xFF161F2B);
  static const Color darkElevated = Color(0xFF1D2838);
  static const Color darkBorder = Color(0xFF263345);
  static const Color darkNavy = Color(0xFF1A2433);
  static const Color darkNavy2 = Color(0xFF202C3D);

  // Text
  static const Color darkText = Color(0xFF0F172A);
  static const Color mutedText = Color(0xFF64748B);
  static const Color darkMutedText = Color(0xFF94A3B8);
  static const Color lightText = Color(0xFFF1F5F9);

  // Semantic
  static const Color success = Color(0xFF1E9E6A);
  static const Color warning = Color(0xFFE5951A);
  static const Color error = Color(0xFFDC3558);
}
