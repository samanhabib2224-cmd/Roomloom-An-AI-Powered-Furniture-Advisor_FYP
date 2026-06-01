import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    scaffoldBackgroundColor: const Color(0xFFFDFBF7), // soft background
    primaryColor: const Color(0xFF6D4C41), // main brown
    colorScheme: ColorScheme.fromSwatch().copyWith(
      primary: const Color(0xFF6D4C41),
      secondary: const Color(0xFFD7CCC8), // beige
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF6D4C41),
      foregroundColor: Colors.white,
      elevation: 2,
    ),

    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7CCC8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7CCC8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6D4C41), width: 2),
      ),
      filled: true,
      fillColor: const Color(0xFFFFF8E1), // light cream input bg
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF8D6E63), // lighter brown
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(double.infinity, 50),
      ),
    ),
    textTheme: TextTheme(
      bodyLarge: GoogleFonts.poppins(color: const Color(0xFF3E2723)),
      bodyMedium: GoogleFonts.poppins(color: const Color(0xFF3E2723)),
      titleLarge: GoogleFonts.playfairDisplay(
        fontWeight: FontWeight.bold,
        color: const Color(0xFF3E2723),
      ),
    ),
  );
}
