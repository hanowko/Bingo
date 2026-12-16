import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Светлая тема
  static const Color lightPrimary = Color(0xFF303036);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);

  static const Color lightBackground = Color(0xFFF8F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color lightText = Color(0xFF171725);
  static const Color lightSecondaryText = Color(0xFF626275);
  static const Color lightBorder = Color(0xFFE9E8F0);

  // Тёмная тема
  static const Color darkPrimary = Color(0xFFF3F3F5);
  static const Color darkOnPrimary = Color(0xFF252529);

  static const Color darkBackground = Color(0xFF050505);
  static const Color darkSurface = Color(0xFF19191D);

  static const Color darkText = Color(0xFFF4F3FA);
  static const Color darkSecondaryText = Color(0xFF9998A8);
  static const Color darkBorder = Color(0xFF29292E);

  // Состояния
  static const Color success = Color(0xFF35B779);
  static const Color error = Color(0xFFE65368);
  static const Color warning = Color(0xFFF2B84B);

  static const onAccent = lightOnPrimary;
  static const shadow = Colors.black;
  static const scrim = Colors.black54;
  static const clear = Colors.transparent;
  static const violet = Color(0xFF7044BC);
  static const berry = Color(0xFFB63D76);
  static const ocean = Color(0xFF2669A6);
  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9760ED), violet],
  );
  static const darkBar = Color(0xFF0D0D10);
  static const darkField = Color(0xFF232329);
  static const darkRaised = Color(0xFF34343A);
  static const lightField = Color(0xFFF0EFF5);
  static const muted = Color(0xFF666678);
  static const plum = Color(0xFF29202F);
  static const lavender = Color(0xFF9656E8);
}
