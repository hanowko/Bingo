import 'package:flutter/material.dart';

class BingoBackgroundPattern extends StatelessWidget {
  final bool isDark;

  const BingoBackgroundPattern({
    super.key,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (!isDark) {
      return const IgnorePointer(
        child: ColoredBox(
          color: Color(0xFFF8F8FC),
        ),
      );
    }

    return IgnorePointer(
      child: Opacity(
        opacity: 0.28,
        child: Image.asset(
          'assets/images/bingo_wallpaper.png',
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(
              color: Color(0xFF050505),
            );
          },
        ),
      ),
    );
  }
}