
import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(dark: false);

  static ThemeData get darkTheme => _buildTheme(dark: true);

  static ThemeData _buildTheme({required bool dark}) {
    final background = dark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final surface = dark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    final primary = dark
        ? AppColors.darkPrimary
        : AppColors.lightPrimary;

    final onPrimary = dark
        ? AppColors.darkOnPrimary
        : AppColors.lightOnPrimary;

    final text = dark
        ? AppColors.darkText
        : AppColors.lightText;

    final secondaryText = dark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    final border = dark
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    final brightness = dark
        ? Brightness.dark
        : Brightness.light;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: secondaryText,
      brightness: brightness,

      primary: primary,
      onPrimary: onPrimary,

      secondary: secondaryText,
      onSecondary: surface,

      tertiary: primary,
      onTertiary: onPrimary,

      surface: surface,
      onSurface: text,

      error: AppColors.error,
      onError: Colors.white,

      outline: border,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      fontFamily: 'Montserrat',

      scaffoldBackgroundColor: background,

      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: text,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: TextStyle(
          color: text,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          color: text,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: text,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: text,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: TextStyle(
          color: text,
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: TextStyle(
          color: secondaryText,
          fontWeight: FontWeight.w400,
        ),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        centerTitle: false,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,

        hintStyle: TextStyle(
          color: secondaryText,
          fontFamily: 'Montserrat',
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: primary,
            width: 1.5,
          ),
        ),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: border,
        selectionHandleColor: primary,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
      ),

      dividerColor: border,
    );
  }
}
