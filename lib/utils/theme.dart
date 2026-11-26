import 'package:flutter/material.dart';

class FindoraColors {
  static const navy = Color(0xFF1F2A44);
  static const blueGray = Color(0xFF5B6B84);
  static const lightGray = Color(0xFFF1F3F6);
  static const border = Color(0xFFD9DEE6);
  static const white = Colors.white;
  static const ok = Color(0xFF2E7D5B);
  static const warn = Color(0xFFB7791F);
  static const bad = Color(0xFFB3412F);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: FindoraColors.navy,
    primary: FindoraColors.navy,
    secondary: FindoraColors.blueGray,
    surface: FindoraColors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: FindoraColors.lightGray,
    appBarTheme: const AppBarTheme(
      backgroundColor: FindoraColors.white,
      foregroundColor: FindoraColors.navy,
      elevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: FindoraColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: FindoraColors.border),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        foregroundColor: FindoraColors.navy,
        side: const BorderSide(color: FindoraColors.blueGray),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
