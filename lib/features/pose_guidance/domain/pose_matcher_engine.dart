import 'dart:math' as math;

import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// Pure algorithmic engine for comparing human poses using scale- and translation-invariant joint angles.
class PoseMatcherEngine {
  const PoseMatcherEngine({
    this.minConfidenceThreshold = 0.65,
    this.alignedAngleThresholdDegrees = 16.0,
  });

  /// Minimum confidence for an individual landmark to participate in geometry calculation.
  final double minConfidenceThreshold;

  /// Maximum average joint angle error allowed to classify as aligned.
  final double alignedAngleThresholdDegrees;

  /// Compares a live camera pose against a reference pose.
  PoseComparisonResult compare({
    required PoseFrame? liveFrame,
    required PoseFrame? referenceFrame,
    bool isMirrored = false,
  }) {
    if (liveFrame == null || liveFrame.landmarks.isEmpty) {
      return PoseComparisonResult.empty();
    }
    if (referenceFrame == null || referenceFrame.landmarks.isEmpty) {
      return PoseComparisonResult.empty();
    }

    // Verify key body landmarks have sufficient confidence
    if (!liveFrame.hasReliableUpperBody) {
      return PoseComparisonResult.lowConfidence();
    }

    final liveLandmarks = isMirrored
        ? liveFrame.landmarks.map((k, v) => MapEntry(k, v.toMirrored()))
        : liveFrame.landmarks;

    final deviations = <JointDeviation>[];

    int evaluatedJointCount = 0;

    // Evaluate primary joint angles
    evaluatedJointCount += _evaluateAngle(
      joint: LandmarkType.leftElbow,
      p1: liveLandmarks[LandmarkType.leftShoulder],
      p2: liveLandmarks[LandmarkType.leftElbow],
      p3: liveLandmarks[LandmarkType.leftWrist],
      refP1: referenceFrame.get(LandmarkType.leftShoulder),
      refP2: referenceFrame.get(LandmarkType.leftElbow),
      refP3: referenceFrame.get(LandmarkType.leftWrist),
      cueBuilder: (diff) =>
          diff > 0 ? 'Bend left arm slightly' : 'Extend left arm slightly',
      deviations: deviations,
    );

    evaluatedJointCount += _evaluateAngle(
      joint: LandmarkType.rightElbow,
      p1: liveLandmarks[LandmarkType.rightShoulder],
      p2: liveLandmarks[LandmarkType.rightElbow],
      p3: liveLandmarks[LandmarkType.rightWrist],
      refP1: referenceFrame.get(LandmarkType.rightShoulder),
      refP2: referenceFrame.get(LandmarkType.rightElbow),
      refP3: referenceFrame.get(LandmarkType.rightWrist),
      cueBuilder: (diff) =>
          diff > 0 ? 'Bend right arm slightly' : 'Extend right arm slightly',
      deviations: deviations,
    );

    evaluatedJointCount += _evaluateArmElevation(
      side: 'left',
      joint: LandmarkType.leftShoulder,
      shoulder: liveLandmarks[LandmarkType.leftShoulder],
      wrist: liveLandmarks[LandmarkType.leftWrist],
      refShoulder: referenceFrame.get(LandmarkType.leftShoulder),
      refWrist: referenceFrame.get(LandmarkType.leftWrist),
      deviations: deviations,
    );

    evaluatedJointCount += _evaluateArmElevation(
      side: 'right',
      joint: LandmarkType.rightShoulder,
      shoulder: liveLandmarks[LandmarkType.rightShoulder],
      wrist: liveLandmarks[LandmarkType.rightWrist],
      refShoulder: referenceFrame.get(LandmarkType.rightShoulder),
      refWrist: referenceFrame.get(LandmarkType.rightWrist),
      deviations: deviations,
    );

    if (evaluatedJointCount == 0) {
      return PoseComparisonResult.lowConfidence();
    }

    if (deviations.isEmpty) {
      return const PoseComparisonResult(
        state: PoseSimilarityState.aligned,
        matchPercentage: 98.0,
        primaryCue: 'Great match! Hold pose',
        deviations: [],
      );
    }

    // Calculate average angular error
    final totalError = deviations.fold<double>(
      0.0,
      (sum, d) => sum + d.angularDifferenceDegrees,
    );
    final avgError = totalError / deviations.length;

    // Convert average angular error into a transparent match percentage
    // Error <= 5 deg -> 98%, Error 15 deg -> ~85%, Error 45 deg -> ~55%
    final matchPercentage = (100.0 - (avgError * 1.0)).clamp(30.0, 99.0);

    // Identify primary cue: pick the largest actionable deviation
    deviations.sort(
      (a, b) =>
          b.angularDifferenceDegrees.compareTo(a.angularDifferenceDegrees),
    );
    final highestDeviation = deviations.first;

    final isAligned = avgError <= alignedAngleThresholdDegrees;

    return PoseComparisonResult(
      state: isAligned
          ? PoseSimilarityState.aligned
          : PoseSimilarityState.aligning,
      matchPercentage: double.parse(matchPercentage.toStringAsFixed(1)),
      primaryCue: isAligned
          ? 'Great match! Hold pose'
          : highestDeviation.recommendedAdjustment,
      deviations: deviations,
    );
  }

  int _evaluateAngle({
    required LandmarkType joint,
    required PoseLandmark? p1,
    required PoseLandmark? p2,
    required PoseLandmark? p3,
    required PoseLandmark? refP1,
    required PoseLandmark? refP2,
    required PoseLandmark? refP3,
    required String Function(double diff) cueBuilder,
    required List<JointDeviation> deviations,
  }) {
    if (p1 == null ||
        p2 == null ||
        p3 == null ||
        refP1 == null ||
        refP2 == null ||
        refP3 == null) {
      return 0;
    }
    if (!p1.isConfident(minConfidenceThreshold) ||
        !p2.isConfident(minConfidenceThreshold) ||
        !p3.isConfident(minConfidenceThreshold) ||
        !refP1.isConfident(minConfidenceThreshold) ||
        !refP2.isConfident(minConfidenceThreshold) ||
        !refP3.isConfident(minConfidenceThreshold)) {
      return 0;
    }

    final liveAngle = _calculateAngleDegrees(p1, p2, p3);
    final refAngle = _calculateAngleDegrees(refP1, refP2, refP3);
    final diff = liveAngle - refAngle;
    final absDiff = diff.abs();

    if (absDiff > 12.0) {
      deviations.add(
        JointDeviation(
          joint: joint,
          angularDifferenceDegrees: absDiff,
          recommendedAdjustment: cueBuilder(diff),
        ),
      );
    }
    return 1;
  }

  int _evaluateArmElevation({
    required String side,
    required LandmarkType joint,
    required PoseLandmark? shoulder,
    required PoseLandmark? wrist,
    required PoseLandmark? refShoulder,
    required PoseLandmark? refWrist,
    required List<JointDeviation> deviations,
  }) {
    if (shoulder == null ||
        wrist == null ||
        refShoulder == null ||
        refWrist == null) {
      return 0;
    }
    if (!shoulder.isConfident(minConfidenceThreshold) ||
        !wrist.isConfident(minConfidenceThreshold) ||
        !refShoulder.isConfident(minConfidenceThreshold) ||
        !refWrist.isConfident(minConfidenceThreshold)) {
      return 0;
    }

    // Compute vertical difference relative to shoulder height
    final liveDy = wrist.y - shoulder.y;
    final refDy = refWrist.y - refShoulder.y;
    final dyDiff = liveDy - refDy;

    // dyDiff > 0 means wrist is too low relative to shoulder
    if (dyDiff.abs() > 0.12) {
      final diffDeg = (dyDiff.abs() * 100.0).clamp(10.0, 60.0);
      deviations.add(
        JointDeviation(
          joint: joint,
          angularDifferenceDegrees: diffDeg,
          recommendedAdjustment: dyDiff > 0
              ? 'Raise $side arm'
              : 'Lower $side arm',
        ),
      );
    }
    return 1;
  }

  /// Calculates the 2D angle (in degrees) formed at vertex [p2] between [p1] and [p3].
  double _calculateAngleDegrees(
    PoseLandmark p1,
    PoseLandmark p2,
    PoseLandmark p3,
  ) {
    final v1x = p1.x - p2.x;
    final v1y = p1.y - p2.y;
    final v2x = p3.x - p2.x;
    final v2y = p3.y - p2.y;

    final dot = (v1x * v2x) + (v1y * v2y);
    final mag1 = math.sqrt((v1x * v1x) + (v1y * v1y));
    final mag2 = math.sqrt((v2x * v2x) + (v2y * v2y));

    if (mag1 == 0 || mag2 == 0) return 0.0;

    final cosTheta = (dot / (mag1 * mag2)).clamp(-1.0, 1.0);
    return math.acos(cosTheta) * (180.0 / math.pi);
  }
}
