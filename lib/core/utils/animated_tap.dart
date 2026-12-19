import '../theme/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AnimatedTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Duration duration;
  final double pressedScale;
  final double pressedOpacity;
  final double overlayOpacity;
  final bool enableHapticFeedback;

  const AnimatedTap({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(50)),
    this.duration = const Duration(milliseconds: 140),
    this.pressedScale = 0.975,
    this.pressedOpacity = 0.85,
    this.overlayOpacity = 0.08,
    this.enableHapticFeedback = true,
  });

  @override
  State<AnimatedTap> createState() => _AnimatedTapState();
}

class _AnimatedTapState extends State<AnimatedTap> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value || (value && widget.onTap == null)) return;

    setState(() {
      _isPressed = value;
    });
  }

  void _handleTap() {
    if (widget.onTap == null) return;

    if (widget.enableHapticFeedback) {
      HapticFeedback.selectionClick();
    }

    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null ? null : _handleTap,
      child: AnimatedScale(
        scale: _isPressed ? widget.pressedScale : 1.0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : widget.duration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _isPressed ? widget.pressedOpacity : 1.0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : widget.duration,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : widget.duration,
            curve: Curves.easeOutCubic,
            foregroundDecoration: BoxDecoration(
              color: AppColors.shadow.withValues(
                alpha: _isPressed ? widget.overlayOpacity : 0,
              ),
              borderRadius: widget.borderRadius,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
