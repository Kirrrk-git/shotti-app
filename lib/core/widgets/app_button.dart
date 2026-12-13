import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

enum AppButtonVariant { primary, brand, secondary, destructive }

/// Reusable tactile pill button with high-contrast obsidian & satin-pink
/// styling, `>= 50dp` touch target, press physics, and loading state.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    final Color bgColor;
    final Color fgColor;
    BorderSide side = BorderSide.none;
    List<BoxShadow>? shadows;

    switch (variant) {
      case AppButtonVariant.primary:
        bgColor = AppColors.obsidian;
        fgColor = Colors.white;
        if (effectiveOnPressed != null) {
          shadows = const [
            BoxShadow(
              color: Color(0x22171216),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ];
        }
      case AppButtonVariant.brand:
        bgColor = AppColors.primary;
        fgColor = Colors.white;
        if (effectiveOnPressed != null) {
          shadows = const [
            BoxShadow(
              color: Color(0x28C41659),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ];
        }
      case AppButtonVariant.secondary:
        bgColor = AppColors.surface;
        fgColor = AppColors.textPrimary;
        side = const BorderSide(color: AppColors.studioBorder, width: 1.2);
      case AppButtonVariant.destructive:
        bgColor = AppColors.error;
        fgColor = Colors.white;
    }

    Widget child;
    if (isLoading) {
      child = SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(
            variant == AppButtonVariant.secondary
                ? AppColors.primary
                : Colors.white,
          ),
        ),
      );
    } else if (icon != null) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19),
          const SizedBox(width: AppTheme.space8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    } else {
      child = Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      );
    }

    final Widget button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        boxShadow: shadows,
      ),
      child: FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          disabledBackgroundColor: AppColors.surfaceSoft,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          side: side,
          minimumSize: Size(
            isFullWidth ? double.infinity : AppTheme.minTouchTarget,
            50,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space20,
            vertical: 14,
          ),
          shape: const StadiumBorder(),
        ),
        child: child,
      ),
    );

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: semanticLabel ?? label,
      child: effectiveOnPressed != null
          ? SpringPressable(
              pressedScale: 0.97,
              observeChildGestures: true,
              child: button,
            )
          : button,
    );
  }
}
