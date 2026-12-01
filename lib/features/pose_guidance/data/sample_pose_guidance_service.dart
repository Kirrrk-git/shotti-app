import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart'
    as ml;
import 'package:path_provider/path_provider.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_guidance_service.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// On-device pose estimation service utilizing Google ML Kit Pose Detection.
///
/// Features:
/// - Automatically detects 33 3D body keypoints on real humans in reference photos.
/// - Gracefully falls back if no human pose is present (e.g., 2D character art, objects).
class SamplePoseGuidanceService implements PoseGuidanceService {
  SamplePoseGuidanceService() {
    _streamController = StreamController<PoseFrame?>.broadcast();
  }

  late final StreamController<PoseFrame?> _streamController;
  ml.PoseDetector? _detector;

  ml.PoseDetector _getDetector() {
    return _detector ??= ml.PoseDetector(
      options: ml.PoseDetectorOptions(
        model: ml.PoseDetectionModel.accurate,
        mode: ml.PoseDetectionMode.single,
      ),
    );
  }

  @override
  Stream<PoseFrame?> get livePoseStream => _streamController.stream;

  @override
  Future<PoseFrame?> extractPoseFromImage(String imagePath) async {
    // Only attempt native ML Kit on supported mobile platforms
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        if (imagePath.isEmpty) return null;

        String targetPath = imagePath;
        final file = File(imagePath);
        if (!await file.exists()) {
          try {
            final byteData = await rootBundle.load(imagePath);
            final tempDir = await getTemporaryDirectory();
            final tempFile = File(
              '${tempDir.path}/mlkit_temp_${DateTime.now().millisecondsSinceEpoch}.jpg',
            );
            await tempFile.writeAsBytes(
              byteData.buffer.asUint8List(
                byteData.offsetInBytes,
                byteData.lengthInBytes,
              ),
              flush: true,
            );
            targetPath = tempFile.path;
          } catch (_) {
            return null;
          }
        }

        // Accurately probe reference image dimensions for sub-pixel landmark normalization
        double imageWidth = 1080.0;
        double imageHeight = 1920.0;
        try {
          final bytes = await File(targetPath).readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          imageWidth = frame.image.width.toDouble();
          imageHeight = frame.image.height.toDouble();
          frame.image.dispose();
          codec.dispose();
        } catch (_) {
          // Keep defaults if codec probe fails
        }

        final inputImage = ml.InputImage.fromFilePath(targetPath);
        final poses = await _getDetector().processImage(inputImage);

        if (poses.isNotEmpty) {
          final pose = poses.first;
          final landmarks = <LandmarkType, PoseLandmark>{};

          // Helper to extract and normalize landmarks using true image dimensions
          void mapLandmark(LandmarkType type, ml.PoseLandmarkType mlType) {
            final lm = pose.landmarks[mlType];
            if (lm != null && lm.likelihood >= 0.15) {
              landmarks[type] = PoseLandmark(
                type: type,
                x: (lm.x / imageWidth).clamp(0.0, 1.0),
                y: (lm.y / imageHeight).clamp(0.0, 1.0),
                z: lm.z,
                likelihood: lm.likelihood,
              );
            }
          }

          // Full 33-point BlazePose mapping:
          // 1. Face & Head
          mapLandmark(LandmarkType.nose, ml.PoseLandmarkType.nose);
          mapLandmark(
            LandmarkType.leftEyeInner,
            ml.PoseLandmarkType.leftEyeInner,
          );
          mapLandmark(LandmarkType.leftEye, ml.PoseLandmarkType.leftEye);
          mapLandmark(
            LandmarkType.leftEyeOuter,
            ml.PoseLandmarkType.leftEyeOuter,
          );
          mapLandmark(
            LandmarkType.rightEyeInner,
            ml.PoseLandmarkType.rightEyeInner,
          );
          mapLandmark(LandmarkType.rightEye, ml.PoseLandmarkType.rightEye);
          mapLandmark(
            LandmarkType.rightEyeOuter,
            ml.PoseLandmarkType.rightEyeOuter,
          );
          mapLandmark(LandmarkType.leftEar, ml.PoseLandmarkType.leftEar);
          mapLandmark(LandmarkType.rightEar, ml.PoseLandmarkType.rightEar);
          mapLandmark(LandmarkType.leftMouth, ml.PoseLandmarkType.leftMouth);
          mapLandmark(LandmarkType.rightMouth, ml.PoseLandmarkType.rightMouth);

          // 2. Upper Body & Arms
          mapLandmark(
            LandmarkType.leftShoulder,
            ml.PoseLandmarkType.leftShoulder,
          );
          mapLandmark(
            LandmarkType.rightShoulder,
            ml.PoseLandmarkType.rightShoulder,
          );
          mapLandmark(LandmarkType.leftElbow, ml.PoseLandmarkType.leftElbow);
          mapLandmark(LandmarkType.rightElbow, ml.PoseLandmarkType.rightElbow);
          mapLandmark(LandmarkType.leftWrist, ml.PoseLandmarkType.leftWrist);
          mapLandmark(LandmarkType.rightWrist, ml.PoseLandmarkType.rightWrist);
          mapLandmark(LandmarkType.leftPinky, ml.PoseLandmarkType.leftPinky);
          mapLandmark(LandmarkType.rightPinky, ml.PoseLandmarkType.rightPinky);
          mapLandmark(LandmarkType.leftIndex, ml.PoseLandmarkType.leftIndex);
          mapLandmark(LandmarkType.rightIndex, ml.PoseLandmarkType.rightIndex);
          mapLandmark(LandmarkType.leftThumb, ml.PoseLandmarkType.leftThumb);
          mapLandmark(LandmarkType.rightThumb, ml.PoseLandmarkType.rightThumb);

          // 3. Torso, Hips & Legs
          mapLandmark(LandmarkType.leftHip, ml.PoseLandmarkType.leftHip);
          mapLandmark(LandmarkType.rightHip, ml.PoseLandmarkType.rightHip);
          mapLandmark(LandmarkType.leftKnee, ml.PoseLandmarkType.leftKnee);
          mapLandmark(LandmarkType.rightKnee, ml.PoseLandmarkType.rightKnee);
          mapLandmark(LandmarkType.leftAnkle, ml.PoseLandmarkType.leftAnkle);
          mapLandmark(LandmarkType.rightAnkle, ml.PoseLandmarkType.rightAnkle);
          mapLandmark(LandmarkType.leftHeel, ml.PoseLandmarkType.leftHeel);
          mapLandmark(LandmarkType.rightHeel, ml.PoseLandmarkType.rightHeel);
          mapLandmark(
            LandmarkType.leftFootIndex,
            ml.PoseLandmarkType.leftFootIndex,
          );
          mapLandmark(
            LandmarkType.rightFootIndex,
            ml.PoseLandmarkType.rightFootIndex,
          );

          if (landmarks.isNotEmpty) {
            AppLogger.i(
              'ML Kit extracted ${landmarks.length} pose landmarks from $imagePath',
            );
            return PoseFrame(landmarks: landmarks, timestamp: DateTime.now());
          }
        }
      } catch (error) {
        AppLogger.w('ML Kit pose extraction fallback: $error');
      }
    }

    // Fallback: If 2D character, non-human, or running on desktop/test harness
    return null;
  }

  @override
  void feedPoseSnapshot(PoseFrame frame) {
    if (!_streamController.isClosed) {
      _streamController.add(frame);
    }
  }

  @override
  void dispose() {
    _detector?.close();
    _streamController.close();
  }
}
