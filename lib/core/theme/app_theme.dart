import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Primary palette - Dark luxury gold
  static const background = Color(0xFF0A0A0F);
  static const surface = Color(0xFF12121A);
  static const surfaceElevated = Color(0xFF1A1A28);
  static const border = Color(0xFF2A2A3E);

  // Gold accent
  static const gold = Color(0xFFD4A843);
  static const goldLight = Color(0xFFE8C56A);
  static const goldDark = Color(0xFF9A7520);

  // Game colors
  static const boardDark = Color(0xFF1C1208);
  static const boardLight = Color(0xFFF5E6C8);
  static const pawnWhite = Color(0xFFF0E6D3);
  static const pawnBlack = Color(0xFF1A0A00);
  static const pawnWhiteKing = Color(0xFFFFD700);
  static const pawnBlackKing = Color(0xFF8B6914);
  static const selectedTile = Color(0x8000D4AA);
  static const possibleMove = Color(0x60D4A843);
  static const lastMove = Color(0x404ECDC4);

  // Status
  static const success = Color(0xFF00D4AA);
  static const error = Color(0xFFFF4757);
  static const warning = Color(0xFFFFD700);

  // Text
  static const textPrimary = Color(0xFFF0E6D3);
  static const textSecondary = Color(0xFF8A8AA0);
  static const textMuted = Color(0xFF4A4A6A);
}

class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        secondary: AppColors.success,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: AppColors.background,
        onSecondary: AppColors.background,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: GoogleFonts.cinzelTextTheme().copyWith(
        displayLarge: GoogleFonts.cinzel(
          fontSize: 48,
          fontWeight: FontWeight.w700,
          color: AppColors.gold,
          letterSpacing: 4,
        ),
        displayMedium: GoogleFonts.cinzel(
          fontSize: 32,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          letterSpacing: 2,
        ),
        headlineLarge: GoogleFonts.cinzel(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          letterSpacing: 1.5,
        ),
        headlineMedium: GoogleFonts.cinzel(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.raleway(
          fontSize: 16,
          color: AppColors.textPrimary,
          letterSpacing: 0.5,
        ),
        bodyMedium: GoogleFonts.raleway(
          fontSize: 14,
          color: AppColors.textSecondary,
          letterSpacing: 0.3,
        ),
        labelLarge: GoogleFonts.raleway(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.gold,
          letterSpacing: 1.2,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cinzel(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.gold,
          letterSpacing: 2,
        ),
        iconTheme: const IconThemeData(color: AppColors.gold),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.background,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.cinzel(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        labelStyle: GoogleFonts.raleway(color: AppColors.textSecondary),
        hintStyle: GoogleFonts.raleway(color: AppColors.textMuted),
      ),
    );
  }
}
