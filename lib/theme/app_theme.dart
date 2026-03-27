import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Enhanced App Theme - Minimal Modern Design System
/// UI/UX IMPROVEMENT: Modern, minimal, premium theme with consistent spacing and typography
class AppTheme {
  /// Brand palette (burgundy / charcoal) — auth screens first; extend app-wide as needed
  static const Color brandSurface = Color(0xFFF3F4F4);
  static const Color brandPrimary = Color(0xFF853953);
  static const Color brandPrimaryDeep = Color(0xFF612D53);
  static const Color brandInk = Color(0xFF2C2C2C);

  static Color get brandTextSecondary => brandInk.withValues(alpha: 0.62);
  static Color get brandDivider => brandInk.withValues(alpha: 0.12);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandPrimary, brandPrimaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Theme overlay for login / signup (inputs, text hierarchy)
  static ThemeData authThemeOverlay(ThemeData base) {
    final muted = brandTextSecondary;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: brandPrimary,
        secondary: brandPrimaryDeep,
        onSurface: brandInk,
      ),
      textTheme: base.textTheme.copyWith(
        headlineLarge: base.textTheme.headlineLarge?.copyWith(color: brandInk),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(color: brandInk),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(color: muted),
        bodySmall: base.textTheme.bodySmall?.copyWith(color: muted),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusL),
          borderSide: const BorderSide(color: brandPrimary, width: 2),
        ),
        labelStyle: base.inputDecorationTheme.labelStyle?.copyWith(
          color: muted,
        ),
      ),
    );
  }

  // Color Palette - Minimal & Modern
  static const Color primaryRed = Color(0xFFE63946); // Strong, modern red
  static const Color primaryRedDark = Color(0xFFC1121F);
  static const Color primaryRedLight = Color(0xFFF77F7F);
  static const Color accentOrange = Color(0xFFFF6B35);
  static const Color successGreen = Color(0xFF06A77D);
  static const Color warningYellow = Color(0xFFFFB703);
  static const Color infoBlue = Color(0xFF118AB2);

  // Neutral Colors - Calm & Clean
  static const Color backgroundLight = Color(0xFFFAFAFA); // Near white, calm
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A1A); // Almost black
  static const Color textSecondary = Color(0xFF6B7280); // Soft gray
  static const Color textDisabled = Color(0xFFD1D5DB);
  static const Color dividerColor = Color(0xFFE5E7EB); // Subtle divider

  /// Get enhanced theme data
  /// Uses Noto Sans Arabic - supports Latin + Arabic/Urdu (fixes missing character error)
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.notoSansArabicTextTheme();
    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.notoSansArabic().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryRed,
        brightness: Brightness.light,
        primary: primaryRed,
        secondary: accentOrange,
        error: primaryRed,
        surface: surfaceWhite,
      ),

      // Enhanced Typography - Noto Sans supports Urdu/Arabic
      textTheme: baseTextTheme
          .copyWith(
            displayLarge: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: textPrimary,
              letterSpacing: -0.5,
              height: 1.2,
            ),
            displayMedium: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: textPrimary,
              letterSpacing: -0.25,
              height: 1.2,
            ),
            headlineLarge: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: textPrimary,
              letterSpacing: 0,
              height: 1.3,
            ),
            headlineMedium: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: textPrimary,
              letterSpacing: 0.15,
              height: 1.4,
            ),
            titleLarge: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textPrimary,
              letterSpacing: 0.15,
              height: 1.4,
            ),
            titleMedium: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: textPrimary,
              letterSpacing: 0.15,
              height: 1.5,
            ),
            bodyLarge: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.normal,
              color: textPrimary,
              letterSpacing: 0.5,
              height: 1.5,
            ),
            bodyMedium: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.normal,
              color: textSecondary,
              letterSpacing: 0.25,
              height: 1.5,
            ),
            bodySmall: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.normal,
              color: textSecondary,
              letterSpacing: 0.4,
              height: 1.4,
            ),
            labelLarge: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textPrimary,
              letterSpacing: 0.1,
              height: 1.4,
            ),
          )
          .apply(
            bodyColor: textPrimary,
            displayColor: textPrimary,
          ),

      // Enhanced AppBar Theme - Minimal
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: primaryRed,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.15,
        ),
        iconTheme: IconThemeData(color: Colors.white, size: 24),
      ),

      // Enhanced Card Theme - Soft rounded corners, subtle shadow
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceWhite,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Enhanced Button Themes - Consistent height, rounded corners
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryRed,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
          disabledBackgroundColor: textDisabled,
          disabledForegroundColor: Colors.white,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: const BorderSide(width: 1.5, color: primaryRed),
          foregroundColor: primaryRed,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // Enhanced Input Decoration - Rounded, filled, clean
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceWhite,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: dividerColor, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: dividerColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryRed, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryRed, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryRed, width: 2),
        ),
        labelStyle: TextStyle(
          color: textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: GoogleFonts.notoSansArabic().fontFamily,
        ),
        hintStyle: TextStyle(
          color: textDisabled,
          fontSize: 14,
          fontFamily: GoogleFonts.notoSansArabic().fontFamily,
        ),
        errorStyle: TextStyle(
          color: primaryRed,
          fontSize: 12,
          fontFamily: GoogleFonts.notoSansArabic().fontFamily,
        ),
      ),

      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: textSecondary,
        size: 24,
      ),
    );
  }

  // Gradient Colors
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryRed, primaryRedDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [successGreen, Color(0xFF388E3C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Shadow Styles - Subtle, modern shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 10,
          offset: const Offset(0, 2),
          spreadRadius: 0,
        ),
      ];

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, 4),
          spreadRadius: 0,
        ),
      ];

  // Spacing Constants - Consistent spacing system
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 12.0;
  static const double spacingL = 16.0;
  static const double spacingXL = 20.0;
  static const double spacingXXL = 24.0;
  static const double spacingXXXL = 32.0;

  // Border Radius Constants
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 20.0;
}
