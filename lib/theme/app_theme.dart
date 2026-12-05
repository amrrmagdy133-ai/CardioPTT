import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CardioColors {
  static const Color background = Color(0xFF070D11);
  static const Color panel      = Color(0xFF0F1A21);
  static const Color border     = Color(0xFF1E3039);
  static const Color ecg        = Color(0xFF22E58A);
  static const Color ppg        = Color(0xFF38BDF8);
  static const Color bp         = Color(0xFFFBBF24);
  static const Color muted      = Color(0xFF8FA3AD);
  static const Color text       = Color(0xFFE6F1F5);
  static const Color danger     = Color(0xFFEF4444);
  static const Color warning    = Color(0xFFF59E0B);
  static const Color gridMinor  = Color(0xFF11222B);
  static const Color gridMajor  = Color(0xFF1A313E);
}

class CardioTheme {
  static ThemeData build(bool isArabic) {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = isArabic
        ? GoogleFonts.cairoTextTheme(base.textTheme)
        : GoogleFonts.interTextTheme(base.textTheme);

    return base.copyWith(
      scaffoldBackgroundColor: CardioColors.background,
      colorScheme: const ColorScheme.dark(
        surface: CardioColors.panel,
        primary: CardioColors.ecg,
        secondary: CardioColors.ppg,
        tertiary: CardioColors.bp,
        error: CardioColors.danger,
        onSurface: CardioColors.text,
      ),
      textTheme: textTheme.apply(
        bodyColor: CardioColors.text,
        displayColor: CardioColors.text,
      ),
      cardTheme: CardTheme(
        color: CardioColors.panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CardioColors.border, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CardioColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: CardioColors.panel,
        indicatorColor: CardioColors.ecg.withOpacity(0.16),
        labelTextStyle: WidgetStateProperty.all(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CardioColors.text,
            fontFamily: isArabic ? GoogleFonts.cairo().fontFamily : GoogleFonts.inter().fontFamily,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CardioColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CardioColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CardioColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: CardioColors.ppg, width: 1.5),
        ),
        labelStyle: const TextStyle(color: CardioColors.muted),
      ),
    );
  }

  static TextStyle tabularNumber({
    double fontSize = 36,
    FontWeight fontWeight = FontWeight.w700,
    Color color = CardioColors.text,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.05,
    );
  }
}
