import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'appearance.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(dark: false);

  static ThemeData get darkTheme => _buildTheme(dark: true);

  static ThemeData _buildTheme({required bool dark}) {
    final background = dark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;

    final custom = Appearance.current.accent;
    var primary = custom == 0
        ? (dark ? AppColors.darkPrimary : AppColors.lightPrimary)
        : Color(custom);

    if (custom != 0) {
      final base = surface.computeLuminance() + .05;
      for (var step = 1; step <= 20; step++) {
        final foreground = primary.computeLuminance() + .05;
        if ((dark ? foreground / base : base / foreground) >= 4.5) break;
        primary = Color.lerp(
          Color(custom),
          dark ? Colors.white : Colors.black,
          step / 20,
        )!;
      }
    }
    final onPrimary = primary.computeLuminance() > .179
        ? Colors.black
        : Colors.white;

    final text = dark ? AppColors.darkText : AppColors.lightText;

    final secondaryText = dark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    final border = dark ? AppColors.darkBorder : AppColors.lightBorder;

    final brightness = dark ? Brightness.dark : Brightness.light;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: .13),
        surface,
      ),
      onPrimaryContainer: text,
      brightness: brightness,

      primary: primary,
      onPrimary: onPrimary,

      secondary: secondaryText,
      onSecondary: surface,

      tertiary: primary,
      onTertiary: onPrimary,

      surface: surface,
      onSurface: text,
      surfaceContainerLowest: dark ? background : surface,
      surfaceContainerHigh: dark ? AppColors.darkField : AppColors.lightField,
      surfaceContainerHighest: dark
          ? AppColors.darkRaised
          : AppColors.lightField,
      surfaceContainerLow: dark ? AppColors.darkBar : background,
      surfaceContainer: surface,
      outlineVariant: border,
      onSurfaceVariant: secondaryText,

      error: AppColors.error,
      onError: AppColors.onAccent,

      outline: border,
      surfaceTint: AppColors.clear,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      fontFamily: 'Montserrat',

      scaffoldBackgroundColor: background,

      textTheme: TextTheme(
        displayLarge: TextStyle(color: text, fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(color: text, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: text, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(color: text, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: text, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(color: text, fontWeight: FontWeight.w400),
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? AppColors.darkField : AppColors.lightField,

        hintStyle: TextStyle(color: secondaryText, fontFamily: 'Montserrat'),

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
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: border,
        selectionHandleColor: primary,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: "Montserrat",
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dividerColor: border,
    );
  }
}
