import 'package:flutter/material.dart';

class AppColors {
  // Primary
  static const Color navy = Color(0xFF0A1628);
  static const Color navyMid = Color(0xFF0F2044);
  static const Color navyLight = Color(0xFF162B56);
  static const Color bluePrimary = Color(0xFF1A6BFF);
  static const Color blueLight = Color(0xFF4D90FF);
  static const Color blueAccent = Color(0xFFE8F0FF);

  // Service colors
  static const Color orange = Color(0xFFFF6B2B);
  static const Color orangeLight = Color(0xFFFF8E5E);
  static const Color orangeBg = Color(0xFFFFF0E8);

  static const Color green = Color(0xFF00C48C);
  static const Color greenDark = Color(0xFF00A876);
  static const Color greenBg = Color(0xFFE6FFF7);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleLight = Color(0xFF9F67FF);
  static const Color purpleBg = Color(0xFFF0E8FF);

  static const Color red = Color(0xFFFF3B6B);
  static const Color redBg = Color(0xFFFFEEF2);

  // Neutral
  static const Color bgMain = Color(0xFFF0F4FF);
  static const Color bgCard = Colors.white;
  static const Color borderColor = Color(0xFFE4EAFF);
  static const Color textPrimary = Color(0xFF0A1628);
  static const Color textSecondary = Color(0xFF6B7A99);
  static const Color textHint = Color(0xFFB0BAD0);

  // Gradients
  static const List<Color> navyGradient = [Color(0xFF0A1628), Color(0xFF162B56)];
  static const List<Color> blueGradient = [Color(0xFF1A6BFF), Color(0xFF4D90FF)];
  static const List<Color> greenGradient = [Color(0xFF00C48C), Color(0xFF00E5A3)];
  static const List<Color> purpleGradient = [Color(0xFF7C3AED), Color(0xFF9F67FF)];
  static const List<Color> orangeGradient = [Color(0xFFFF6B2B), Color(0xFFFF8E5E)];
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: AppColors.bgMain,
      colorScheme: const ColorScheme.light(
        primary: AppColors.bluePrimary,
        secondary: AppColors.green,
        surface: AppColors.bgCard,
        error: AppColors.red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderColor),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bluePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFamily: 'Poppins',
          ),
        ),
      ),
    );
  }
}