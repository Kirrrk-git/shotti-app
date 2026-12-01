import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';

/// Compact ephemeral viewfinder coach pill.
///
/// Designed to gracefully appear on meaningful state transitions (guide loaded,
/// locked/unlocked, peeking, or future alignment updates) and fade back out.
class MascotGuidancePill extends StatelessWidget {
  const MascotGuidancePill({
    super.key,
    required this.result,
    this.hasActiveReference = true,
    this.isLocked = false,
    this.isPeekingLive = false,
    this.headlineOverride,
    this.subtitleOverride,
  });

  final PoseComparisonResult result;
  final bool hasActiveReference;
  final bool isLocked;
  final bool isPeekingLive;
  final String? headlineOverride;
  final String? subtitleOverride;

  bool get _hasLivePoseFeed =>
      result.state != PoseSimilarityState.noPoseDetected;

  ShottiMascotState _getMascotState() {
    if (!hasActiveReference || isPeekingLive) return ShottiMascotState.waiting;
    if (_hasLivePoseFeed) {
      if (result.isReady || result.state == PoseSimilarityState.aligned) {
        return ShottiMascotState.lockedIn;
      }
      if (result.state == PoseSimilarityState.aligning) {
        return ShottiMascotState.nudging;
      }
    }
    return isLocked ? ShottiMascotState.lockedIn : ShottiMascotState.waiting;
  }

  Color _getBorderColor() {
    if (isPeekingLive) return Colors.white24;
    if (_hasLivePoseFeed) {
      if (result.isReady || result.state == PoseSimilarityState.aligned) {
        return AppColors.studioMint;
      }
      if (result.state == PoseSimilarityState.aligning) {
        return AppColors.sunbeam;
      }
    }
    if (isLocked && hasActiveReference) return AppColors.sunbeam;
    return Colors.white.withValues(alpha: 0.18);
  }

  String _getHeadline() {
    if (headlineOverride != null) return headlineOverride!;
    if (isPeekingLive) return 'Peeking live view';
    if (!hasActiveReference) return 'Ready to frame';
    if (_hasLivePoseFeed) {
      if (result.isReady || result.state == PoseSimilarityState.aligned) {
        return 'Aligned. Snap it!';
      }
      if (result.state == PoseSimilarityState.aligning) {
        final cue = result.primaryCue;
        return (cue != null && cue.isNotEmpty) ? cue : 'Adjust framing';
      }
    }
    if (isLocked) return 'Guide locked';
    return 'Drag or pinch guide to fit';
  }

  String _getSubtitle() {
    if (subtitleOverride != null) return subtitleOverride!;
    if (isPeekingLive) return 'Release to restore guide';
    if (!hasActiveReference) return 'Tap bottom-left tile to add a guide';
    if (_hasLivePoseFeed &&
        result.matchPercentage != null &&
        result.matchPercentage! > 0) {
      return 'Estimated alignment ${result.matchPercentage!.toInt()}%';
    }
    if (isLocked) return 'Overlay stays off your saved photo';
    return 'Tap Lock edge icon when lined up';
  }

  ShottiPose _getMascotPose(ShottiMascotState state) {
    return switch (state) {
      ShottiMascotState.waiting => ShottiPose.expFocused,
      ShottiMascotState.nudging => ShottiPose.expThinking,
      ShottiMascotState.lockedIn => ShottiPose.expHappy,
    };
  }

  @override
  Widget build(BuildContext context) {
    final mascotState = _getMascotState();
    final mascotPose = _getMascotPose(mascotState);
    final borderColor = _getBorderColor();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.cameraSurfaceOverlay,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShottiMascot.state(mascotPose, size: 26, glow: false, animate: false),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getHeadline(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _getSubtitle(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
