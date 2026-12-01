import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Supported viewfinder framing aspect ratios.
enum CameraAspectRatio {
  full(label: 'Full', portraitAspectRatio: null),
  ratio16x9(label: '16:9', portraitAspectRatio: 9.0 / 16.0),
  ratio4x3(label: '4:3', portraitAspectRatio: 3.0 / 4.0),
  ratio1x1(label: '1:1', portraitAspectRatio: 1.0);

  const CameraAspectRatio({
    required this.label,
    required this.portraitAspectRatio,
  });

  final String label;
  final double? portraitAspectRatio;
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
    this.isLevelerEnabled = true,
    this.isFlashOn = false,
    this.timerSeconds = 0,
    this.deviceRollAngle = 0.0,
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

  /// Whether accelerometer horizon level indicator is displayed.
  final bool isLevelerEnabled;

  /// True when the camera flash / torch is turned on.
  final bool isFlashOn;

  /// Self-timer delay in seconds before capture (0, 3, or 10).
  final int timerSeconds;

  /// Current device roll angle in degrees (-90 to +90).
  final double deviceRollAngle;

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

  /// Whether device is approximately level (within 1.5 degrees of level horizon).
  bool get isLevel => deviceRollAngle.abs() <= 1.5;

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
    bool? isLevelerEnabled,
    bool? isFlashOn,
    int? timerSeconds,
    double? deviceRollAngle,
    double? zoomLevel,
    double? minZoomLevel,
    double? maxZoomLevel,
    double? exposureNormalized,
    double? minExposureOffset,
    double? maxExposureOffset,
    bool? isExposureLocked,
    String? lastCapturedPath,
    String? recentGalleryPath,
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
      isLevelerEnabled: isLevelerEnabled ?? this.isLevelerEnabled,
      isFlashOn: isFlashOn ?? this.isFlashOn,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      deviceRollAngle: deviceRollAngle ?? this.deviceRollAngle,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      minZoomLevel: minZoomLevel ?? this.minZoomLevel,
      maxZoomLevel: maxZoomLevel ?? this.maxZoomLevel,
      exposureNormalized: exposureNormalized ?? this.exposureNormalized,
      minExposureOffset: minExposureOffset ?? this.minExposureOffset,
      maxExposureOffset: maxExposureOffset ?? this.maxExposureOffset,
      isExposureLocked: isExposureLocked ?? this.isExposureLocked,
      lastCapturedPath: lastCapturedPath ?? this.lastCapturedPath,
      recentGalleryPath: recentGalleryPath ?? this.recentGalleryPath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
