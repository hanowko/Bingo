import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/animated_tap.dart';

class BingoAction {
  final String value;
  final String label;
  final IconData icon;
  final bool selected;
  final bool destructive;

  const BingoAction({
    required this.value,
    required this.label,
    required this.icon,
    this.selected = false,
    this.destructive = false,
  });
}

// ============================================================
// ACTION SHEET
// ============================================================

class BingoActionSheet extends StatelessWidget {
  final String title;
  final List<BingoAction> actions;
  final bool isDark;

  const BingoActionSheet({
    super.key,
    required this.title,
    required this.actions,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final background = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final rowBackground = isDark ? AppColors.darkField : AppColors.lightField;

    final primary = isDark ? AppColors.darkText : AppColors.lightText;

    final secondary = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(17, 11, 17, 17),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 19),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              for (final action in actions) ...[
                AnimatedTap(
                  onTap: () {
                    Navigator.of(context).pop(action.value);
                  },
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    height: 53,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: rowBackground,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          action.icon,
                          size: 21,
                          color: action.destructive ? AppColors.error : primary,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            action.label,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: action.destructive
                                  ? AppColors.error
                                  : primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (action.selected)
                          Icon(Icons.check_rounded, color: primary, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
