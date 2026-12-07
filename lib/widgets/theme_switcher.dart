
import 'package:flutter/material.dart';

class ThemeSwitcher extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const ThemeSwitcher({
    super.key,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Material(
      color: color.surface,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => onChanged(!isDark),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            size: 21,
            color: color.onSurface,
          ),
        ),
      ),
    );
  }
}
