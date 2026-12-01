import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// State of posture alignment between current camera subject and reference image.
enum PoseSimilarityState {
  /// No human body detected in the frame.
  noPoseDetected,

  /// Partial or low-confidence detection (e.g. poor lighting, occlusion).
  insufficientConfidence,

  /// Pose detected; user is in progress of adjusting posture.
  aligning,

  /// Pose matches the reference within acceptable thresholds and has stabilized.
  aligned;

  /// User-facing status label.
  String get statusMessage {
    switch (this) {
      case PoseSimilarityState.noPoseDetected:
        return 'Looking for subject...';
      case PoseSimilarityState.insufficientConfidence:
        return 'Ensure subject is clearly visible';
      case PoseSimilarityState.aligning:
        return 'Adjusting pose...';
      case PoseSimilarityState.aligned:
        return 'Pose matched! Hold steady';
    }
  }
}

/// Detailed deviation metric for a specific joint angle or position.
class JointDeviation {
  const JointDeviation({
    required this.joint,
    required this.angularDifferenceDegrees,
    required this.recommendedAdjustment,
  });

  final LandmarkType joint;
  final double angularDifferenceDegrees;
  final String recommendedAdjustment;
}

/// Outcome of comparing a live camera pose frame against a reference pose frame.
class PoseComparisonResult {
  const PoseComparisonResult({
    required this.state,
    this.matchPercentage,
    this.primaryCue,
    this.deviations = const [],
    this.isStable = false,
  });

  /// Current alignment state.
  final PoseSimilarityState state;

  /// Match score in percentage [0.0 - 100.0], or null when confidence is insufficient.
  final double? matchPercentage;

  /// Single actionable instruction presented to the user.
  final String? primaryCue;

  /// Detailed joint angular differences.
  final List<JointDeviation> deviations;

  /// True if alignment has remained within threshold for required stability window.
  final bool isStable;

  /// Whether the alignment is ready for high-fidelity recreation capture.
  bool get isReady => state == PoseSimilarityState.aligned && isStable;

  /// Factory for empty or non-detected frames.
  factory PoseComparisonResult.empty() {
    return const PoseComparisonResult(
      state: PoseSimilarityState.noPoseDetected,
      matchPercentage: null,
      primaryCue: null,
    );
  }

  /// Factory for low-confidence frames where advice would be misleading.
  factory PoseComparisonResult.lowConfidence() {
    return const PoseComparisonResult(
      state: PoseSimilarityState.insufficientConfidence,
      matchPercentage: null,
      primaryCue: 'Step into view with clear lighting',
    );
  }
}
