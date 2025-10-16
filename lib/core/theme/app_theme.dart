import 'package:flutter/material.dart';
import 'app_colors.dart';

/// 🌗 Global dark theme configuration
class AppTheme {
  static ThemeData dark() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.surface,
        surface: AppColors.surface,
      ),
      useMaterial3: true,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 14),
      ),
    );
  }
}
