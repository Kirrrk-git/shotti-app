import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';

/// Purpose-built bottom shutter deck for Reference -> Recreation shooting:
/// - Left: Reference Guide Upload / Active Reference Slot (opens In-Camera Reference Tray)
/// - Center: Sculpted Shotti Aperture Shutter (broken 4-arc framing ring when guided)
/// - Right: Camera Flip / Switch Lens Button
class ReferenceShutterDeck extends StatelessWidget {
  const ReferenceShutterDeck({
    super.key,
    required this.reference,
    required this.isInitialized,
    required this.isCapturing,
    required this.countdownRemaining,
    required this.hasActiveGuide,
    required this.onOpenReferenceTray,
    required this.onCapturePressed,
    required this.onSwitchCamera,
    this.lensFlipTurns = 0.0,
  });

  final ReferenceImage? reference;
  final bool isInitialized;
  final bool isCapturing;
  final int? countdownRemaining;
  final bool hasActiveGuide;
  final VoidCallback onOpenReferenceTray;
  final VoidCallback onCapturePressed;
  final VoidCallback onSwitchCamera;
  final double lensFlipTurns;

  @override
  Widget build(BuildContext context) {
    final bool canCapture = isInitialized && !isCapturing;
    final bool isInteractive = canCapture || countdownRemaining != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 84,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Reference Upload / Active Reference Slot
            Semantics(
              button: true,
              label: reference != null
                  ? 'Change active reference guide (${reference!.title ?? 'Guide'})'
                  : 'Upload a reference photo to guide framing',
              child: SpringPressable(
                key: const Key('camera_reference_slot_button'),
                pressedScale: 0.94,
                onTap: onOpenReferenceTray,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(
                    child: _ReferenceSlotCard(reference: reference),
                  ),
                ),
              ),
            ),

            // Center: Sculpted Shotti Aperture Shutter
            Semantics(
              button: true,
              enabled: isInteractive,
              label: countdownRemaining != null
                  ? 'Cancel timer countdown'
                  : (isCapturing ? 'Capturing photo' : 'Take photo'),
              child: SpringPressable(
                key: const Key('camera_shutter_button'),
                pressedScale: 0.92,
                onTap: isInteractive ? onCapturePressed : null,
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: hasActiveGuide ? 1.0 : 0.0),
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.state,
                        ),
                        curve: AppMotion.easeOutExpo,
                        builder: (context, guidedFactor, _) {
                          return CustomPaint(
                            size: const Size.square(78),
                            painter: _ShottiShutterRingPainter(
                              color: AppColors.darkroomPorcelain.withValues(
                                alpha: isInteractive ? 0.96 : 0.36,
                              ),
                              guidedFactor: guidedFactor,
                            ),
                          );
                        },
                      ),
                      AnimatedContainer(
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.state,
                        ),
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isInteractive
                              ? const RadialGradient(
                                  center: Alignment(0.0, -0.45),
                                  radius: 0.95,
                                  colors: [Colors.white, Color(0xFFECEAE4)],
                                )
                              : null,
                          color: isInteractive ? null : Colors.white38,
                          boxShadow: isInteractive
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: isCapturing
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.darkroomCanvas,
                                  ),
                                )
                              : countdownRemaining != null
                              ? Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: AppColors.darkroomCanvas,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Right: Camera Flip / Switch Lens Button
            Semantics(
              button: true,
              label: 'Switch camera lens',
              child: SpringPressable(
                key: const Key('camera_switch_lens_button'),
                pressedScale: 0.90,
                onTap: onSwitchCamera,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.darkroomSurface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: AnimatedRotation(
                        turns: lensFlipTurns,
                        duration: AppMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 300),
                        ),
                        curve: AppMotion.easeOutExpo,
                        child: const CameraSoftIcon(
                          type: CameraSoftIconType.flipLens,
                          size: 22,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShottiShutterRingPainter extends CustomPainter {
  const _ShottiShutterRingPainter({
    required this.color,
    required this.guidedFactor,
  });

  final Color color;
  final double guidedFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final double strokeWidth = 2.2 + (0.4 * guidedFactor);
    final double inset = strokeWidth / 2 + 1.0;
    final Rect oval = Offset.zero & size;
    final Rect ringRect = oval.deflate(inset);

    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (guidedFactor < 0.02) {
      canvas.drawOval(ringRect, paint);
      return;
    }

    // Smoothly transition from closed 90deg quadrants into 4x 68deg corner arcs
    // leaving crisp 22deg cardinal optical gaps at N/S/E/W.
    final double sweepDeg = 90.0 - (22.0 * guidedFactor);
    final double sweepRad = sweepDeg * math.pi / 180.0;
    const List<double> centersDeg = [45.0, 135.0, 225.0, 315.0];

    for (final centerDeg in centersDeg) {
      final double startRad = (centerDeg - sweepDeg / 2.0) * math.pi / 180.0;
      canvas.drawArc(ringRect, startRad, sweepRad, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShottiShutterRingPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.guidedFactor != guidedFactor;
  }
}

class _ReferenceSlotCard extends StatelessWidget {
  const _ReferenceSlotCard({required this.reference});

  final ReferenceImage? reference;

  Widget _buildImage(ReferenceImage ref) {
    if (ref.isAsset && ref.filePath.isEmpty) {
      return Image.asset(
        ref.assetPath!,
        fit: BoxFit.cover,
        cacheWidth: 160,
        errorBuilder: (_, _, _) => const Center(
          child: CameraSoftIcon(
            type: CameraSoftIconType.guideStack,
            color: Colors.white,
            size: 22,
          ),
        ),
      );
    }
    return Image.file(
      File(ref.filePath),
      fit: BoxFit.cover,
      cacheWidth: 160,
      errorBuilder: (_, _, _) => ref.isAsset
          ? Image.asset(ref.assetPath!, fit: BoxFit.cover, cacheWidth: 160)
          : const Center(
              child: CameraSoftIcon(
                type: CameraSoftIconType.guideStack,
                color: Colors.white,
                size: 22,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRef = reference != null;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.darkroomSurface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasRef
          ? _buildImage(reference!)
          : const Center(
              child: CameraSoftIcon(
                type: CameraSoftIconType.guideStack,
                color: Colors.white,
                size: 22,
              ),
            ),
    );
  }
}
