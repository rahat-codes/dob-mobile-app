import 'package:flutter/material.dart';

abstract final class AppColors {
  static const base = Color(0xFF0A0B0E);
  static const surface = Color(0xFF12141A);
  static const elevated = Color(0xFF1A1D26);
  static const border = Color(0xFF262A36);
  static const text = Color(0xFFF2F4F8);
  static const secondaryText = Color(0xFFA8AFBF);
  static const accent = Color(0xFF5B8CFF);
  static const teal = Color(0xFF2DD4BF);
  static const gold = Color(0xFFF5C451);
  static const success = Color(0xFF34D399);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);
}

abstract final class AppSpacing {
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
}

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme.light(
      surface: Color(0xFFFFFFFF),
      primary: Color(0xFF2F5FE0),
      secondary: Color(0xFF0F9C8A),
      error: Color(0xFFC62828),
      onSurface: Color(0xFF0E1116),
      onSurfaceVariant: Color(0xFF4B5365),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF7F8FA), foregroundColor: Color(0xFF0E1116)),
      cardTheme: CardThemeData(color: scheme.surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE3E6EC)))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: scheme.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.all(16)),
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: Color(0xFFFFFFFF)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(surface: AppColors.surface, primary: AppColors.accent, secondary: AppColors.teal, error: AppColors.danger, onSurface: AppColors.text);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.base,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(backgroundColor: AppColors.base, foregroundColor: AppColors.text),
      cardTheme: CardThemeData(color: AppColors.surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.border))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: AppColors.elevated, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.all(16)),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: AppColors.surface.withValues(alpha: 0.96), indicatorColor: AppColors.accent.withValues(alpha: 0.18)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    );
  }
}
