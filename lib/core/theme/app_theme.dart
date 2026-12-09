import 'package:flutter/material.dart';

class AppTheme {
  static const _seed = Color(0xFF1E88E5); // Ярко-синий акцент

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
    ),
    appBarTheme: const AppBarTheme(centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
    appBarTheme: const AppBarTheme(centerTitle: false),

    // НАСТРОЙКА КРАСИВОГО SNACKBAR
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1E293B), // Темно-синий, как наши карточки
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withOpacity(0.1)), // Легкая рамка
      ),
      behavior: SnackBarBehavior.floating, // Отрывается от края экрана
      elevation: 6,
    ),
  );

  // Для экрана логина мы принудительно используем темную тему
  static ThemeData get loginTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: Colors.transparent,
  );
}