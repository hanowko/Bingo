import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Светлая тема
  static const Color lightPrimary = Color(0xFF161616);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);

  static const Color lightBackground = Color(0xFFF1F3F7);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color lightText = Color(0xFF181B22);
  static const Color lightSecondaryText = Color(0xFF525967);
  static const Color lightBorder = Color(0xFFDBDFE7);

  // Тёмная тема
  static const Color darkPrimary = Color(0xFFFFFFFF);
  static const Color darkOnPrimary = Color(0xFF151515);

  static const Color darkBackground = Color(0xFF050505);
  static const Color darkSurface = Color(0xFF181818);

  static const Color darkText = Color(0xFFF7F7F7);
  static const Color darkSecondaryText = Color(0xFFBDBDBD);
  static const Color darkBorder = Color(0xFF2C2C2C);

  // Состояния
  static const Color success = Color(0xFF35B779);
  static const Color error = Color(0xFFE65368);
  static const Color warning = Color(0xFFF2B84B);

  static const onAccent = lightOnPrimary;
  static const shadow = Colors.black;
  static const scrim = Colors.black54;
  static const clear = Colors.transparent;
  static const darkBar = Color(0xFF101010);
  static const darkField = Color(0xFF232323);
  static const darkRaised = Color(0xFF353535);
  static const lightField = Color(0xFFECEFF4);
  static const muted = Color(0xFF666666);
}
