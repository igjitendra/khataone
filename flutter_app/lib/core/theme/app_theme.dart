import 'dart:io';

import 'package:flutter/material.dart';

class KhataColors {
  static const Color brandNavy = Color(0xFF1D254C);
  static const Color brandIndigo = Color(0xFF4953CF);
  static const Color brandIndigoLight = Color(0xFFECEEFA);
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
  static const Color darkSoftIndigo = Color(0xFF212642);

  // Light surface tokens
  static const Color lightBg = Color(0xFFF5F6FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE6E8F2);
  static const Color mutedSlate = Color(0xFF6B7488);

  static Color softIndigo(bool isDark) =>
      isDark ? darkSoftIndigo : brandIndigoLight;

  static Color softCoral(bool isDark) =>
      isDark ? const Color(0xFF342122) : const Color(0xFFFCECE8);

  static Color softEmerald(bool isDark) =>
      isDark ? const Color(0xFF152D24) : const Color(0xFFE7F7F0);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KhataColors.brandIndigo,
      primary: KhataColors.brandIndigo,
      secondary: KhataColors.accentCoral,
      tertiary: KhataColors.emerald,
      surface: KhataColors.lightSurface,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: scheme,
      scaffoldBackgroundColor: KhataColors.lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: KhataColors.lightBg,
        foregroundColor: Color(0xFF141726),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: KhataColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KhataColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KhataColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: KhataColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: KhataColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: KhataColors.brandIndigo,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KhataColors.brandIndigo,
      primary: KhataColors.navIndigo,
      secondary: KhataColors.accentCoral,
      tertiary: KhataColors.emeraldBright,
      surface: KhataColors.darkSurface,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: scheme,
      scaffoldBackgroundColor: KhataColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: KhataColors.darkBg,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: KhataColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KhataColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KhataColors.darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: KhataColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: KhataColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: KhataColors.navIndigo,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Renders a local business logo file asynchronously via [Image.file] without
/// calling synchronous `File.existsSync()` during widget `build()`.
class SafeShopLogo extends StatelessWidget {
  final String logoPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  const SafeShopLogo({
    super.key,
    required this.logoPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = logoPath.trim();
    if (trimmed.isEmpty) return fallback;
    return Image.file(
      File(trimmed),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
