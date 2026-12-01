import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';

/// Minimal whisper-thin horizon level reticle and tabular angle badge.
class HorizonLevelOverlay extends ConsumerWidget {
  const HorizonLevelOverlay({super.key, this.rollAngle});

  final double? rollAngle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeRollAngle =
        rollAngle ?? ref.watch(rollAngleStreamProvider).asData?.value ?? 0.0;
    final isLevel = activeRollAngle.abs() <= 1.5;
    final levelColor = isLevel
        ? AppColors.studioMint
        : Colors.white.withValues(alpha: 0.72);

    return IgnorePointer(
      child: Center(
        child: Semantics(
          label: 'Camera horizon level indicator',
          value: isLevel
              ? 'Level'
              : '${activeRollAngle.toStringAsFixed(1)} degrees tilt',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 148,
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: levelColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Transform.rotate(
                      angle: -activeRollAngle * (math.pi / 180.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 38,
                            height: isLevel ? 2.5 : 1.5,
                            decoration: BoxDecoration(
                              color: levelColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: 38,
                            height: isLevel ? 2.5 : 1.5,
                            decoration: BoxDecoration(
                              color: levelColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isLevel
                        ? AppColors.studioMint.withValues(alpha: 0.55)
                        : Colors.white24,
                  ),
                ),
                child: Text(
                  isLevel
                      ? 'LEVEL 0°'
                      : '${activeRollAngle.toStringAsFixed(1)}°',
                  style: TextStyle(
                    color: levelColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
