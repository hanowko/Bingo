
import 'package:flutter/material.dart';

class Responsive {
  final BuildContext context;

  Responsive(this.context);

  Size get size => MediaQuery.sizeOf(context);

  double get width => size.width;

  double get height => size.height;

  // Масштабирование относительно базовой ширины 390 dp.
  double get scale =>
      (width / 390).clamp(0.85, 1.15).toDouble();

  // Масштабирование размеров элементов.
  double s(double value) => value * scale;

  // value передаётся как доля высоты экрана: 0.03 = 3%.
  double v(double value) =>
      (height * value).clamp(0.0, height * 0.12).toDouble();

  bool get isSmall => height < 700;

  bool get isTablet => width >= 600;
}
