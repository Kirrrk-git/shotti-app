import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Compact sliding segmented capsule switching between Ghost and Outline overlay modes.
class ReferencePoseStrip extends StatelessWidget {
  const ReferencePoseStrip({
    super.key,
    required this.selectedMode,
    required this.onModeChanged,
  });

  final OverlayDisplayMode selectedMode;
  final ValueChanged<OverlayDisplayMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.state);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.cameraSurfaceElevated,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: OverlayDisplayMode.values.map((mode) {
          final isSelected = selectedMode == mode;
          return Semantics(
            button: true,
            selected: isSelected,
            label: '${mode.label} overlay mode',
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onModeChanged(mode);
              },
              child: AnimatedContainer(
                duration: duration,
                curve: AppMotion.easeOutExpo,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Text(
                  mode.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.cameraBackground
                        : Colors.white70,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
