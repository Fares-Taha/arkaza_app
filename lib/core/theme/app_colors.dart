import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static bool isDark = false; // default light mode

  // Primary
  static Color get black => isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
  static Color get white => isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

  // Grays
  static Color get gray900 => isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF); // Deep AMOLED black
  static Color get gray800 => isDark ? const Color(0xFF0E0E0E) : const Color(0xFFFAFAFA); // Very dark gray for inputs/containers
  static Color get gray700 => isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF5F5F5); // Dark gray for borders/dividers
  static Color get gray600 => isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE0E0E0);
  static Color get gray500 => isDark ? const Color(0xFF4E4E4E) : const Color(0xFFBDBDBD);
  static Color get gray400 => isDark ? const Color(0xFF8E8E8E) : const Color(0xFF8E8E8E);
  static Color get gray300 => isDark ? const Color(0xFFBDBDBD) : const Color(0xFF4E4E4E);
  static Color get gray200 => isDark ? const Color(0xFFE0E0E0) : const Color(0xFF2C2C2C);
  static Color get gray100 => isDark ? const Color(0xFFF5F5F5) : const Color(0xFF1C1C1C);
  static Color get gray50 => isDark ? const Color(0xFFFAFAFA) : const Color(0xFF000000);

  // Accent
  static Color get accent => isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000); // Pure white accent
  static Color get accentLight => isDark ? const Color(0xFFE0E0E0) : const Color(0xFF1C1C1C); // Silver/light gray accent

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA726);
  static const Color orange = Color(0xFFFF9800);
  static const Color info = Color(0xFF42A5F5);

  // Surfaces (Dark)
  static Color get surfaceDark => isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
  static Color get surfaceDarkVariant => isDark ? const Color(0xFF0E0E0E) : const Color(0xFFFAFAFA); // Dark charcoal card background
  static Color get onSurfaceDark => isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

  // Surfaces (Light)
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceLightVariant = Color(0xFFF5F5F5);
  static const Color onSurfaceLight = Color(0xFF000000);
}
