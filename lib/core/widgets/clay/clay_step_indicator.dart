import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Compact vertical mini-pill + tick progress indicator for onboarding beats.
class ClayStepIndicator extends StatelessWidget {
  const ClayStepIndicator({
    super.key,
    required this.currentIndex,
    required this.totalCount,
    this.activeColor = AppColors.primary,
    this.inactiveColor,
  });

  final int currentIndex;
  final int totalCount;
  final Color activeColor;
  final Color? inactiveColor;

  @override
  Widget build(BuildContext context) {
    if (totalCount <= 0) {
      return const SizedBox.shrink();
    }

    final int activeIndex = currentIndex.clamp(0, totalCount - 1);
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final Duration duration = reduceMotion ? Duration.zero : AppMotion.state;
    final Color resolvedInactiveColor = inactiveColor ?? AppColors.warmLip;

    return Semantics(
      label: 'Step ${activeIndex + 1} of $totalCount',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (int index = 0; index < totalCount; index++) ...[
              if (index > 0) const SizedBox(width: 4.0),
              AnimatedContainer(
                duration: duration,
                curve: AppMotion.easeOutExpo,
                width: index == activeIndex ? 4.0 : 2.5,
                height: index == activeIndex ? 12.0 : 6.0,
                decoration: BoxDecoration(
                  color: index == activeIndex
                      ? activeColor
                      : resolvedInactiveColor,
                  borderRadius: BorderRadius.circular(999.0),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
