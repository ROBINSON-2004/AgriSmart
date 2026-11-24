import 'package:flutter/material.dart';

class AgroTheme {
  // Paleta de colores agrícolas y ambientales
  static const Color primaryGreen = Color(0xFF1E5E3A); // Verde Bosque Agrícola
  static const Color secondaryGreen = Color(0xFF2E7D32); // Verde Follaje
  static const Color accentSoil = Color(0xFF8D6E63); // Marrón Tierra
  static const Color accentAmber = Color(0xFFD97706); // Ámbar / Sol
  static const Color waterBlue = Color(0xFF0284C7); // Azul Hídrico
  static const Color backgroundLight = Color(0xFFF6F8F6); // Fondo Claro Orgánico
  static const Color cardSurface = Colors.white;

  // Estados de conectividad
  static const Color statusOnline = Color(0xFF16A34A);
  static const Color statusOffline = Color(0xFFDC2626);
  static const Color statusTesting = Color(0xFFEAB308);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        secondary: secondaryGreen,
        tertiary: accentSoil,
        background: backgroundLight,
        surface: cardSurface,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 1.5,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primaryGreen.withOpacity(0.15),
        labelTextStyle: MaterialStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryGreen, width: 2),
        ),
      ),
    );
  }
}
