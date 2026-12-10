import 'package:flutter/material.dart';

class AppTheme {
  static const _seed = Color(0xFF2E7D32);

  static ThemeData light() => _build(
        ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.light)
            .copyWith(surface: const Color(0xFFFBF7EC)),
        Colors.white,
      );

  static ThemeData dark() => _build(
        ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark)
            .copyWith(surface: const Color(0xFF111A14)),
        const Color(0xFF1B2820),
      );

  static ThemeData _build(ColorScheme cs, Color card) => ThemeData(
        useMaterial3: true,
        colorScheme: cs,
        scaffoldBackgroundColor: cs.surface,
        appBarTheme: AppBarTheme(
          backgroundColor: cs.surface,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: cs.onSurface),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: card,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cs.outlineVariant),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(backgroundColor: card),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      );
}
