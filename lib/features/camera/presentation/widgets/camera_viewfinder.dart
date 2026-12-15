import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/app_button.dart';

/// Resolves the camera preview aspect ratio for the controller's active
/// orientation. Mirrors the orientation logic inside [CameraPreview] so the
/// preview is never forced into a conflicting aspect box when the viewfinder
/// frame adapts to a reference image of the opposite orientation.
@visibleForTesting
double resolveCameraPreviewAspectRatio(CameraValue value) {
  final previewSize = value.previewSize;
  final double rawRatio = previewSize != null && previewSize.height > 0
      ? value.aspectRatio
      : 0.0;
  final DeviceOrientation orientation = value.isRecordingVideo
      ? (value.recordingOrientation ?? value.deviceOrientation)
      : (value.previewPauseOrientation ??
            value.lockedCaptureOrientation ??
            value.deviceOrientation);
  final bool isLandscape =
      orientation == DeviceOrientation.landscapeLeft ||
      orientation == DeviceOrientation.landscapeRight;

  if (rawRatio <= 0.0) {
    return isLandscape ? 16.0 / 9.0 : 9.0 / 16.0;
  }
  if (isLandscape) {
    return rawRatio < 1.0 ? 1.0 / rawRatio : rawRatio;
  }
  return rawRatio > 1.0 ? 1.0 / rawRatio : rawRatio;
}

/// Renders the live hardware camera preview within the dark viewfinder canvas.
class CameraViewfinder extends StatelessWidget {
  const CameraViewfinder({
    super.key,
    required this.controller,
    required this.isInitialized,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
  });

  final CameraController? controller;
  final bool isInitialized;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        color: AppColors.cameraBackground,
        padding: const EdgeInsets.all(16),
        child: const Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                SizedBox(height: 16),
                Text(
                  'Starting camera...',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final activeController = controller;
    if (errorMessage != null ||
        !isInitialized ||
        activeController == null ||
        !activeController.value.isInitialized ||
        activeController.value.previewSize == null) {
      return Container(
        color: AppColors.cameraBackground,
        padding: const EdgeInsets.all(16),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.videocam_off_outlined,
                  size: 48,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  errorMessage ?? 'Camera preview unavailable.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                if (errorMessage != null &&
                    errorMessage!.toLowerCase().contains('permission')) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'If blocked earlier, allow Camera access for Shotti in your device Settings.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
                if (onRetry != null) ...[
                  const SizedBox(height: 20),
                  AppButton(
                    label: 'Retry camera',
                    variant: AppButtonVariant.secondary,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // Render CameraPreview filling the viewfinder frame edge-to-edge. The
    // inner box keeps the preview's true orientation ratio so it only scales
    // and crops uniformly when the frame adapts to a reference image.
    return ValueListenableBuilder<CameraValue>(
      valueListenable: activeController,
      builder: (context, value, _) {
        if (!value.isInitialized || value.previewSize == null) {
          return Container(color: AppColors.cameraBackground);
        }
        final previewRatio = resolveCameraPreviewAspectRatio(value);
        return Container(
          color: AppColors.cameraBackground,
          child: ClipRect(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.center,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: 1000.0 * previewRatio,
                  height: 1000.0,
                  child: CameraPreview(activeController),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
