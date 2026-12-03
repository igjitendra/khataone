import 'package:flutter/material.dart';

class KhataColors {
  static const Color brandNavy = Color(0xFF1D254C);
  static const Color brandIndigo = Color(0xFF4953CF);
  static const Color accentCoral = Color(0xFFF2765E);
  static const Color emerald = Color(0xFF2FB27C);
  static const Color emeraldBright = Color(0xFF3ECB90);
  static const Color amber = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  // Navigation & accent tokens (aligned with Khazana Home/Nav design)
  static const Color navIndigo = Color(0xFF6E79F5);
  static const Color navIndigoLight = Color(0xFF7883FA);
  static const Color navIndigoDeep = Color(0xFF535EE6);
  static const Color navDarkBg = Color(0xFF13151C);
  static const Color navDarkBorder = Color(0xFF232734);
  static const Color navInactive = Color(0xFF7B8196);

  // Dark surface tokens
  static const Color darkBg = Color(0xFF0F1115);
  static const Color darkSurface = Color(0xFF171A21);
  static const Color darkCard = Color(0xFF1E222B);
  static const Color darkBorder = Color(0xFF2A2F3A);

  // Light surface tokens
  static const Color lightBg = Color(0xFFF5F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color mutedSlate = Color(0xFF6B7488);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KhataColors.brandNavy,
      primary: KhataColors.brandNavy,
      secondary: KhataColors.accentCoral,
      tertiary: KhataColors.emerald,
      surface: KhataColors.lightSurface,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KhataColors.lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: KhataColors.lightSurface,
        foregroundColor: KhataColors.brandNavy,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        color: KhataColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: KhataColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KhataColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KhataColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KhataColors.lightBorder),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KhataColors.brandIndigo,
      primary: KhataColors.brandIndigo,
      secondary: KhataColors.accentCoral,
      tertiary: KhataColors.emeraldBright,
      surface: KhataColors.darkSurface,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KhataColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: KhataColors.darkSurface,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: KhataColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: KhataColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KhataColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KhataColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KhataColors.darkBorder),
        ),
      ),
    );
  }
}
