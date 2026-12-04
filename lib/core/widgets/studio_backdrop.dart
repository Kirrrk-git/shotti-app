import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Soft rose-blush ambient studio backdrop shared across main tabs.
///
/// Reproduces an airy daylight editorial canvas with subtle warm radial glows
/// fading cleanly into alabaster paper (`#FFFBF7`).
class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.78, -0.82),
                  radius: 1.05,
                  colors: [
                    AppColors.primaryTint.withValues(alpha: 0.48),
                    AppColors.roseTint.withValues(alpha: 0.24),
                    AppColors.background.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.85, -0.52),
                  radius: 0.95,
                  colors: [
                    AppColors.blushBorder.withValues(alpha: 0.22),
                    AppColors.primaryTint.withValues(alpha: 0.14),
                    AppColors.background.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
