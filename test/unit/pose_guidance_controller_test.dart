import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_guidance_service.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_matcher_engine.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';

class FakePoseGuidanceService implements PoseGuidanceService {
  final _streamController = StreamController<PoseFrame?>.broadcast();

  @override
  Stream<PoseFrame?> get livePoseStream => _streamController.stream;

  @override
  Future<PoseFrame?> extractPoseFromImage(String imagePath) async {
    return PoseFrame(
      landmarks: {
        LandmarkType.nose: const PoseLandmark(
          type: LandmarkType.nose,
          x: 0.5,
          y: 0.2,
          likelihood: 0.99,
        ),
        LandmarkType.leftShoulder: const PoseLandmark(
          type: LandmarkType.leftShoulder,
          x: 0.4,
          y: 0.35,
          likelihood: 0.95,
        ),
        LandmarkType.rightShoulder: const PoseLandmark(
          type: LandmarkType.rightShoulder,
          x: 0.6,
          y: 0.35,
          likelihood: 0.95,
        ),
        LandmarkType.leftElbow: const PoseLandmark(
          type: LandmarkType.leftElbow,
          x: 0.35,
          y: 0.5,
          likelihood: 0.95,
        ),
        LandmarkType.rightElbow: const PoseLandmark(
          type: LandmarkType.rightElbow,
          x: 0.65,
          y: 0.5,
          likelihood: 0.95,
        ),
        LandmarkType.leftWrist: const PoseLandmark(
          type: LandmarkType.leftWrist,
          x: 0.3,
          y: 0.65,
          likelihood: 0.95,
        ),
        LandmarkType.rightWrist: const PoseLandmark(
          type: LandmarkType.rightWrist,
          x: 0.7,
          y: 0.65,
          likelihood: 0.95,
        ),
        LandmarkType.leftHip: const PoseLandmark(
          type: LandmarkType.leftHip,
          x: 0.42,
          y: 0.65,
          likelihood: 0.9,
        ),
        LandmarkType.rightHip: const PoseLandmark(
          type: LandmarkType.rightHip,
          x: 0.58,
          y: 0.65,
          likelihood: 0.9,
        ),
      },
      timestamp: DateTime.now(),
    );
  }

  @override
  void feedPoseSnapshot(PoseFrame frame) {
    if (!_streamController.isClosed) {
      _streamController.add(frame);
    }
  }

  @override
  void dispose() {
    _streamController.close();
  }
}

void main() {
  group('PoseGuidanceController Unit Tests', () {
    late FakePoseGuidanceService service;
    late ProviderContainer container;

    setUp(() {
      service = FakePoseGuidanceService();
      container = ProviderContainer(
        overrides: [
          poseGuidanceServiceProvider.overrideWithValue(service),
          poseMatcherEngineProvider.overrideWithValue(
            const PoseMatcherEngine(),
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      service.dispose();
    });

    test('initial state has pose guidance disabled', () {
      final state = container.read(poseGuidanceControllerProvider);
      expect(state.isEnabled, isFalse);
      expect(state.referencePose, isNull);
      expect(state.comparisonResult.state, PoseSimilarityState.noPoseDetected);
    });

    test('toggleEnabled flips guidance activation', () {
      final controller = container.read(
        poseGuidanceControllerProvider.notifier,
      );

      controller.toggleEnabled();
      expect(container.read(poseGuidanceControllerProvider).isEnabled, isTrue);

      controller.toggleEnabled();
      expect(container.read(poseGuidanceControllerProvider).isEnabled, isFalse);
    });

    test('loadReferencePhoto extracts posture landmarks', () async {
      final controller = container.read(
        poseGuidanceControllerProvider.notifier,
      );

      await controller.loadReferencePhoto(
        'assets/sample_photos/sample_ref.jpg',
      );

      final state = container.read(poseGuidanceControllerProvider);
      expect(state.referencePose, isNotNull);
      expect(
        state.referencePose!.landmarks.containsKey(LandmarkType.leftShoulder),
        isTrue,
      );
    });

    test('feedPoseFrame compares against reference when enabled', () async {
      final controller = container.read(
        poseGuidanceControllerProvider.notifier,
      );
      controller.toggleEnabled();
      await controller.loadReferencePhoto('assets/sample.jpg');

      final refPose = container
          .read(poseGuidanceControllerProvider)
          .referencePose!;
      controller.feedPoseFrame(refPose);

      // Give stream event time to deliver
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = container.read(poseGuidanceControllerProvider);
      expect(state.livePose, isNotNull);
      expect(state.comparisonResult.state, PoseSimilarityState.aligned);
    });

    test('clearReference resets reference pose and results', () async {
      final controller = container.read(
        poseGuidanceControllerProvider.notifier,
      );
      controller.toggleEnabled();
      await controller.loadReferencePhoto('assets/sample.jpg');

      controller.clearReference();

      final state = container.read(poseGuidanceControllerProvider);
      expect(state.referencePose, isNull);
      expect(state.comparisonResult.state, PoseSimilarityState.noPoseDetected);
    });
  });
}
