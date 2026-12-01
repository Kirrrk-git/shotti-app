/// Key anatomical landmarks tracked for human pose comparison (full 33-point BlazePose).
enum LandmarkType {
  // Face & Head
  nose,
  leftEyeInner,
  leftEye,
  leftEyeOuter,
  rightEyeInner,
  rightEye,
  rightEyeOuter,
  leftEar,
  rightEar,
  leftMouth,
  rightMouth,

  // Arms & Upper Body
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftPinky,
  rightPinky,
  leftIndex,
  rightIndex,
  leftThumb,
  rightThumb,

  // Torso & Legs
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
  leftHeel,
  rightHeel,
  leftFootIndex,
  rightFootIndex;

  /// Returns user-friendly name for guidance cues.
  String get displayName {
    switch (this) {
      case LandmarkType.nose:
        return 'Head';
      case LandmarkType.leftEyeInner:
      case LandmarkType.leftEye:
      case LandmarkType.leftEyeOuter:
        return 'Left eye';
      case LandmarkType.rightEyeInner:
      case LandmarkType.rightEye:
      case LandmarkType.rightEyeOuter:
        return 'Right eye';
      case LandmarkType.leftEar:
        return 'Left ear';
      case LandmarkType.rightEar:
        return 'Right ear';
      case LandmarkType.leftMouth:
      case LandmarkType.rightMouth:
        return 'Mouth';
      case LandmarkType.leftShoulder:
        return 'Left shoulder';
      case LandmarkType.rightShoulder:
        return 'Right shoulder';
      case LandmarkType.leftElbow:
        return 'Left elbow';
      case LandmarkType.rightElbow:
        return 'Right elbow';
      case LandmarkType.leftWrist:
        return 'Left wrist';
      case LandmarkType.rightWrist:
        return 'Right wrist';
      case LandmarkType.leftPinky:
      case LandmarkType.leftIndex:
      case LandmarkType.leftThumb:
        return 'Left hand';
      case LandmarkType.rightPinky:
      case LandmarkType.rightIndex:
      case LandmarkType.rightThumb:
        return 'Right hand';
      case LandmarkType.leftHip:
        return 'Left hip';
      case LandmarkType.rightHip:
        return 'Right hip';
      case LandmarkType.leftKnee:
        return 'Left knee';
      case LandmarkType.rightKnee:
        return 'Right knee';
      case LandmarkType.leftAnkle:
        return 'Left ankle';
      case LandmarkType.rightAnkle:
        return 'Right ankle';
      case LandmarkType.leftHeel:
      case LandmarkType.leftFootIndex:
        return 'Left foot';
      case LandmarkType.rightHeel:
      case LandmarkType.rightFootIndex:
        return 'Right foot';
    }
  }
}

/// A normalized 2D/3D joint landmark position extracted from a photo or camera frame.
class PoseLandmark {
  const PoseLandmark({
    required this.type,
    required this.x,
    required this.y,
    this.z = 0.0,
    required this.likelihood,
  });

  /// Joint identifier.
  final LandmarkType type;

  /// Normalized X coordinate in range [0.0, 1.0].
  final double x;

  /// Normalized Y coordinate in range [0.0, 1.0].
  final double y;

  /// Estimated relative depth coordinate.
  final double z;

  /// Model detection confidence in range [0.0, 1.0].
  final double likelihood;

  /// Whether this landmark has sufficient detection confidence.
  bool isConfident([double minLikelihood = 0.65]) =>
      likelihood >= minLikelihood;

  /// Creates a copy of this landmark with optional updated coordinates or confidence.
  PoseLandmark copyWith({
    LandmarkType? type,
    double? x,
    double? y,
    double? z,
    double? likelihood,
  }) {
    return PoseLandmark(
      type: type ?? this.type,
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      likelihood: likelihood ?? this.likelihood,
    );
  }

  /// Returns a copy mirrored horizontally for front-facing selfie camera alignment.
  PoseLandmark toMirrored() {
    return PoseLandmark(
      type: type,
      x: (1.0 - x).clamp(0.0, 1.0),
      y: y,
      z: z,
      likelihood: likelihood,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'x': x,
      'y': y,
      'z': z,
      'likelihood': likelihood,
    };
  }

  factory PoseLandmark.fromMap(Map<String, dynamic> map) {
    return PoseLandmark(
      type: LandmarkType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => LandmarkType.nose,
      ),
      x: (map['x'] as num?)?.toDouble() ?? 0.0,
      y: (map['y'] as num?)?.toDouble() ?? 0.0,
      z: (map['z'] as num?)?.toDouble() ?? 0.0,
      likelihood: (map['likelihood'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// A collection of landmarks representing a single snapshot of human posture.
class PoseFrame {
  const PoseFrame({required this.landmarks, required this.timestamp});

  final Map<LandmarkType, PoseLandmark> landmarks;
  final DateTime timestamp;

  /// Convenience lookup for a specific joint landmark.
  PoseLandmark? get(LandmarkType type) => landmarks[type];

  /// Average confidence across primary torso and arm landmarks.
  double get averageTorsoConfidence {
    final keyJoints = [
      LandmarkType.leftShoulder,
      LandmarkType.rightShoulder,
      LandmarkType.leftElbow,
      LandmarkType.rightElbow,
      LandmarkType.leftHip,
      LandmarkType.rightHip,
    ];

    double sum = 0.0;
    int count = 0;
    for (final joint in keyJoints) {
      final lm = landmarks[joint];
      if (lm != null) {
        sum += lm.likelihood;
        count++;
      }
    }
    return count > 0 ? sum / count : 0.0;
  }

  /// True if at least shoulders and one arm have sufficient detection confidence.
  bool get hasReliableUpperBody {
    final ls = landmarks[LandmarkType.leftShoulder]?.isConfident() ?? false;
    final rs = landmarks[LandmarkType.rightShoulder]?.isConfident() ?? false;
    return ls && rs;
  }
}
