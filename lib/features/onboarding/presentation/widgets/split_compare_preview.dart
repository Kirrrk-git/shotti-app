import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

/// Interactive split-wipe preview comparing a layout-matched [MatchedPhotoPair].
///
/// The recreated photo sits underneath on the right while the original reference
/// sits clipped above it on the left. Users can drag horizontally anywhere on
/// the frame or tap to toggle split positions.
class SplitComparePreview extends StatelessWidget {
  const SplitComparePreview({
    super.key,
    required this.pair,
    required this.splitFraction,
    required this.onDragDelta,
    required this.onTapToggle,
    this.sliderKey,
    this.height = 290,
    this.hintText,
  });

  final MatchedPhotoPair pair;
  final double splitFraction;
  final void Function(double dx, double width) onDragDelta;
  final VoidCallback onTapToggle;
  final Key? sliderKey;
  final double height;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cameraBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double w = constraints.maxWidth;
          final double h = constraints.maxHeight;
          final double splitX = (w * splitFraction).clamp(16.0, w - 16.0);

          return Semantics(
            button: true,
            label:
                'Compare ${pair.label} reference and recreated photo. Double tap to toggle split.',
            onTap: onTapToggle,
            child: GestureDetector(
              key: sliderKey,
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (d) => onDragDelta(d.delta.dx, w),
              onTap: onTapToggle,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Bottom layer: Recreated clean shot revealed as user slides left
                  Image.asset(
                    pair.recreatedAsset,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        Container(color: AppColors.surfaceSoft),
                  ),

                  // Top clipped layer: Reference shot revealed on the left side
                  ClipRect(
                    clipper: _LeftSplitClipper(width: splitX),
                    child: Image.asset(
                      pair.referenceAsset,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          Container(color: AppColors.surfaceSoft),
                    ),
                  ),

                  // Corner badges
                  const Positioned(
                    left: 12,
                    top: 12,
                    child: _CompareSideTag(
                      label: 'Reference',
                      bg: AppColors.cameraSurfaceOverlay,
                      borderColor: Colors.white24,
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _CompareSideTag(
                      label: 'Recreated',
                      bg: AppColors.success.withValues(alpha: 0.90),
                      borderColor: AppColors.studioMint,
                    ),
                  ),

                  if (hintText != null)
                    Positioned(
                      bottom: 10,
                      left: 12,
                      right: 12,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cameraSurfaceOverlay,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Text(
                            hintText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Vertical wipe line and tactile drag handle
                  Positioned(
                    left: splitX - 1.2,
                    top: 0,
                    bottom: 0,
                    width: 2.4,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Positioned(
                    left: splitX - 19,
                    top: h * 0.5 - 19,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.compare_arrows_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  const _LeftSplitClipper({required this.width});

  final double width;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, width, size.height);

  @override
  bool shouldReclip(covariant _LeftSplitClipper oldClipper) =>
      oldClipper.width != width;
}

class _CompareSideTag extends StatelessWidget {
  const _CompareSideTag({
    required this.label,
    required this.bg,
    required this.borderColor,
  });

  final String label;
  final Color bg;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
