import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_matcher_engine.dart';

void main() {
  group('PoseMatcherEngine Unit Tests', () {
    const engine = PoseMatcherEngine();

    test('returns empty result when either frame is null or empty', () {
      final res1 = engine.compare(liveFrame: null, referenceFrame: null);
      expect(res1.state, PoseSimilarityState.noPoseDetected);

      final emptyFrame = PoseFrame(landmarks: {}, timestamp: DateTime.now());
      final res2 = engine.compare(
        liveFrame: emptyFrame,
        referenceFrame: emptyFrame,
      );
      expect(res2.state, PoseSimilarityState.noPoseDetected);
    });

    test('returns lowConfidence when live frame lacks reliable upper body', () {
      final now = DateTime.now();
      final refFrame = PoseFrame(
        landmarks: {
          LandmarkType.leftShoulder: const PoseLandmark(
            type: LandmarkType.leftShoulder,
            x: 0.6,
            y: 0.3,
            likelihood: 0.95,
          ),
          LandmarkType.rightShoulder: const PoseLandmark(
            type: LandmarkType.rightShoulder,
            x: 0.4,
            y: 0.3,
            likelihood: 0.95,
          ),
        },
        timestamp: now,
      );

      final occludedLive = PoseFrame(
        landmarks: {
          LandmarkType.leftShoulder: const PoseLandmark(
            type: LandmarkType.leftShoulder,
            x: 0.6,
            y: 0.3,
            likelihood: 0.20, // Occluded
          ),
        },
        timestamp: now,
      );

      final result = engine.compare(
        liveFrame: occludedLive,
        referenceFrame: refFrame,
      );

      expect(result.state, PoseSimilarityState.insufficientConfidence);
      expect(result.matchPercentage, isNull);
    });

    test('detects alignment and high match percentage on identical poses', () {
      final now = DateTime.now();
      final baseLandmarks = <LandmarkType, PoseLandmark>{
        LandmarkType.leftShoulder: const PoseLandmark(
          type: LandmarkType.leftShoulder,
          x: 0.60,
          y: 0.30,
          likelihood: 0.95,
        ),
        LandmarkType.rightShoulder: const PoseLandmark(
          type: LandmarkType.rightShoulder,
          x: 0.40,
          y: 0.30,
          likelihood: 0.95,
        ),
        LandmarkType.leftElbow: const PoseLandmark(
          type: LandmarkType.leftElbow,
          x: 0.65,
          y: 0.45,
          likelihood: 0.90,
        ),
        LandmarkType.rightElbow: const PoseLandmark(
          type: LandmarkType.rightElbow,
          x: 0.35,
          y: 0.45,
          likelihood: 0.90,
        ),
        LandmarkType.leftWrist: const PoseLandmark(
          type: LandmarkType.leftWrist,
          x: 0.65,
          y: 0.60,
          likelihood: 0.90,
        ),
        LandmarkType.rightWrist: const PoseLandmark(
          type: LandmarkType.rightWrist,
          x: 0.35,
          y: 0.60,
          likelihood: 0.90,
        ),
      };

      final ref = PoseFrame(landmarks: baseLandmarks, timestamp: now);
      final live = PoseFrame(landmarks: Map.of(baseLandmarks), timestamp: now);

      final result = engine.compare(liveFrame: live, referenceFrame: ref);
      expect(result.state, PoseSimilarityState.aligned);
      expect(result.matchPercentage, greaterThanOrEqualTo(90.0));
    });

    test(
      'generates actionable directional cue when arm elevation deviates',
      () {
        final now = DateTime.now();
        final refFrame = PoseFrame(
          landmarks: {
            LandmarkType.leftShoulder: const PoseLandmark(
              type: LandmarkType.leftShoulder,
              x: 0.60,
              y: 0.40,
              likelihood: 0.95,
            ),
            LandmarkType.rightShoulder: const PoseLandmark(
              type: LandmarkType.rightShoulder,
              x: 0.40,
              y: 0.40,
              likelihood: 0.95,
            ),
            LandmarkType.leftWrist: const PoseLandmark(
              type: LandmarkType.leftWrist,
              x: 0.70,
              y: 0.20, // Raised above shoulder in reference
              likelihood: 0.90,
            ),
            LandmarkType.rightWrist: const PoseLandmark(
              type: LandmarkType.rightWrist,
              x: 0.30,
              y: 0.60,
              likelihood: 0.90,
            ),
          },
          timestamp: now,
        );

        final liveFrame = PoseFrame(
          landmarks: {
            LandmarkType.leftShoulder: const PoseLandmark(
              type: LandmarkType.leftShoulder,
              x: 0.60,
              y: 0.40,
              likelihood: 0.95,
            ),
            LandmarkType.rightShoulder: const PoseLandmark(
              type: LandmarkType.rightShoulder,
              x: 0.40,
              y: 0.40,
              likelihood: 0.95,
            ),
            LandmarkType.leftWrist: const PoseLandmark(
              type: LandmarkType.leftWrist,
              x: 0.70,
              y: 0.60, // Hanging low in live frame
              likelihood: 0.90,
            ),
            LandmarkType.rightWrist: const PoseLandmark(
              type: LandmarkType.rightWrist,
              x: 0.30,
              y: 0.60,
              likelihood: 0.90,
            ),
          },
          timestamp: now,
        );

        final result = engine.compare(
          liveFrame: liveFrame,
          referenceFrame: refFrame,
        );
        expect(result.state, PoseSimilarityState.aligning);
        expect(result.primaryCue, contains('Raise left arm'));
      },
    );
  });
}
