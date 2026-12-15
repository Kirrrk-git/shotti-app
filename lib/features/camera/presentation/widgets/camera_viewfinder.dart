import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/app_button.dart';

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

    // Render CameraPreview filling the entire viewfinder frame edge-to-edge
    return Container(
      color: AppColors.cameraBackground,
      child: ClipRect(
        child: SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              if (size.isEmpty) return const SizedBox.shrink();

              final rawRatio = controller!.value.aspectRatio;
              final isPortrait = size.height >= size.width;

              // Ensure a strictly portrait ratio (< 1.0) when in portrait orientation
              // and a landscape ratio (> 1.0) when in landscape orientation.
              final double targetRatio;
              if (rawRatio <= 0.0) {
                targetRatio = isPortrait ? (9.0 / 16.0) : (16.0 / 9.0);
              } else if (isPortrait) {
                targetRatio = rawRatio > 1.0 ? (1.0 / rawRatio) : rawRatio;
              } else {
                targetRatio = rawRatio < 1.0 ? (1.0 / rawRatio) : rawRatio;
              }

              return FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.center,
                child: SizedBox(
                  width: isPortrait ? 1000 * targetRatio : 1000,
                  height: isPortrait ? 1000 : 1000 / targetRatio,
                  child: CameraPreview(controller!),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
