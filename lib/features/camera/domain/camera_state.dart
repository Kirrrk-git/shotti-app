import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Supported viewfinder framing aspect ratios.
enum CameraAspectRatio {
  full(label: 'Full', portraitAspectRatio: null),
  matchRef(label: 'Auto', portraitAspectRatio: null),
  ratio3x4(label: '3:4', portraitAspectRatio: 3.0 / 4.0),
  ratio4x5(label: '4:5', portraitAspectRatio: 4.0 / 5.0),
  ratio9x16(label: '9:16', portraitAspectRatio: 9.0 / 16.0),
  ratio1x1(label: '1:1', portraitAspectRatio: 1.0);

  const CameraAspectRatio({
    required this.label,
    required this.portraitAspectRatio,
  });

  final String label;
  final double? portraitAspectRatio;

  /// Resolves the framing ratio for the active device orientation. Landscape
  /// mirrors portrait presets (3:4 -> 4:3, 4:5 -> 5:4, 9:16 -> 16:9) while
  /// square stays unchanged. `Full` and `Auto` stay unconstrained here.
  double? aspectRatioForOrientation({required bool isLandscape}) {
    final portrait = portraitAspectRatio;
    if (portrait == null || !isLandscape) return portrait;
    return (portrait - 1.0).abs() < 0.001 ? 1.0 : 1.0 / portrait;
  }
}

/// Resolved viewfinder frame dimensions and reference overlay fit size.
@immutable
class ViewfinderFrameGeometry {
  const ViewfinderFrameGeometry({
    required this.frameSize,
    required this.overlayFitSize,
    required this.isReferenceZoomedToWidth,
  });

  final Size frameSize;
  final Size overlayFitSize;
  final bool isReferenceZoomedToWidth;

  double get frameAspectRatio =>
      frameSize.height > 0 ? frameSize.width / frameSize.height : 1.0;

  static const double maxAutoLandscapeAspect = 2.2;

  /// Resolves the viewfinder frame and reference overlay sizes for [availableSize].
  ///
  /// In [CameraAspectRatio.matchRef] (Auto) mode:
  /// - Narrow/tall references (`refAspect < availableAspect`) keep the full-width
  ///   viewfinder so it never collapses horizontally into a thin strip; the
  ///   reference overlay is zoomed to fill width and centered vertically.
  /// - Wider/shorter references (`refAspect >= availableAspect`) adapt the
  ///   viewfinder height to match the reference cleanly (clamping extreme
  ///   panoramas at [maxAutoLandscapeAspect]) so edges align without awkward gaps.
  static ViewfinderFrameGeometry resolve({
    required Size availableSize,
    required CameraAspectRatio aspectRatio,
    double? referenceAspectRatio,
    double? manualTargetRatio,
    bool isLandscape = false,
  }) {
    final maxW = availableSize.width;
    final maxH = availableSize.height;
    if (maxW <= 0 || maxH <= 0) {
      return const ViewfinderFrameGeometry(
        frameSize: Size.zero,
        overlayFitSize: Size.zero,
        isReferenceZoomedToWidth: false,
      );
    }

    final maxAspect = maxW / maxH;
    final hasRefRatio =
        referenceAspectRatio != null && referenceAspectRatio > 0;

    if (aspectRatio == CameraAspectRatio.matchRef && hasRefRatio) {
      if (isLandscape) {
        // Landscape Auto matches the reference's true orientation ratio so a
        // portrait or wide reference keeps its full composition in frame.
        final effectiveRatio = referenceAspectRatio
            .clamp(0.4, maxAutoLandscapeAspect)
            .toDouble();
        final double frameW;
        final double frameH;
        if (effectiveRatio >= maxAspect) {
          frameW = maxW;
          frameH = maxW / effectiveRatio;
        } else {
          frameH = maxH;
          frameW = maxH * effectiveRatio;
        }
        double overlayW = frameW;
        double overlayH = frameH;
        final frameAspect = frameH > 0 ? frameW / frameH : referenceAspectRatio;
        if (frameAspect > referenceAspectRatio) {
          overlayH = frameH;
          overlayW = frameH * referenceAspectRatio;
        } else {
          overlayW = frameW;
          overlayH = frameW / referenceAspectRatio;
        }
        return ViewfinderFrameGeometry(
          frameSize: Size(frameW, frameH),
          overlayFitSize: Size(overlayW, overlayH),
          isReferenceZoomedToWidth: false,
        );
      }

      if (referenceAspectRatio < maxAspect) {
        return ViewfinderFrameGeometry(
          frameSize: Size(maxW, maxH),
          overlayFitSize: Size(maxW, maxW / referenceAspectRatio),
          isReferenceZoomedToWidth: true,
        );
      }

      final effectiveRatio = referenceAspectRatio
          .clamp(maxAspect, maxAutoLandscapeAspect)
          .toDouble();
      final frameW = maxW;
      final frameH = maxW / effectiveRatio;
      final overlayW = referenceAspectRatio <= maxAutoLandscapeAspect
          ? frameW
          : frameH * referenceAspectRatio;

      return ViewfinderFrameGeometry(
        frameSize: Size(frameW, frameH),
        overlayFitSize: Size(overlayW, frameH),
        isReferenceZoomedToWidth: false,
      );
    }

    final targetRatio =
        manualTargetRatio ??
        aspectRatio.aspectRatioForOrientation(isLandscape: isLandscape);
    double frameW = maxW;
    double frameH = maxH;
    if (targetRatio != null && targetRatio > 0) {
      if (maxAspect > targetRatio) {
        frameH = maxH;
        frameW = maxH * targetRatio;
      } else {
        frameW = maxW;
        frameH = maxW / targetRatio;
      }
    }

    double overlayW = frameW;
    double overlayH = frameH;
    if (hasRefRatio) {
      final frameAspect = frameH > 0 ? frameW / frameH : referenceAspectRatio;
      if (frameAspect > referenceAspectRatio) {
        overlayH = frameH;
        overlayW = frameH * referenceAspectRatio;
      } else {
        overlayW = frameW;
        overlayH = frameW / referenceAspectRatio;
      }
    }

    return ViewfinderFrameGeometry(
      frameSize: Size(frameW, frameH),
      overlayFitSize: Size(overlayW, overlayH),
      isReferenceZoomedToWidth: false,
    );
  }
}

/// Overall state of the camera viewfinder session.
@immutable
class CameraState {
  const CameraState({
    this.isInitialized = false,
    this.isLoading = false,
    this.isCapturing = false,
    this.availableCameras = const [],
    this.selectedCameraIndex = 0,
    this.referenceImage,
    this.overlayTransform = OverlayTransform.initial,
    this.selectedFilter = PhotoFilterPreset.original,
    this.aspectRatio = CameraAspectRatio.full,
    this.isGridEnabled = false,
    this.isFlashOn = false,
    this.timerSeconds = 0,
    this.zoomLevel = 1.0,
    this.minZoomLevel = 1.0,
    this.maxZoomLevel = 4.0,
    this.exposureNormalized = 0.0,
    this.minExposureOffset = -2.0,
    this.maxExposureOffset = 2.0,
    this.isExposureLocked = false,
    this.lastCapturedPath,
    this.recentGalleryPath,
    this.errorMessage,
  });

  /// True when the camera hardware controller is initialized and streaming preview.
  final bool isInitialized;

  /// True when a camera switch or initialization is in progress.
  final bool isLoading;

  /// True when shutter is actively capturing and writing bytes (prevents duplicate shutter taps).
  final bool isCapturing;

  /// List of camera descriptions detected on the device.
  final List<CameraDescription> availableCameras;

  /// Currently active camera index.
  final int selectedCameraIndex;

  /// Selected inspiration reference image, if any.
  final ReferenceImage? referenceImage;

  /// Transform properties for the ghost overlay.
  final OverlayTransform overlayTransform;

  /// Live color-grading filter preset applied to viewfinder preview and passed to review.
  final PhotoFilterPreset selectedFilter;

  /// Framing guide aspect ratio (`Full`, `16:9`, `4:3`, `1:1`).
  final CameraAspectRatio aspectRatio;

  /// Whether rule-of-thirds grid is displayed over the viewfinder.
  final bool isGridEnabled;

  /// True when the camera flash / torch is turned on.
  final bool isFlashOn;

  /// Self-timer delay in seconds before capture (0, 3, or 10).
  final int timerSeconds;

  /// Active optical/digital zoom factor (1.0 = standard wide).
  final double zoomLevel;

  /// Hardware minimum supported zoom factor.
  final double minZoomLevel;

  /// Hardware maximum supported zoom factor.
  final double maxZoomLevel;

  /// Normalized brightness / exposure tweak (-1.0 = darkest, 0.0 = neutral, +1.0 = brightest).
  final double exposureNormalized;

  /// Hardware minimum exposure compensation EV.
  final double minExposureOffset;

  /// Hardware maximum exposure compensation EV.
  final double maxExposureOffset;

  /// Whether auto-exposure / brightness level is locked by the user.
  final bool isExposureLocked;

  /// File path of the most recently captured image.
  final String? lastCapturedPath;

  /// Most recent local gallery/capture photo path for the camera gallery thumbnail.
  final String? recentGalleryPath;

  /// Human-readable error message, if a failure occurred.
  final String? errorMessage;

  /// The currently selected camera description, or null if unavailable.
  CameraDescription? get currentCamera =>
      availableCameras.isNotEmpty &&
          selectedCameraIndex < availableCameras.length
      ? availableCameras[selectedCameraIndex]
      : null;

  /// Whether a reference image has been loaded.
  bool get hasReference => referenceImage != null;

  /// Portrait viewfinder aspect ratio, resolving [CameraAspectRatio.matchRef]
  /// dynamically from [referenceImage] when available.
  double? get resolvedPortraitAspectRatio {
    return resolvedAspectRatio(isLandscape: false);
  }

  /// Viewfinder aspect ratio for the active orientation. Landscape mirrors
  /// fixed presets while Auto keeps the reference's true orientation ratio.
  double? resolvedAspectRatio({required bool isLandscape}) {
    if (aspectRatio == CameraAspectRatio.matchRef) {
      final ref = referenceImage;
      if (ref == null || ref.aspectRatio <= 0) {
        return null;
      }
      return ref.aspectRatio.clamp(0.35, 2.2).toDouble();
    }
    return aspectRatio.aspectRatioForOrientation(isLandscape: isLandscape);
  }

  CameraState copyWith({
    bool? isInitialized,
    bool? isLoading,
    bool? isCapturing,
    List<CameraDescription>? availableCameras,
    int? selectedCameraIndex,
    ReferenceImage? referenceImage,
    bool clearReference = false,
    OverlayTransform? overlayTransform,
    PhotoFilterPreset? selectedFilter,
    CameraAspectRatio? aspectRatio,
    bool? isGridEnabled,
    bool? isFlashOn,
    int? timerSeconds,
    double? zoomLevel,
    double? minZoomLevel,
    double? maxZoomLevel,
    double? exposureNormalized,
    double? minExposureOffset,
    double? maxExposureOffset,
    bool? isExposureLocked,
    String? lastCapturedPath,
    bool clearLastCapturedPath = false,
    String? recentGalleryPath,
    bool clearRecentGalleryPath = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CameraState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      isCapturing: isCapturing ?? this.isCapturing,
      availableCameras: availableCameras ?? this.availableCameras,
      selectedCameraIndex: selectedCameraIndex ?? this.selectedCameraIndex,
      referenceImage: clearReference
          ? null
          : (referenceImage ?? this.referenceImage),
      overlayTransform: overlayTransform ?? this.overlayTransform,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      isGridEnabled: isGridEnabled ?? this.isGridEnabled,
      isFlashOn: isFlashOn ?? this.isFlashOn,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      minZoomLevel: minZoomLevel ?? this.minZoomLevel,
      maxZoomLevel: maxZoomLevel ?? this.maxZoomLevel,
      exposureNormalized: exposureNormalized ?? this.exposureNormalized,
      minExposureOffset: minExposureOffset ?? this.minExposureOffset,
      maxExposureOffset: maxExposureOffset ?? this.maxExposureOffset,
      isExposureLocked: isExposureLocked ?? this.isExposureLocked,
      lastCapturedPath: clearLastCapturedPath
          ? null
          : (lastCapturedPath ?? this.lastCapturedPath),
      recentGalleryPath: clearRecentGalleryPath
          ? null
          : (recentGalleryPath ?? this.recentGalleryPath),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
