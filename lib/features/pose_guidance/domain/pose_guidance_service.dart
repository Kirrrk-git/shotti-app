import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// Contract for on-device pose estimation service.
abstract class PoseGuidanceService {
  /// Extracts posture landmarks from a static reference image (offline on-device).
  Future<PoseFrame?> extractPoseFromImage(String imagePath);

  /// Stream of real-time poses extracted from throttled camera frames.
  Stream<PoseFrame?> get livePoseStream;

  /// Submits a simulated or captured frame for asynchronous analysis.
  void feedPoseSnapshot(PoseFrame frame);

  /// Disposes background isolates, streaming controllers, and native models.
  void dispose();
}
