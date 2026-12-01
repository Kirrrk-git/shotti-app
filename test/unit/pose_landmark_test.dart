import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

void main() {
  group('PoseLandmark Domain Unit Tests', () {
    test('isConfident checks threshold accurately', () {
      const confident = PoseLandmark(
        type: LandmarkType.leftShoulder,
        x: 0.5,
        y: 0.5,
        likelihood: 0.85,
      );
      const unconfident = PoseLandmark(
        type: LandmarkType.leftShoulder,
        x: 0.5,
        y: 0.5,
        likelihood: 0.40,
      );

      expect(confident.isConfident(), isTrue);
      expect(unconfident.isConfident(), isFalse);
      expect(unconfident.isConfident(0.30), isTrue);
    });

    test('toMirrored flips X axis correctly for front camera', () {
      const original = PoseLandmark(
        type: LandmarkType.rightElbow,
        x: 0.25,
        y: 0.60,
        z: -0.1,
        likelihood: 0.90,
      );

      final mirrored = original.toMirrored();
      expect(mirrored.x, closeTo(0.75, 0.001));
      expect(mirrored.y, 0.60);
      expect(mirrored.z, -0.1);
      expect(mirrored.type, LandmarkType.rightElbow);
      expect(mirrored.likelihood, 0.90);
    });

    test('serializes toMap and deserializes fromMap', () {
      const landmark = PoseLandmark(
        type: LandmarkType.nose,
        x: 0.50,
        y: 0.22,
        z: 0.05,
        likelihood: 0.96,
      );

      final map = landmark.toMap();
      expect(map['type'], 'nose');
      expect(map['x'], 0.50);
      expect(map['likelihood'], 0.96);

      final restored = PoseLandmark.fromMap(map);
      expect(restored.type, LandmarkType.nose);
      expect(restored.x, 0.50);
      expect(restored.likelihood, 0.96);
    });

    test('LandmarkType displayName provides user-friendly labels', () {
      expect(LandmarkType.leftElbow.displayName, 'Left elbow');
      expect(LandmarkType.rightShoulder.displayName, 'Right shoulder');
      expect(LandmarkType.nose.displayName, 'Head');
    });
  });

  group('PoseFrame Domain Unit Tests', () {
    test('hasReliableUpperBody requires both confident shoulders', () {
      final now = DateTime.now();
      final reliable = PoseFrame(
        landmarks: {
          LandmarkType.leftShoulder: const PoseLandmark(
            type: LandmarkType.leftShoulder,
            x: 0.6,
            y: 0.3,
            likelihood: 0.9,
          ),
          LandmarkType.rightShoulder: const PoseLandmark(
            type: LandmarkType.rightShoulder,
            x: 0.4,
            y: 0.3,
            likelihood: 0.88,
          ),
        },
        timestamp: now,
      );

      expect(reliable.hasReliableUpperBody, isTrue);

      final unreliable = PoseFrame(
        landmarks: {
          LandmarkType.leftShoulder: const PoseLandmark(
            type: LandmarkType.leftShoulder,
            x: 0.6,
            y: 0.3,
            likelihood: 0.9,
          ),
          LandmarkType.rightShoulder: const PoseLandmark(
            type: LandmarkType.rightShoulder,
            x: 0.4,
            y: 0.3,
            likelihood: 0.35, // low confidence
          ),
        },
        timestamp: now,
      );

      expect(unreliable.hasReliableUpperBody, isFalse);
    });

    test('averageTorsoConfidence computes mean likelihood', () {
      final frame = PoseFrame(
        landmarks: {
          LandmarkType.leftShoulder: const PoseLandmark(
            type: LandmarkType.leftShoulder,
            x: 0.6,
            y: 0.3,
            likelihood: 0.90,
          ),
          LandmarkType.rightShoulder: const PoseLandmark(
            type: LandmarkType.rightShoulder,
            x: 0.4,
            y: 0.3,
            likelihood: 0.80,
          ),
        },
        timestamp: DateTime.now(),
      );

      expect(frame.averageTorsoConfidence, closeTo(0.85, 0.01));
    });
  });
}
