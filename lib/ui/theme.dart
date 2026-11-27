import 'package:flutter/material.dart';
import '../core/settings.dart';

const navy = Color(0xFF08183A);
const navy2 = Color(0xFF0E2A64);
const electric = Color(0xFF1E90FF);

ThemeData buildTheme() {
  final hc = Settings.i.highContrast;
  final scheme = hc
      ? const ColorScheme.dark(primary: Color(0xFFFFE600), onPrimary: Colors.black, secondary: Color(0xFFFFE600), surface: Colors.black, onSurface: Colors.white)
      : const ColorScheme.dark(primary: electric, onPrimary: Colors.white, secondary: Color(0xFF6CB8FF), surface: navy2, onSurface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: hc ? Colors.black : navy,
    appBarTheme: AppBarTheme(backgroundColor: hc ? Colors.black : navy, foregroundColor: Colors.white, elevation: 0, centerTitle: true),
    cardTheme: CardThemeData(color: hc ? const Color(0xFF111111) : navy2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)), filled: true, fillColor: hc ? const Color(0xFF111111) : navy2),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
