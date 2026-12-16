import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

class BingoBackgroundPattern extends StatelessWidget {
  final bool isDark;

  const BingoBackgroundPattern({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final imagePath = isDark
        ? 'assets/images/bingo_wallpaper_black.png'
        : 'assets/images/bingo_wallpaper_white.png';

    final fallbackColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    return IgnorePointer(
      child: Opacity(
        opacity: isDark ? 0.28 : 0.16,
        child: Image.asset(
          imagePath,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return ColoredBox(color: fallbackColor);
          },
        ),
      ),
    );
  }
}
