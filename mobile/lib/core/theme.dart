import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color lightGray = Color(0xFFF7F8FA);
  static const Color primaryBlack = Color(0xFF111111);
  static const Color primaryBlue = Color(0xFF4F8CFF);
  static const Color primaryPurple = Color(0xFF8B7CFF);
  static const Color successGreen = Color(0xFF32D583);
  static const Color errorRed = Color(0xFFF04438);

  static const double radiusSmall = 12;
  static const double radiusMedium = 20;
  static const double radiusLarge = 28;
  static const double radiusExtra = 36;

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: lightGray,
      primaryColor: primaryBlue,
      colorScheme: const ColorScheme.light(
        primary: primaryBlue,
        secondary: primaryPurple,
        surface: pureWhite,
        background: lightGray,
        error: errorRed,
        onPrimary: pureWhite,
        onSurface: primaryBlack,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, color: primaryBlack),
        displayMedium: GoogleFonts.inter(fontWeight: FontWeight.w700, color: primaryBlack),
        headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w700, color: primaryBlack),
        titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: primaryBlack),
        bodyMedium: GoogleFonts.inter(color: const Color(0xFF6B7280)),
        bodyLarge: GoogleFonts.inter(color: primaryBlack),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: primaryBlack),
        titleTextStyle: TextStyle(
          color: primaryBlack,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size.fromHeight(56),
          backgroundColor: primaryBlue,
          foregroundColor: pureWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryBlue, width: 1.6),
        ),
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF090B12),
      primaryColor: primaryBlue,
      colorScheme: const ColorScheme.dark(
        primary: primaryBlue,
        secondary: primaryPurple,
        surface: Color(0xFF121722),
        background: Color(0xFF090B12),
        error: errorRed,
        onPrimary: pureWhite,
        onSurface: pureWhite,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, color: pureWhite),
        displayMedium: GoogleFonts.inter(fontWeight: FontWeight.w700, color: pureWhite),
        headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w700, color: pureWhite),
        titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: pureWhite),
        bodyMedium: GoogleFonts.inter(color: const Color(0xFFB7C0CF)),
        bodyLarge: GoogleFonts.inter(color: pureWhite),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF121722),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.04),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryBlue, width: 1.6),
        ),
        hintStyle: const TextStyle(color: Color(0xFF8A93A5)),
      ),
    );
  }

  static BoxDecoration premiumSurfaceDecoration({
    required BuildContext context,
    double radius = radiusMedium,
    bool highlighted = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: isDark ? Colors.white.withOpacity(0.06) : pureWhite.withOpacity(0.9),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.04),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: (isDark ? Colors.black : primaryBlack).withOpacity(isDark ? 0.28 : 0.06),
          blurRadius: 24,
          offset: const Offset(0, 14),
        ),
      ],
      gradient: highlighted
          ? LinearGradient(
              colors: [
                primaryBlue.withOpacity(isDark ? 0.22 : 0.12),
                primaryPurple.withOpacity(isDark ? 0.18 : 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
    );
  }
}
