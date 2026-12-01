import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';
import 'package:shotti_app/features/pose_guidance/presentation/widgets/pose_guidance_overlay.dart';

void main() {
  group('PoseGuidanceOverlay Widget Tests', () {
    testWidgets('renders SizedBox.shrink when guidance is disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: Stack(children: [PoseGuidanceOverlay()])),
          ),
        ),
      );

      expect(find.text('Pose matched! Ready to capture'), findsNothing);
      expect(find.byType(AnimatedContainer), findsNothing);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('renders ready state badge when pose is aligned and stable', (
      tester,
    ) async {
      final now = DateTime.now();
      final dummyPose = PoseFrame(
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
            likelihood: 0.9,
          ),
        },
        timestamp: now,
      );

      final readyState = PoseGuidanceState(
        isEnabled: true,
        referencePose: dummyPose,
        livePose: dummyPose,
        comparisonResult: const PoseComparisonResult(
          state: PoseSimilarityState.aligned,
          matchPercentage: 94.0,
          primaryCue: 'Great match! Hold pose',
          isStable: true,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            poseGuidanceControllerProvider.overrideWith(
              () => _StubPoseGuidanceController(readyState),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: Stack(children: [PoseGuidanceOverlay()])),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Pose matched! Ready to capture'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.text('94%'), findsOneWidget);
    });

    testWidgets('renders aligning cue when posture adjustment is needed', (
      tester,
    ) async {
      final now = DateTime.now();
      final dummyPose = PoseFrame(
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
            likelihood: 0.9,
          ),
        },
        timestamp: now,
      );

      final aligningState = PoseGuidanceState(
        isEnabled: true,
        referencePose: dummyPose,
        livePose: dummyPose,
        comparisonResult: const PoseComparisonResult(
          state: PoseSimilarityState.aligning,
          matchPercentage: 78.0,
          primaryCue: 'Raise left arm slightly',
          isStable: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            poseGuidanceControllerProvider.overrideWith(
              () => _StubPoseGuidanceController(aligningState),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: Stack(children: [PoseGuidanceOverlay()])),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Raise left arm slightly'), findsOneWidget);
      expect(find.text('78%'), findsOneWidget);
      expect(find.byIcon(Icons.accessibility_new_rounded), findsOneWidget);
    });
  });
}

class _StubPoseGuidanceController extends Notifier<PoseGuidanceState>
    implements PoseGuidanceController {
  _StubPoseGuidanceController(this._initialState);

  final PoseGuidanceState _initialState;

  @override
  PoseGuidanceState build() => _initialState;

  @override
  void toggleEnabled() {}

  @override
  Future<void> loadReferencePhoto(String imagePath) async {}

  @override
  void clearReference() {}

  @override
  void feedPoseFrame(PoseFrame frame) {}
}
