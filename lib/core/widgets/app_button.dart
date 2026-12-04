import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

enum AppButtonVariant { primary, secondary, destructive }

/// Reusable tactile button adhering to Shotti's sunlit editorial system.
///
/// Guarantees a minimum 48px touch target, Apple-like subtle press scale,
/// clear loading feedback, and distinct disabled states.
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
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      );
    } else {
      child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    }

    Widget button;
    switch (variant) {
      case AppButtonVariant.primary:
        button = FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.surfaceSoft,
            disabledForegroundColor: AppColors.textMuted,
            minimumSize: Size(
              isFullWidth ? double.infinity : AppTheme.minTouchTarget,
              AppTheme.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space20,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
          ),
          child: child,
        );
      case AppButtonVariant.secondary:
        button = FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            backgroundColor: AppColors.surfaceSoft,
            disabledBackgroundColor: AppColors.surfaceSoft,
            disabledForegroundColor: AppColors.textMuted,
            elevation: 0,
            minimumSize: Size(
              isFullWidth ? double.infinity : AppTheme.minTouchTarget,
              AppTheme.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space20,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: child,
        );
      case AppButtonVariant.destructive:
        button = FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.surfaceSoft,
            disabledForegroundColor: AppColors.textMuted,
            minimumSize: Size(
              isFullWidth ? double.infinity : AppTheme.minTouchTarget,
              AppTheme.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space20,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
          ),
          child: child,
        );
    }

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
