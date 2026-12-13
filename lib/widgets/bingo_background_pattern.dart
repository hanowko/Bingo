
import 'package:flutter/material.dart';

class BingoBackgroundPattern extends StatelessWidget {
  final bool isDark;

  const BingoBackgroundPattern({
    super.key,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final imagePath = isDark
        ? 'assets/images/bingo_wallpaper_black.png'
        : 'assets/images/bingo_wallpaper_white.png';

    final fallbackColor = isDark
        ? const Color(0xFF050505)
        : const Color(0xFFF8F8FC);

    return IgnorePointer(
      child: Opacity(
        opacity: 0.28,
        child: Image.asset(
          imagePath,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return ColoredBox(
              color: fallbackColor,
            );
          },
        ),
      ),
    );
  }
}
