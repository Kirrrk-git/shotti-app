import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';

/// Non-intrusive viewfinder overlay displaying real-time pose guidance cues.
class PoseGuidanceOverlay extends ConsumerWidget {
  const PoseGuidanceOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(poseGuidanceControllerProvider);

    if (!state.isEnabled || state.referencePose == null) {
      return const SizedBox.shrink();
    }

    final result = state.comparisonResult;

    return Stack(
      children: [
        // Subtle joint skeleton painter
        if (state.livePose != null && state.livePose!.hasReliableUpperBody)
          Positioned.fill(
            child: CustomPaint(
              painter: _PoseSkeletonPainter(
                livePose: state.livePose!,
                isAligned: result.state == PoseSimilarityState.aligned,
              ),
            ),
          ),

        // Actionable guidance pill at top center of camera viewfinder
        Positioned(
          top: 16,
          left: 20,
          right: 20,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _getBadgeBackgroundColor(result),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: _getBadgeBorderColor(result),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getStatusIcon(result),
                    size: 18,
                    color: _getStatusIconColor(result),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _getStatusText(result),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (result.matchPercentage != null &&
                      result.state !=
                          PoseSimilarityState.insufficientConfidence) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${result.matchPercentage!.toInt()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getBadgeBackgroundColor(PoseComparisonResult result) {
    if (result.isReady) {
      return AppColors.success.withValues(alpha: 0.85);
    }
    switch (result.state) {
      case PoseSimilarityState.aligned:
        return const Color(0xE6E5A823); // Amber holding
      case PoseSimilarityState.aligning:
        return const Color(0xD91E1E2C); // Dark slate
      case PoseSimilarityState.insufficientConfidence:
      case PoseSimilarityState.noPoseDetected:
        return Colors.black54;
    }
  }

  Color _getBadgeBorderColor(PoseComparisonResult result) {
    if (result.isReady) {
      return AppColors.success;
    }
    switch (result.state) {
      case PoseSimilarityState.aligned:
        return Colors.amberAccent;
      case PoseSimilarityState.aligning:
        return AppColors.accentCoral.withValues(alpha: 0.6);
      case PoseSimilarityState.insufficientConfidence:
      case PoseSimilarityState.noPoseDetected:
        return Colors.white24;
    }
  }

  IconData _getStatusIcon(PoseComparisonResult result) {
    if (result.isReady) return Icons.check_circle_rounded;
    switch (result.state) {
      case PoseSimilarityState.aligned:
        return Icons.timer_outlined;
      case PoseSimilarityState.aligning:
        return Icons.accessibility_new_rounded;
      case PoseSimilarityState.insufficientConfidence:
        return Icons.visibility_off_outlined;
      case PoseSimilarityState.noPoseDetected:
        return Icons.person_search_rounded;
    }
  }

  Color _getStatusIconColor(PoseComparisonResult result) {
    if (result.isReady) return Colors.white;
    switch (result.state) {
      case PoseSimilarityState.aligned:
        return Colors.white;
      case PoseSimilarityState.aligning:
        return AppColors.accentCoral;
      case PoseSimilarityState.insufficientConfidence:
      case PoseSimilarityState.noPoseDetected:
        return Colors.white70;
    }
  }

  String _getStatusText(PoseComparisonResult result) {
    if (result.isReady) {
      return 'Pose matched! Ready to capture';
    }
    if (result.state == PoseSimilarityState.aligned) {
      return 'Hold steady...';
    }
    if (result.primaryCue != null && result.primaryCue!.isNotEmpty) {
      return result.primaryCue!;
    }
    return result.state.statusMessage;
  }
}

/// Custom painter rendering subtle joint points and arm/torso lines.
class _PoseSkeletonPainter extends CustomPainter {
  const _PoseSkeletonPainter({required this.livePose, required this.isAligned});

  final PoseFrame livePose;
  final bool isAligned;

  @override
  void paint(Canvas canvas, Size size) {
    final jointPaint = Paint()
      ..color = isAligned ? AppColors.success : Colors.white70
      ..style = PaintingStyle.fill;

    final bonePaint = Paint()
      ..color = (isAligned ? AppColors.success : AppColors.accentCoral)
          .withValues(alpha: 0.4)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final connections = [
      (LandmarkType.leftShoulder, LandmarkType.rightShoulder),
      (LandmarkType.leftShoulder, LandmarkType.leftElbow),
      (LandmarkType.leftElbow, LandmarkType.leftWrist),
      (LandmarkType.rightShoulder, LandmarkType.rightElbow),
      (LandmarkType.rightElbow, LandmarkType.rightWrist),
      (LandmarkType.leftShoulder, LandmarkType.leftHip),
      (LandmarkType.rightShoulder, LandmarkType.rightHip),
      (LandmarkType.leftHip, LandmarkType.rightHip),
    ];

    // Draw connecting bones
    for (final conn in connections) {
      final p1 = livePose.get(conn.$1);
      final p2 = livePose.get(conn.$2);
      if (p1 != null && p2 != null && p1.isConfident() && p2.isConfident()) {
        final start = Offset(p1.x * size.width, p1.y * size.height);
        final end = Offset(p2.x * size.width, p2.y * size.height);
        canvas.drawLine(start, end, bonePaint);
      }
    }

    // Draw joint nodes
    for (final lm in livePose.landmarks.values) {
      if (lm.isConfident()) {
        final center = Offset(lm.x * size.width, lm.y * size.height);
        canvas.drawCircle(center, 4.0, jointPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PoseSkeletonPainter oldDelegate) {
    return oldDelegate.livePose != livePose ||
        oldDelegate.isAligned != isAligned;
  }
}
