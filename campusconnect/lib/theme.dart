import 'package:flutter/material.dart';

// 🎨 CampusConnect palette
const _primaryGreen = Color(0xFF1FA37A);
const _deepGreen    = Color(0xFF128060);
const _accentOrange = Color(0xFFFF7A33);
const _accentYellow = Color(0xFFFFD43B);
const _bgSoft       = Color(0xFFF6FFFB);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',   // <-- ✅ set it here
  );

  final colorScheme = ColorScheme.fromSeed(
    seedColor: _primaryGreen,
    primary: _primaryGreen,
    secondary: _accentOrange,
    surface: Colors.white,
    background: _bgSoft,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onSurface: const Color(0xFF1F2933),
    onBackground: const Color(0xFF1F2933),
  );

  return base.copyWith(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: _bgSoft,

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: _deepGreen,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: _deepGreen,
      ),
    ),

    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: _deepGreen,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: _deepGreen,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        color: Color(0xFF1F2933),
      ),
      bodyMedium: const TextStyle(
        fontSize: 14,
        color: Color(0xFF4B5563),
      ),
      bodySmall: const TextStyle(
        fontSize: 12,
        color: Color(0xFF6B7280),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF1FBF8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE0F2EC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _primaryGreen, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      shadowColor: Colors.black.withOpacity(0.06),
    ),
  );
}
