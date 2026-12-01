import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Soft lavender-blush ambient studio backdrop shared across main tabs.
///
/// Reproduces the airy editorial canvas with subtle violet radial glows
/// at the top and edges fading cleanly into warm off-white (#FCF8F6).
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
                  center: const Alignment(0.75, -0.82),
                  radius: 1.05,
                  colors: [
                    AppColors.lavender200.withValues(alpha: 0.42),
                    AppColors.primaryTint.withValues(alpha: 0.22),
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
                    AppColors.lavender400.withValues(alpha: 0.16),
                    AppColors.roseTint.withValues(alpha: 0.14),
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
