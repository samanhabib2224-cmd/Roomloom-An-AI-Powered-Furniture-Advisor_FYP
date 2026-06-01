// lib/admin/admin_theme.dart
import 'package:flutter/material.dart';

class AdminTheme {
  // BRAND COLORS
  static const Color primary = Color(0xFF1E88E5); // Main Blue
  static const Color primaryDark = Color(0xFF1565C0); // Dark Blue
  static const Color primaryLight = Color(0xFF90CAF9); // Light Blue

  static const Color bg = Color(0xFFF3F6FA); // Light dashboard background
  static const Color panel = Color(0xFFFFFFFF); // White panels
  static const Color border = Color(0xFFE1E5EB);

  static const Color textPrimary = Color(0xFF0F1A2A);
  static const Color textSecondary = Color(0xFF5F6B7A);

  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color danger = Color(0xFFD32F2F);

  // GRADIENT FOR HEADER / CTA
  static const LinearGradient headerGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // GRADIENT FOR CTA BUTTONS (can be reused)
  static const LinearGradient ctaGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static ThemeData theme() {
    return ThemeData(
      scaffoldBackgroundColor: bg,
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: primaryLight,
        surface: panel,
      ),

      // APP BAR
      appBarTheme: const AppBarTheme(
        elevation: 0,
        backgroundColor: panel,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),

      // INPUT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
        labelStyle: const TextStyle(color: textSecondary),
      ),

      // BUTTONS (fallback style; gradient buttons implemented as widget)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white, // <-- white text
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 2,
        ),
      ),

      // CARD THEME (use CardThemeData to match SDK typing)
      cardTheme: CardThemeData(
        elevation: 6, // slightly stronger by default
        color: panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: EdgeInsets.zero,
      ),

      // TEXT
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
      ),

      dividerColor: border,
      iconTheme: const IconThemeData(color: primary),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: primary,
        contentTextStyle: TextStyle(color: Colors.white),
      ),
    );
  }
  // ---------------------------
  // CUSTOM ADMIN STYLES (USED IN TABLE SCREENS)
  // ---------------------------

  static Color get background => bg;

  static TextStyle get heading => const TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );

  static TextStyle get label => const TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: textSecondary,
  );

  static TextStyle get tableHeader => const TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.3,
  );

  static TextStyle get tableCell => const TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: textSecondary,
  );

  static BoxDecoration get cardDecoration => BoxDecoration(
    color: panel,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: border),
    boxShadow: const [
      BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
    ],
  );

  static BoxDecoration get dropdownDecoration => BoxDecoration(
    color: panel,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: border),
  );
  // ---------------------------
  // TABLE & HEADER DECORATIONS
  // ---------------------------

  static BoxDecoration get gradientHeader => BoxDecoration(
    gradient: headerGradient,
    borderRadius: BorderRadius.circular(14),
    boxShadow: const [
      BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
    ],
  );

  static BoxDecoration get tableHeaderDecoration => BoxDecoration(
    gradient: headerGradient,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
  );

  static BoxDecoration get tableRowDecoration => BoxDecoration(
    color: panel,
    border: Border(bottom: BorderSide(color: border)),
  );
}
