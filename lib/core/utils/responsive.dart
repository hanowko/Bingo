
import 'package:flutter/material.dart';

class Responsive {
  final BuildContext context;

  Responsive(this.context);

  Size get size => MediaQuery.sizeOf(context);

  double get width => size.width;

  double get height => size.height;

  // Масштабирование относительно базовой ширины 390 dp
  double get scale =>
      (width / 390).clamp(0.85, 1.15).toDouble();

  // Масштабирование элементов
  double s(double value) => value * scale;

  // Адаптивные вертикальные отступы
  double v(double value) =>
      (height * value).clamp(0, value * 1.2);

  bool get isSmall => height < 700;

  bool get isTablet => width >= 600;
}
