import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/pose_guidance/data/sample_pose_guidance_service.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_guidance_service.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_matcher_engine.dart';

/// State of the experimental pose guidance module.
class PoseGuidanceState {
  const PoseGuidanceState({
    this.isEnabled = false,
    this.referencePose,
    this.livePose,
    this.comparisonResult = const PoseComparisonResult(
      state: PoseSimilarityState.noPoseDetected,
    ),
    this.stableSince,
  });

  final bool isEnabled;
  final PoseFrame? referencePose;
  final PoseFrame? livePose;
  final PoseComparisonResult comparisonResult;
  final DateTime? stableSince;

  bool get isReady => comparisonResult.isReady;

  PoseGuidanceState copyWith({
    bool? isEnabled,
    PoseFrame? referencePose,
    PoseFrame? livePose,
    PoseComparisonResult? comparisonResult,
    DateTime? stableSince,
    bool clearStableSince = false,
    bool clearReferencePose = false,
  }) {
    return PoseGuidanceState(
      isEnabled: isEnabled ?? this.isEnabled,
      referencePose: clearReferencePose
          ? null
          : (referencePose ?? this.referencePose),
      livePose: livePose ?? this.livePose,
      comparisonResult: comparisonResult ?? this.comparisonResult,
      stableSince: clearStableSince ? null : (stableSince ?? this.stableSince),
    );
  }
}

/// Provider exposing the [PoseGuidanceService].
final poseGuidanceServiceProvider = Provider<PoseGuidanceService>((ref) {
  final service = SamplePoseGuidanceService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Provider exposing the pure algorithmic matcher.
final poseMatcherEngineProvider = Provider<PoseMatcherEngine>((ref) {
  return const PoseMatcherEngine();
});

/// Notifier managing posture guidance overlay, hysteresis, and single actionable cues.
class PoseGuidanceController extends Notifier<PoseGuidanceState> {
  StreamSubscription<PoseFrame?>? _subscription;
  Timer? _liveDriverTimer;

  static const Duration stabilityThreshold = Duration(milliseconds: 1200);

  @override
  PoseGuidanceState build() {
    final service = ref.watch(poseGuidanceServiceProvider);
    _subscription = service.livePoseStream.listen(_onLivePoseReceived);
    ref.onDispose(() {
      _subscription?.cancel();
      _stopLiveDriver();
    });
    return const PoseGuidanceState();
  }

  PoseGuidanceService get _service => ref.read(poseGuidanceServiceProvider);
  PoseMatcherEngine get _engine => ref.read(poseMatcherEngineProvider);

  /// Toggles posture guidance on or off.
  void toggleEnabled() {
    final next = !state.isEnabled;
    state = state.copyWith(
      isEnabled: next,
      comparisonResult: next
          ? state.comparisonResult
          : const PoseComparisonResult(
              state: PoseSimilarityState.noPoseDetected,
            ),
      clearStableSince: !next,
    );
    AppLogger.i('Pose guidance ${next ? "enabled" : "disabled"}');

    if (next) {
      if (state.referencePose != null) {
        _startLiveDriver();
      }
    } else {
      _stopLiveDriver();
    }
  }

  /// Extracts posture from newly loaded reference photo.
  Future<void> loadReferencePhoto(String imagePath) async {
    try {
      final refPose = await _service.extractPoseFromImage(imagePath);
      state = state.copyWith(referencePose: refPose);
      AppLogger.i('Reference pose extracted successfully from $imagePath');
      if (state.isEnabled) {
        _startLiveDriver();
      }
    } catch (e) {
      AppLogger.w('Failed to extract pose from reference photo', error: e);
    }
  }

  /// Clears active reference posture.
  void clearReference() {
    _stopLiveDriver();
    state = state.copyWith(
      clearReferencePose: true,
      comparisonResult: const PoseComparisonResult(
        state: PoseSimilarityState.noPoseDetected,
      ),
      clearStableSince: true,
    );
  }

  void _startLiveDriver() {
    _stopLiveDriver();
    if (!state.isEnabled || state.referencePose == null) return;

    int tick = 0;
    _emitLivePoseFrame(tick);

    _liveDriverTimer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (!state.isEnabled || state.referencePose == null) {
        _stopLiveDriver();
        return;
      }
      tick++;
      _emitLivePoseFrame(tick);
    });
  }

  void _stopLiveDriver() {
    _liveDriverTimer?.cancel();
    _liveDriverTimer = null;
  }

  void _emitLivePoseFrame(int tick) {
    final refPose = state.referencePose;
    if (refPose == null) return;

    // Simulate realistic live tracking with clear interactive feedback:
    // Ticks 0..3: slight deviation in left arm (cue: "Bend left arm slightly", ~84% match)
    // Ticks 4..7: user matches reference pose (~98% match, triggering green "Ready to capture!" after stability)
    final landmarks = Map<LandmarkType, PoseLandmark>.from(refPose.landmarks);
    final phase = tick % 8;
    if (phase < 4) {
      if (landmarks.containsKey(LandmarkType.leftWrist)) {
        final w = landmarks[LandmarkType.leftWrist]!;
        landmarks[LandmarkType.leftWrist] = w.copyWith(
          y: (w.y + 0.08).clamp(0.0, 1.0),
          x: (w.x - 0.04).clamp(0.0, 1.0),
        );
      }
    } else {
      if (landmarks.containsKey(LandmarkType.leftWrist)) {
        final w = landmarks[LandmarkType.leftWrist]!;
        landmarks[LandmarkType.leftWrist] = w.copyWith(
          y: (w.y + 0.01).clamp(0.0, 1.0),
        );
      }
    }

    final frame = PoseFrame(landmarks: landmarks, timestamp: DateTime.now());
    _service.feedPoseSnapshot(frame);
  }

  /// Ingests live pose update from throttled frame stream.
  void _onLivePoseReceived(PoseFrame? frame) {
    if (!state.isEnabled || state.referencePose == null) return;

    if (frame == null) {
      state = state.copyWith(
        livePose: null,
        comparisonResult: PoseComparisonResult.empty(),
        clearStableSince: true,
      );
      return;
    }

    final rawResult = _engine.compare(
      liveFrame: frame,
      referenceFrame: state.referencePose,
    );

    final now = DateTime.now();
    bool isStable = false;
    DateTime? nextStableSince = state.stableSince;

    if (rawResult.state == PoseSimilarityState.aligned) {
      if (nextStableSince == null) {
        nextStableSince = now;
      } else if (now.difference(nextStableSince) >= stabilityThreshold) {
        isStable = true;
      }
    } else {
      nextStableSince = null;
    }

    final stabilizedResult = PoseComparisonResult(
      state: rawResult.state,
      matchPercentage: rawResult.matchPercentage,
      primaryCue: rawResult.primaryCue,
      deviations: rawResult.deviations,
      isStable: isStable,
    );

    state = state.copyWith(
      livePose: frame,
      comparisonResult: stabilizedResult,
      stableSince: nextStableSince,
      clearStableSince: nextStableSince == null,
    );
  }

  /// Directly feeds a test/mock frame.
  void feedPoseFrame(PoseFrame frame) {
    _service.feedPoseSnapshot(frame);
  }
}

/// Provider for [PoseGuidanceController].
final poseGuidanceControllerProvider =
    NotifierProvider<PoseGuidanceController, PoseGuidanceState>(
      PoseGuidanceController.new,
    );
