import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Floating toolbar providing quick actions for overlay geometry and lock status.
class OverlayControlsBar extends StatelessWidget {
  const OverlayControlsBar({
    super.key,
    required this.transform,
    required this.onToggleLock,
    required this.onResetGeometry,
    required this.onToggleFlip,
    required this.onToggleVisibility,
  });

  final OverlayTransform transform;
  final VoidCallback onToggleLock;
  final VoidCallback onResetGeometry;
  final VoidCallback onToggleFlip;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space4,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Lock / Unlock toggle
          AppIconButton(
            icon: transform.isLocked
                ? Icons.lock_rounded
                : Icons.lock_open_rounded,
            semanticLabel: transform.isLocked
                ? 'Unlock overlay position and scale'
                : 'Lock overlay position and scale',
            tooltip: transform.isLocked ? 'Unlock overlay' : 'Lock overlay',
            foregroundColor: transform.isLocked
                ? AppColors.accentCoral
                : Colors.white,
            onPressed: () {
              HapticFeedback.selectionClick();
              onToggleLock();
            },
            size: 20,
          ),
          // Reset / Center geometry
          AppIconButton(
            icon: Icons.restart_alt_rounded,
            semanticLabel: 'Center and reset overlay scale',
            tooltip: 'Reset size & position',
            foregroundColor: Colors.white,
            onPressed: () {
              HapticFeedback.selectionClick();
              onResetGeometry();
            },
            size: 20,
          ),
          // Horizontal Flip toggle
          AppIconButton(
            icon: Icons.swap_horiz_rounded,
            semanticLabel: 'Flip reference photo horizontally',
            tooltip: 'Mirror reference photo',
            foregroundColor: transform.isFlippedHorizontally
                ? AppColors.primary
                : Colors.white,
            onPressed: () {
              HapticFeedback.selectionClick();
              onToggleFlip();
            },
            size: 20,
          ),
          // Visibility toggle
          AppIconButton(
            icon: transform.isVisible
                ? Icons.visibility_rounded
                : Icons.visibility_off_rounded,
            semanticLabel: transform.isVisible
                ? 'Temporarily hide reference overlay'
                : 'Show reference overlay',
            tooltip: transform.isVisible ? 'Hide overlay' : 'Show overlay',
            foregroundColor: transform.isVisible
                ? Colors.white
                : Colors.white38,
            onPressed: () {
              HapticFeedback.selectionClick();
              onToggleVisibility();
            },
            size: 20,
          ),
        ],
      ),
    );
  }
}
