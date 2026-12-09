import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/_clay_pressable_lip.dart';

/// Visual tone variants for [ClayPillButton].
enum ClayPillTone { primary, cream, charcoal }

/// Full-pill 3D clay CTA button with satin gradient/fill, top specular sheen,
/// depressible bottom lip, optional leading icon, and trailing arrow badge.
class ClayPillButton extends StatelessWidget {
  const ClayPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = ClayPillTone.primary,
    this.leadingIcon,
    this.showArrowBadge = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final ClayPillTone tone;
  final IconData? leadingIcon;
  final bool showArrowBadge;
  final bool fullWidth;

  _PillPalette _palette(bool enabled) {
    if (!enabled) {
      return const _PillPalette(
        faceColor: AppColors.surfaceSoft,
        lipColor: AppColors.divider,
        borderColor: AppColors.divider,
        foregroundColor: AppColors.textMuted,
        badgeBgColor: AppColors.divider,
        badgeIconColor: AppColors.textMuted,
      );
    }

    return switch (tone) {
      ClayPillTone.primary => _PillPalette(
        faceGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.clayLip,
            AppColors.primary,
            AppColors.primaryPressed,
          ],
        ),
        lipColor: AppColors.clayBerryInk,
        borderColor: AppColors.primaryPressed,
        foregroundColor: Colors.white,
        topSheenColor: AppColors.claySpecular.withValues(alpha: 0.34),
        badgeBgColor: Colors.white.withValues(alpha: 0.22),
        badgeIconColor: Colors.white,
      ),
      ClayPillTone.cream => const _PillPalette(
        faceColor: AppColors.surface,
        lipColor: Color(0xFFDFC8BF),
        borderColor: AppColors.divider,
        foregroundColor: AppColors.textPrimary,
        topSheenColor: Colors.white,
        badgeBgColor: AppColors.clayBlushBg,
        badgeIconColor: AppColors.clayBerryInk,
      ),
      ClayPillTone.charcoal => _PillPalette(
        faceGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.textPrimary, AppColors.cameraSurface],
        ),
        lipColor: const Color(0xFF0A090C),
        borderColor: AppColors.cameraDivider,
        foregroundColor: Colors.white,
        topSheenColor: Colors.white.withValues(alpha: 0.16),
        badgeBgColor: Colors.white.withValues(alpha: 0.14),
        badgeIconColor: Colors.white,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final _PillPalette colors = _palette(enabled);

    return ClayPressableLip(
      onPressed: onPressed,
      semanticLabel: label,
      borderRadius: AppTheme.radiusFull,
      lipHeight: 3.5,
      faceColor: colors.faceColor,
      faceGradient: colors.faceGradient,
      lipColor: colors.lipColor,
      borderColor: colors.borderColor,
      topSheenColor: colors.topSheenColor,
      constraints: BoxConstraints(
        minHeight: 54.0,
        minWidth: fullWidth ? double.infinity : AppTheme.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 20, color: colors.foregroundColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.foregroundColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (showArrowBadge) ...[
              const SizedBox(width: 10),
              SizedBox(
                width: 28,
                height: 28,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.badgeBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: colors.badgeIconColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PillPalette {
  const _PillPalette({
    this.faceColor,
    this.faceGradient,
    required this.lipColor,
    required this.borderColor,
    required this.foregroundColor,
    this.topSheenColor,
    required this.badgeBgColor,
    required this.badgeIconColor,
  });

  final Color? faceColor;
  final Gradient? faceGradient;
  final Color lipColor;
  final Color borderColor;
  final Color foregroundColor;
  final Color? topSheenColor;
  final Color badgeBgColor;
  final Color badgeIconColor;
}
