import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Tactile coral-clay card surface with a top specular rim, warm ambient
/// shadow, bottom extruded clay lip, and optional receding ghost card layers.
class ClaySurface extends StatelessWidget {
  const ClaySurface({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.borderRadius = 24.0,
    this.lipHeight = 3.5,
    this.lipColor,
    this.borderColor,
    this.padding,
    this.stackedGhostLayers = 0,
  });

  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final double borderRadius;
  final double lipHeight;
  final Color? lipColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final int stackedGhostLayers;

  @override
  Widget build(BuildContext context) {
    final int ghostCount = stackedGhostLayers.clamp(0, 4);
    final double effectiveLip = lipHeight > 0 ? lipHeight : 0.0;
    final double topReservation = ghostCount * 7.0;
    final BorderRadius cardRadius = BorderRadius.circular(borderRadius);

    final Widget paddedChild = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    final Widget mainCard = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? (gradient == null ? AppColors.surface : null),
        gradient: gradient,
        borderRadius: cardRadius,
        border: Border.all(color: borderColor ?? AppColors.divider, width: 1.2),
        boxShadow: effectiveLip <= 0
            ? const [
                BoxShadow(
                  color: AppColors.clayWarmShadow,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          paddedChild,
          Positioned(
            top: 1.0,
            left: 0,
            right: 0,
            height: 1.0,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                  widthFactor: 0.84,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.claySpecular.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: topReservation, bottom: effectiveLip),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int layer = ghostCount; layer >= 1; layer--)
            Positioned(
              top: -7.0 * layer,
              left: 0,
              right: 0,
              bottom: 6.0,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FractionallySizedBox(
                    widthFactor: (1.0 - layer * 0.07).clamp(0.55, 1.0),
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: (0.72 - (layer - 1) * 0.22).clamp(0.2, 0.8),
                        ),
                        borderRadius: BorderRadius.circular(
                          (borderRadius - layer * 2.0).clamp(
                            10.0,
                            borderRadius,
                          ),
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: (0.85 - (layer - 1) * 0.2).clamp(0.3, 0.9),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (effectiveLip > 0)
            Positioned.fill(
              top: effectiveLip,
              bottom: -effectiveLip,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: lipColor ?? AppColors.warmLip,
                  borderRadius: cardRadius,
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.clayWarmShadow,
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
              ),
            ),
          mainCard,
        ],
      ),
    );
  }
}
