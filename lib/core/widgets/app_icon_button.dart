import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Accessible icon button guaranteeing a minimum 48x48 logical px touch target
/// and tactile spring scale feedback.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.tooltip,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 22.0,
    this.border,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    Widget button = InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      child: Container(
        width: AppTheme.minTouchTarget,
        height: AppTheme.minTouchTarget,
        decoration: BoxDecoration(
          color: backgroundColor ?? Colors.transparent,
          shape: BoxShape.circle,
          border: border,
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: size,
          color: onPressed == null
              ? AppColors.textMuted.withValues(alpha: 0.5)
              : (foregroundColor ?? AppColors.textPrimary),
        ),
      ),
    );

    if (onPressed != null) {
      button = SpringPressable(
        pressedScale: 0.92,
        observeChildGestures: true,
        child: button,
      );
    }

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      child: button,
    );
  }
}
