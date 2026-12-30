import 'package:flutter/material.dart';

import '../core/theme/chat_style.dart';
import 'bingo_background_pattern.dart';

class ChatWall extends StatelessWidget {
  final ChatStyle style;
  const ChatWall(this.style, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final photo = style.photo;
    final dark = style.wall == 0
        ? c.brightness == Brightness.dark
        : style.wall >= 4;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceContainerLowest,
              gradient: style.gradient,
            ),
          ),
          if (photo != null) ...[
            Image.memory(
              photo,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            ColoredBox(color: Colors.black.withValues(alpha: style.shade)),
          ] else if (style.pattern)
            BingoBackgroundPattern(isDark: dark),
        ],
      ),
    );
  }
}
