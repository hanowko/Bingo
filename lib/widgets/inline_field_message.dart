import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

class InlineFieldMessage extends StatelessWidget {
  final String helper;
  final String? error;
  final double fontSize;
  final TextAlign textAlign;

  const InlineFieldMessage({
    super.key,
    required this.helper,
    this.error,
    this.fontSize = 12,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final isError = error != null && error!.isNotEmpty;

    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: Padding(
          key: ValueKey(isError ? error : helper),
          padding: const EdgeInsets.only(top: 8),
          child: Align(
            alignment: textAlign == TextAlign.center
                ? Alignment.center
                : Alignment.centerLeft,
            child: Text(
              isError ? error! : helper,
              textAlign: textAlign,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: fontSize,
                height: 1.4,
                color: isError
                    ? AppColors.error
                    : Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkSecondaryText
                    : AppColors.lightSecondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
