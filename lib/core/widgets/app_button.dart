import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

enum AppButtonVariant { primary, brand, secondary, neutral, destructive }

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor;
    final Color fgColor;
    BorderSide side = BorderSide.none;
    List<BoxShadow>? shadows;

    switch (variant) {
      case AppButtonVariant.primary:
        bgColor = isDark ? Colors.white : AppColors.obsidian;
        fgColor = isDark ? AppColors.obsidian : Colors.white;
        if (effectiveOnPressed != null) {
          shadows = [
            BoxShadow(
              color: isDark ? const Color(0x28000000) : const Color(0x22171216),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ];
        }
      case AppButtonVariant.brand:
        bgColor = AppColors.clayBody;
        fgColor = Colors.white;
        if (effectiveOnPressed != null) {
          shadows = const [
            BoxShadow(
              color: Color(0x47E11162),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ];
        }
      case AppButtonVariant.secondary:
        bgColor = isDark ? AppColors.cameraSurfaceElevated : AppColors.surface;
        fgColor = isDark ? Colors.white : AppColors.textPrimary;
        side = BorderSide(
          color: isDark ? AppColors.cameraDivider : AppColors.studioBorder,
          width: 1.2,
        );
      case AppButtonVariant.neutral:
        bgColor = isDark
            ? AppColors.cameraSurfaceElevated
            : const Color(0xFFEFEFF2);
        fgColor = isDark ? Colors.white : AppColors.obsidian;
        side = BorderSide(
          color: isDark ? AppColors.cameraDivider : const Color(0xFFD6D6DC),
          width: 1.2,
        );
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
            (variant == AppButtonVariant.secondary ||
                        variant == AppButtonVariant.neutral) &&
                    !isDark
                ? AppColors.obsidian
                : fgColor,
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

    final bool useBrandGradient =
        variant == AppButtonVariant.brand && effectiveOnPressed != null;

    final Widget button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        gradient: useBrandGradient
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.clayHighlight,
                  AppColors.clayBody,
                  AppColors.clayLip,
                ],
              )
            : null,
        boxShadow: shadows,
      ),
      child: FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: useBrandGradient ? Colors.transparent : bgColor,
          shadowColor: Colors.transparent,
          foregroundColor: fgColor,
          disabledBackgroundColor: isDark
              ? AppColors.cameraSurfaceElevated
              : AppColors.surfaceSoft,
          disabledForegroundColor: isDark
              ? Colors.white38
              : AppColors.textMuted,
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
