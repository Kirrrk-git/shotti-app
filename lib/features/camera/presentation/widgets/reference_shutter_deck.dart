import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';

/// Purpose-built bottom shutter deck for Reference -> Recreation shooting:
/// - Left: Reference Guide Slot (opens In-Camera Reference Tray)
/// - Center: Tactile Shutter Button (accented when guide is active)
/// - Right: Most Recent Gallery / Capture Thumbnail (opens ReviewScreen)
class ReferenceShutterDeck extends StatelessWidget {
  const ReferenceShutterDeck({
    super.key,
    required this.reference,
    required this.lastTakePath,
    required this.isInitialized,
    required this.isCapturing,
    required this.countdownRemaining,
    required this.hasActiveGuide,
    required this.onOpenReferenceTray,
    required this.onCapturePressed,
    required this.onOpenLastTake,
  });

  final ReferenceImage? reference;
  final String? lastTakePath;
  final bool isInitialized;
  final bool isCapturing;
  final int? countdownRemaining;
  final bool hasActiveGuide;
  final VoidCallback onOpenReferenceTray;
  final VoidCallback onCapturePressed;
  final VoidCallback? onOpenLastTake;

  @override
  Widget build(BuildContext context) {
    final bool canCapture = isInitialized && !isCapturing;
    final bool hasLastTake = lastTakePath != null && lastTakePath!.isNotEmpty;

    final Color ringColor = hasActiveGuide
        ? AppColors.clayHighlight
        : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 82,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Reference Guide Slot
            Semantics(
              button: true,
              label: reference != null
                  ? 'Change active reference guide (${reference!.title ?? 'Guide'})'
                  : 'Choose a reference photo to guide framing',
              child: Tooltip(
                message: reference != null
                    ? 'Switch reference guide'
                    : 'Choose reference guide',
                child: SpringPressable(
                  key: const Key('camera_reference_slot_button'),
                  pressedScale: 0.94,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onOpenReferenceTray();
                  },
                  child: SizedBox(
                    width: 60,
                    height: 64,
                    child: Center(
                      child: _ReferenceSlotCard(reference: reference),
                    ),
                  ),
                ),
              ),
            ),

            // Center: Tactile Shutter Button
            Semantics(
              button: true,
              enabled: canCapture || countdownRemaining != null,
              label: countdownRemaining != null
                  ? 'Cancel timer countdown'
                  : (isCapturing ? 'Capturing photo' : 'Take photo'),
              child: SpringPressable(
                key: const Key('camera_shutter_button'),
                pressedScale: 0.92,
                onTap: (canCapture || countdownRemaining != null)
                    ? onCapturePressed
                    : null,
                child: AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.state),
                  width: 74,
                  height: 74,
                  padding: const EdgeInsets.all(4.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ringColor.withValues(
                        alpha: canCapture || countdownRemaining != null
                            ? 0.95
                            : 0.4,
                      ),
                      width: 3.5,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: canCapture || countdownRemaining != null
                          ? Colors.white
                          : Colors.white38,
                    ),
                    child: Center(
                      child: isCapturing
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.cameraBackground,
                              ),
                            )
                          : countdownRemaining != null
                          ? const Icon(
                              Icons.stop_rounded,
                              color: AppColors.primary,
                              size: 30,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),

            // Right: Most Recent Gallery / Capture Thumbnail
            Semantics(
              button: true,
              enabled: hasLastTake && onOpenLastTake != null,
              label: hasLastTake
                  ? 'Open recent photo in review'
                  : 'No recent photo yet',
              child: Tooltip(
                message: hasLastTake ? 'Review recent photo' : 'No photos yet',
                child: SpringPressable(
                  key: const Key('camera_last_take_button'),
                  pressedScale: 0.94,
                  onTap: hasLastTake ? onOpenLastTake : null,
                  child: SizedBox(
                    width: 60,
                    height: 64,
                    child: Center(
                      child: _LastTakeCard(lastTakePath: lastTakePath),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferenceSlotCard extends StatelessWidget {
  const _ReferenceSlotCard({required this.reference});

  final ReferenceImage? reference;

  Widget _buildImage(ReferenceImage ref) {
    if (ref.isAsset && ref.filePath.isEmpty) {
      return Image.asset(
        ref.assetPath!,
        fit: BoxFit.cover,
        cacheWidth: 160,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.layers_outlined, color: Colors.white70, size: 20),
      );
    }
    return Image.file(
      File(ref.filePath),
      fit: BoxFit.cover,
      cacheWidth: 160,
      errorBuilder: (_, _, _) => ref.isAsset
          ? Image.asset(ref.assetPath!, fit: BoxFit.cover, cacheWidth: 160)
          : const Icon(Icons.layers_outlined, color: Colors.white70, size: 20),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRef = reference != null;
    return Container(
      width: 52,
      height: 58,
      decoration: BoxDecoration(
        color: hasRef
            ? AppColors.cameraSurfaceElevated
            : AppColors.clayHighlight.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasRef
              ? AppColors.clayHighlight
              : AppColors.clayHighlight.withValues(alpha: 0.55),
          width: hasRef ? 1.8 : 1.1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasRef
          ? _buildImage(reference!)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.layers_outlined, color: AppColors.blush, size: 20),
                const SizedBox(height: 2),
                const Text(
                  'Guide',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
    );
  }
}

class _LastTakeCard extends StatelessWidget {
  const _LastTakeCard({required this.lastTakePath});

  final String? lastTakePath;

  @override
  Widget build(BuildContext context) {
    final String? path = lastTakePath;
    final bool hasTake = path != null && path.isNotEmpty;

    return Container(
      width: 52,
      height: 58,
      decoration: BoxDecoration(
        color: hasTake
            ? AppColors.cameraSurfaceElevated
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasTake
              ? Colors.white.withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.24),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: !hasTake
          ? Center(
              child: Icon(
                Icons.photo_library_outlined,
                color: Colors.white.withValues(alpha: 0.65),
                size: 20,
              ),
            )
          : path.startsWith('assets/')
          ? Image.asset(
              path,
              fit: BoxFit.cover,
              cacheWidth: 160,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white.withValues(alpha: 0.65),
                  size: 20,
                ),
              ),
            )
          : Image.file(
              File(path),
              fit: BoxFit.cover,
              cacheWidth: 160,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white.withValues(alpha: 0.65),
                  size: 20,
                ),
              ),
            ),
    );
  }
}
