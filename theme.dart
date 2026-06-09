import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color darkBg = Color(0xFF0B0E11); 
  static const Color surface = Color(0xFF181A20); 
  static const Color neonGreen = Color(0xFF00C853); 
  static const Color neonRed = Color(0xFFFF3B30); 
  static const Color neonBlue = Color(0xFF00B0FF); 
  static const Color textPrimary = Color(0xFFEAECEF);
  static const Color textSecondary = Color(0xFF848E9C);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: neonBlue,
      scaffoldBackgroundColor: darkBg,
      cardColor: surface,
      textTheme: TextTheme(
        headlineMedium: GoogleFonts.orbitron(color: textPrimary, fontSize: 24, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.inter(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.inter(color: textPrimary, fontSize: 16),
        bodyMedium: GoogleFonts.inter(color: textSecondary, fontSize: 14),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBg,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.orbitron(color: textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }
}