import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/media_saver_service.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Dependency injection providers for camera layer.
final cameraServiceProvider = Provider<BaseCameraService>((ref) {
  final service = CameraService();
  ref.onDispose(() => service.dispose());
  return service;
});

final mediaSaverServiceProvider = Provider<BaseMediaSaverService>((ref) {
  return MediaSaverService();
});

final sampleReferenceServiceProvider = Provider<BaseSampleReferenceService>((
  ref,
) {
  return const SampleReferenceService();
});

final cameraControllerProvider =
    StateNotifierProvider<CameraNotifier, CameraState>((ref) {
      final cameraService = ref.watch(cameraServiceProvider);
      final sampleService = ref.watch(sampleReferenceServiceProvider);
      final initialScope = ref.read(activeAccountScopeProvider);
      final notifier = CameraNotifier(
        cameraService: cameraService,
        sampleReferenceService: sampleService,
        accountScope: initialScope,
      );
      ref.listen<String>(activeAccountScopeProvider, (prev, next) {
        if (prev != next) {
          notifier.switchAccountScope(next);
        }
      });
      return notifier;
    });

/// Riverpod state notifier managing the camera lifecycle, overlay gestures, and captures.
class CameraNotifier extends StateNotifier<CameraState> {
  CameraNotifier({
    required this.cameraService,
    BaseSampleReferenceService? sampleReferenceService,
    ImagePicker? imagePicker,
    String accountScope = kGuestAccountScope,
  }) : _sampleReferenceService =
           sampleReferenceService ?? const SampleReferenceService(),
       _imagePicker = imagePicker ?? ImagePicker(),
       _accountScope = accountScope.trim().isEmpty
           ? kGuestAccountScope
           : accountScope.trim(),
       super(const CameraState()) {
    _loadPreferences();
  }

  final BaseCameraService cameraService;
  final BaseSampleReferenceService _sampleReferenceService;
  final ImagePicker _imagePicker;
  String _accountScope;

  String _scopedPrefKey(String base) => '${base}_$_accountScope';

  /// Resets session-only camera reference/capture state and reloads preferences
  /// for [nextScope] so account switches never leak active guides or previews.
  void switchAccountScope(String nextScope) {
    if (nextScope == _accountScope) return;
    _accountScope = nextScope;
    state = state.copyWith(
      clearReference: true,
      clearLastCapturedPath: true,
      clearRecentGalleryPath: true,
      aspectRatio: CameraAspectRatio.full,
      overlayTransform: OverlayTransform.initial,
      isGridEnabled: false,
    );
    unawaited(_loadPreferences());
  }

  bool _isSettingZoom = false;
  double? _pendingZoom;
  bool _isSettingExposure = false;
  double? _pendingExposureOffset;

  /// High-frequency zoom level notifier so pinch/preset glide never forces full-screen rebuilds.
  final ValueNotifier<double> liveZoomNotifier = ValueNotifier<double>(1.0);

  @override
  CameraState get state => super.state;

  @visibleForTesting
  void updateStateForTesting(CameraState newState) {
    state = newState;
  }

  /// Cycles self-timer between Off (0s), 3s, and 10s.
  void cycleTimer() {
    final nextTimer = switch (state.timerSeconds) {
      0 => 3,
      3 => 10,
      _ => 0,
    };
    state = state.copyWith(timerSeconds: nextTimer);
  }

  /// Sets self-timer duration directly in seconds (0, 3, or 10).
  void setTimerSeconds(int seconds) {
    state = state.copyWith(timerSeconds: seconds);
  }

  /// Sets viewfinder framing guide aspect ratio.
  void setAspectRatio(CameraAspectRatio aspectRatio) {
    state = state.copyWith(aspectRatio: aspectRatio);
  }

  /// Toggles matching the viewfinder aspect ratio to the active reference.
  void matchReferenceAspectRatio() {
    final next = state.aspectRatio == CameraAspectRatio.matchRef
        ? CameraAspectRatio.full
        : CameraAspectRatio.matchRef;
    state = state.copyWith(
      aspectRatio: next,
      overlayTransform: next == CameraAspectRatio.matchRef
          ? state.overlayTransform.resetGeometry()
          : state.overlayTransform,
    );
  }

  /// Cycles through available viewfinder framing aspect ratios.
  void cycleAspectRatio() {
    final options = <CameraAspectRatio>[
      CameraAspectRatio.full,
      if (state.hasReference) CameraAspectRatio.matchRef,
      CameraAspectRatio.ratio3x4,
      CameraAspectRatio.ratio4x5,
      CameraAspectRatio.ratio9x16,
      CameraAspectRatio.ratio1x1,
    ];
    final currentIndex = options.indexOf(state.aspectRatio);
    final nextIndex = currentIndex < 0
        ? 0
        : (currentIndex + 1) % options.length;
    state = state.copyWith(aspectRatio: options[nextIndex]);
  }

  /// Selects a live viewfinder color-grading preset.
  void setFilter(PhotoFilterPreset preset) {
    state = state.copyWith(selectedFilter: preset);
  }

  /// Clears any pending queued zoom target when starting a manual pinch gesture.
  void cancelZoomAnimation() {
    _pendingZoom = null;
  }

  /// Sets live hardware zoom level (`minZoomLevel` .. `maxZoomLevel`) without unnecessary full-tree rebuilds.
  void setZoomLevel(double zoom, {bool commitToState = true}) {
    final maxZoom = state.maxZoomLevel < state.minZoomLevel
        ? state.minZoomLevel
        : state.maxZoomLevel;
    final clamped = zoom.clamp(state.minZoomLevel, maxZoom).toDouble();
    if ((clamped - liveZoomNotifier.value).abs() < 0.0005 &&
        (!commitToState || (clamped - state.zoomLevel).abs() < 0.0005)) {
      return;
    }
    liveZoomNotifier.value = clamped;
    if (commitToState) {
      state = state.copyWith(zoomLevel: clamped);
    }
    _enqueueHardwareZoom(clamped);
  }

  /// Commits the current [liveZoomNotifier] value to immutable [CameraState].
  void commitZoomState() {
    final current = liveZoomNotifier.value;
    if ((current - state.zoomLevel).abs() >= 0.0005) {
      state = state.copyWith(zoomLevel: current);
    }
  }

  /// Immediately jumps hardware zoom cleanly in a single native step (`1x` / `2x` / `4x`),
  /// avoiding staggered intermediate CaptureRequest lag.
  void jumpZoomTo(double targetZoom) {
    cancelZoomAnimation();
    _pendingZoom = null;
    final maxZoom = state.maxZoomLevel < state.minZoomLevel
        ? state.minZoomLevel
        : state.maxZoomLevel;
    final target = targetZoom.clamp(state.minZoomLevel, maxZoom).toDouble();
    liveZoomNotifier.value = target;
    if ((target - state.zoomLevel).abs() >= 0.0005) {
      state = state.copyWith(zoomLevel: target);
    }
    _enqueueHardwareZoom(target);
  }

  void _enqueueHardwareZoom(double zoom) {
    if (_isSettingZoom) {
      _pendingZoom = zoom;
      return;
    }
    _isSettingZoom = true;
    cameraService.setZoomLevel(zoom).whenComplete(() {
      _isSettingZoom = false;
      final next = _pendingZoom;
      _pendingZoom = null;
      if (next != null && mounted) {
        _enqueueHardwareZoom(next);
      }
    });
  }

  /// Focuses and meters exposure at normalized viewfinder coordinates (`0..1`).
  /// Resets brightness offset to neutral (`0.0`) synchronously unless [CameraState.isExposureLocked] is true.
  Future<void> setFocusAndExposurePoint(Offset normalizedPoint) async {
    final point = Offset(
      normalizedPoint.dx.clamp(0.0, 1.0).toDouble(),
      normalizedPoint.dy.clamp(0.0, 1.0).toDouble(),
    );

    final shouldResetExposure = !state.isExposureLocked;
    if (shouldResetExposure) {
      _pendingExposureOffset = null;
      if (state.exposureNormalized != 0.0 && mounted) {
        state = state.copyWith(exposureNormalized: 0.0);
      }
    }

    await cameraService.setFocusMode(FocusMode.auto);
    await cameraService.setFocusPoint(point);

    if (shouldResetExposure && mounted && !state.isExposureLocked) {
      await cameraService.setExposureMode(ExposureMode.auto);
      await cameraService.setExposurePoint(point);
      _enqueueHardwareExposure(0.0);
    }
  }

  /// Adjusts brightness/exposure using normalized range `[-1.0, 1.0]` (`0.0` = neutral).
  void setExposureNormalized(double normalized) {
    final clamped = normalized.clamp(-1.0, 1.0).toDouble();
    if ((clamped - state.exposureNormalized).abs() < 0.001) return;
    state = state.copyWith(exposureNormalized: clamped);

    final double hardwareOffset;
    if (clamped >= 0.0) {
      hardwareOffset = clamped * state.maxExposureOffset;
    } else {
      hardwareOffset = clamped * state.minExposureOffset.abs();
    }
    _enqueueHardwareExposure(hardwareOffset);
  }

  void _enqueueHardwareExposure(double offset) {
    if (_isSettingExposure) {
      _pendingExposureOffset = offset;
      return;
    }
    _isSettingExposure = true;
    cameraService.setExposureOffset(offset).whenComplete(() {
      _isSettingExposure = false;
      final next = _pendingExposureOffset;
      _pendingExposureOffset = null;
      if (next != null && mounted) {
        _enqueueHardwareExposure(next);
      }
    });
  }

  /// Toggles AE lock on the currently selected brightness level.
  Future<void> toggleExposureLock() async {
    final nextLocked = !state.isExposureLocked;
    state = state.copyWith(isExposureLocked: nextLocked);
    await cameraService.setExposureMode(
      nextLocked ? ExposureMode.locked : ExposureMode.auto,
    );
  }

  Future<void> _syncHardwareBounds() async {
    cancelZoomAnimation();
    final minZoom = await cameraService.getMinZoomLevel();
    final rawMaxZoom = await cameraService.getMaxZoomLevel();
    final maxZoom = rawMaxZoom < minZoom ? minZoom : rawMaxZoom;
    final minExp = await cameraService.getMinExposureOffset();
    final maxExp = await cameraService.getMaxExposureOffset();
    if (!mounted) return;
    final initialZoom = 1.0.clamp(minZoom, maxZoom).toDouble();
    liveZoomNotifier.value = initialZoom;
    state = state.copyWith(
      zoomLevel: initialZoom,
      minZoomLevel: minZoom,
      maxZoomLevel: maxZoom,
      exposureNormalized: 0.0,
      minExposureOffset: minExp,
      maxExposureOffset: maxExp,
      isExposureLocked: false,
    );
  }

  /// Toggles hardware torch / flash mode.
  Future<void> toggleFlash() async {
    final next = !state.isFlashOn;
    state = state.copyWith(isFlashOn: next);
    try {
      await cameraService.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    } catch (e) {
      AppLogger.w('Failed to toggle camera flash hardware: $e');
    }
  }

  Future<void> _loadPreferences() async {
    final loadingScope = _accountScope;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _accountScope != loadingScope) return;
      final savedOpacity =
          prefs.getDouble(_scopedPrefKey('overlay_opacity')) ??
          OverlayTransform.defaultOpacity;
      final savedGrid =
          prefs.getBool(_scopedPrefKey('is_grid_enabled')) ?? false;
      final savedRecentGallery = prefs.getString(
        _scopedPrefKey('last_gallery_preview_path'),
      );
      final hasValidSavedPreview =
          savedRecentGallery != null &&
          savedRecentGallery.isNotEmpty &&
          (savedRecentGallery.startsWith('assets/') ||
              File(savedRecentGallery).existsSync());

      if (mounted && _accountScope == loadingScope) {
        state = state.copyWith(
          overlayTransform: state.overlayTransform.copyWith(
            opacity: savedOpacity,
          ),
          isGridEnabled: savedGrid,
          recentGalleryPath: hasValidSavedPreview ? savedRecentGallery : null,
          clearRecentGalleryPath: !hasValidSavedPreview,
        );
      }

      if (!hasValidSavedPreview) {
        final discovered = await _discoverLatestLocalPhoto();
        if (discovered != null && mounted && _accountScope == loadingScope) {
          final current = state.recentGalleryPath;
          final currentStillMissing =
              current == null ||
              current.isEmpty ||
              (!current.startsWith('assets/') && !File(current).existsSync());
          if (currentStillMissing) {
            state = state.copyWith(recentGalleryPath: discovered);
            unawaited(
              prefs.setString(
                _scopedPrefKey('last_gallery_preview_path'),
                discovered,
              ),
            );
          }
        }
      }
    } catch (e) {
      AppLogger.w(
        'Failed to load shared preferences: $e',
        component: 'CameraNotifier',
      );
    }
  }

  /// Finds the newest accessible local photo to preview in the gallery circle.
  Future<String?> _discoverLatestLocalPhoto() async {
    final candidateDirs = <Directory>[];
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      candidateDirs.add(docsDir);
      candidateDirs.add(Directory('${docsDir.path}/recreations'));
      candidateDirs.add(Directory('${docsDir.path}/captures'));
    } catch (_) {
      // Ignore path resolution failures on restricted test hosts.
    }

    if (Platform.isAndroid) {
      candidateDirs.addAll([
        Directory('/storage/emulated/0/Pictures/Shotti'),
        Directory('/storage/emulated/0/DCIM/Camera'),
        Directory('/storage/emulated/0/Pictures'),
      ]);
    }

    File? newestFile;
    DateTime? newestModified;
    const validExtensions = {'.jpg', '.jpeg', '.png', '.webp'};

    for (final dir in candidateDirs) {
      try {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(
          recursive: false,
          followLinks: false,
        )) {
          if (entity is! File) continue;
          final lower = entity.path.toLowerCase();
          final isImage = validExtensions.any(lower.endsWith);
          if (!isImage) continue;
          final stat = await entity.stat();
          if (newestModified == null || stat.modified.isAfter(newestModified)) {
            newestModified = stat.modified;
            newestFile = entity;
          }
        }
      } catch (_) {
        // Scoped storage on Android 10+ may deny public DCIM listing without READ_MEDIA_IMAGES.
      }
    }

    return newestFile?.path;
  }

  /// Discovers cameras and initializes the default lens.
  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final cameras = await cameraService.getAvailableCameras();

      if (cameras.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          isInitialized: false,
          errorMessage: 'No camera hardware found on this device.',
        );
        return;
      }

      int defaultIndex = 0;
      final backCameraIndex = cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (backCameraIndex != -1) {
        defaultIndex = backCameraIndex;
      }

      state = state.copyWith(
        availableCameras: cameras,
        selectedCameraIndex: defaultIndex,
      );

      await cameraService.initializeCamera(cameras[defaultIndex]);
      await _syncHardwareBounds();

      if (mounted) {
        state = state.copyWith(isInitialized: true, isLoading: false);
      }
    } catch (error) {
      AppLogger.e(
        'Failed to initialize camera: $error',
        component: 'CameraNotifier',
      );
      if (mounted) {
        state = state.copyWith(
          isInitialized: false,
          isLoading: false,
          errorMessage: 'Unable to access camera. Please check permissions.',
        );
      }
    }
  }

  /// Cycles to the next available camera (e.g. front/back).
  Future<void> switchCamera() async {
    if (state.availableCameras.length <= 1 || state.isLoading) {
      return;
    }

    final nextIndex =
        (state.selectedCameraIndex + 1) % state.availableCameras.length;
    state = state.copyWith(isLoading: true, selectedCameraIndex: nextIndex);

    try {
      await cameraService.initializeCamera(state.availableCameras[nextIndex]);
      await _syncHardwareBounds();
      if (mounted) {
        state = state.copyWith(isInitialized: true, isLoading: false);
      }
    } catch (error) {
      AppLogger.e(
        'Failed to switch camera: $error',
        component: 'CameraNotifier',
      );
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to switch camera.',
        );
      }
    }
  }

  /// Opens the system photo library to select an inspiration reference image.
  /// Returns true if an image was imported, false if cancelled or failed.
  Future<bool> importReferenceFromGallery() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
      );

      if (picked == null) {
        return false; // User cancelled
      }

      int width = 1080;
      int height = 1920;
      ui.Codec? codec;
      ui.Image? img;
      try {
        final bytes = await File(picked.path).readAsBytes();
        codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        img = frame.image;
        width = img.width;
        height = img.height;
      } catch (e) {
        AppLogger.w('Failed to probe reference dimensions: $e');
      } finally {
        img?.dispose();
        codec?.dispose();
      }

      final safeWidth = width > 0 ? width : 1080;
      final safeHeight = height > 0 ? height : 1920;

      final reference = ReferenceImage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        filePath: picked.path,
        width: safeWidth,
        height: safeHeight,
        importedAt: DateTime.now(),
        title: picked.name,
      );

      if (mounted) {
        state = state.copyWith(
          referenceImage: reference,
          aspectRatio: CameraAspectRatio.matchRef,
          overlayTransform: state.overlayTransform.resetGeometry().copyWith(
            isLocked: false,
            isVisible: true,
          ),
          recentGalleryPath: picked.path,
        );
      }
      final previewKey = _scopedPrefKey('last_gallery_preview_path');
      SharedPreferences.getInstance()
          .then((prefs) => prefs.setString(previewKey, picked.path))
          .catchError((_) => false);
      return true;
    } catch (error) {
      AppLogger.e(
        'Error importing reference photo: $error',
        component: 'CameraNotifier',
      );
      if (mounted) {
        state = state.copyWith(
          errorMessage: 'Failed to import reference image.',
        );
      }
      return false;
    }
  }

  /// Loads a local image file (for example from the Reference Inbox) as the
  /// active reference. Returns false when the file is missing or unreadable.
  Future<bool> setReferenceFromFile(
    String path, {
    required String id,
    String? title,
  }) async {
    final file = File(path);
    if (!await file.exists()) return false;

    int width = 1080;
    int height = 1920;
    ui.Codec? codec;
    ui.Image? img;
    try {
      codec = await ui.instantiateImageCodec(await file.readAsBytes());
      img = (await codec.getNextFrame()).image;
      width = img.width;
      height = img.height;
    } catch (e) {
      AppLogger.w('Failed to probe reference dimensions: $e');
      return false;
    } finally {
      img?.dispose();
      codec?.dispose();
    }

    if (!mounted) return false;
    setReferenceImage(
      ReferenceImage(
        id: id,
        filePath: path,
        width: width > 0 ? width : 1080,
        height: height > 0 ? height : 1920,
        importedAt: DateTime.now(),
        title: title,
      ),
    );
    return true;
  }

  /// Sets an active reference image directly, resetting position/scale cleanly
  /// and defaulting viewfinder framing to [CameraAspectRatio.matchRef] (Auto).
  void setReferenceImage(ReferenceImage reference) {
    state = state.copyWith(
      referenceImage: reference,
      aspectRatio: CameraAspectRatio.matchRef,
      overlayTransform: state.overlayTransform.resetGeometry().copyWith(
        isLocked: false,
        isVisible: true,
      ),
    );
  }

  /// Updates overlay transform state directly (e.g. restoring saved snapshot).
  void updateOverlayTransform(OverlayTransform transform) {
    state = state.copyWith(overlayTransform: transform);
  }

  /// Loads and sets a pre-bundled sample reference image.
  Future<void> selectSampleReference(SampleReferenceItem item) async {
    try {
      final reference = await _sampleReferenceService.loadSampleReference(item);
      if (mounted) {
        setReferenceImage(reference);
      }
    } catch (error) {
      AppLogger.e(
        'Failed to load sample reference: $error',
        component: 'CameraNotifier',
      );
      if (mounted) {
        state = state.copyWith(
          errorMessage: 'Failed to load sample reference image.',
        );
      }
      rethrow;
    }
  }

  /// Removes the active reference image and resets overlay geometry so the next
  /// selected reference starts cleanly centered at 1.0x.
  void clearReference() {
    state = state.copyWith(
      clearReference: true,
      aspectRatio: state.aspectRatio == CameraAspectRatio.matchRef
          ? CameraAspectRatio.full
          : state.aspectRatio,
      overlayTransform: state.overlayTransform.resetGeometry().copyWith(
        isLocked: false,
        isVisible: true,
      ),
    );
  }

  /// Sets overlay opacity and saves user preference.
  void setOpacity(double opacity) {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(opacity: opacity),
    );

    final opacityKey = _scopedPrefKey('overlay_opacity');
    SharedPreferences.getInstance()
        .then((prefs) {
          prefs.setDouble(opacityKey, opacity);
        })
        .catchError((_) {});
  }

  /// Translates overlay position using normalized coordinates based on viewfinder size.
  void updateOffsetDelta(Offset pixelDelta, Size containerSize) {
    if (state.overlayTransform.isLocked ||
        containerSize.width == 0 ||
        containerSize.height == 0) {
      return;
    }

    final dx = (pixelDelta.dx / (containerSize.width / 2));
    final dy = (pixelDelta.dy / (containerSize.height / 2));

    final newNormalized = Offset(
      (state.overlayTransform.normalizedOffset.dx + dx).clamp(-1.0, 1.0),
      (state.overlayTransform.normalizedOffset.dy + dy).clamp(-1.0, 1.0),
    );

    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(
        normalizedOffset: newNormalized,
      ),
    );
  }

  /// Sets overlay scale directly with bounds clamping.
  void setScale(double newScale) {
    if (state.overlayTransform.isLocked) {
      return;
    }

    final clamped = newScale.clamp(
      OverlayTransform.minScale,
      OverlayTransform.maxScale,
    );

    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(scale: clamped),
    );
  }

  /// Scales overlay with zoom factor.
  void updateScaleMultiplier(double factor) {
    if (state.overlayTransform.isLocked) {
      return;
    }

    final newScale = (state.overlayTransform.scale * factor).clamp(
      OverlayTransform.minScale,
      OverlayTransform.maxScale,
    );

    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(scale: newScale),
    );
  }

  /// Sets overlay presentation display mode (Ghost, Outline, Split).
  void setDisplayMode(OverlayDisplayMode mode) {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(displayMode: mode),
    );
  }

  /// Toggles overlay gesture lock.
  void toggleLock() {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(
        isLocked: !state.overlayTransform.isLocked,
      ),
    );
  }

  /// Toggles overlay temporary visibility.
  void toggleVisibility() {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(
        isVisible: !state.overlayTransform.isVisible,
      ),
    );
  }

  /// Horizontally flips the reference overlay image.
  void toggleHorizontalFlip() {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.copyWith(
        isFlippedHorizontally: !state.overlayTransform.isFlippedHorizontally,
      ),
    );
  }

  /// Centers the reference image and resets zoom to 1.0x.
  void resetGeometry() {
    state = state.copyWith(
      overlayTransform: state.overlayTransform.resetGeometry(),
    );
  }

  /// Toggles rule-of-thirds grid lines.
  void toggleGrid() {
    final next = !state.isGridEnabled;
    state = state.copyWith(isGridEnabled: next);
    final gridKey = _scopedPrefKey('is_grid_enabled');
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool(gridKey, next),
    );
  }

  /// Takes picture, preserves reference and overlay configuration for retakes,
  /// and optionally crops the capture to match the active viewfinder aspect ratio.
  Future<String?> takePicture({double? targetAspectRatio}) async {
    if (state.isCapturing || !state.isInitialized) {
      return null;
    }

    HapticFeedback.mediumImpact();
    state = state.copyWith(isCapturing: true, clearError: true);

    try {
      final xFile = await cameraService.takePicture();
      if (targetAspectRatio != null &&
          targetAspectRatio > 0 &&
          await File(xFile.path).exists()) {
        try {
          await compute(_cropCapturedImageToAspectRatio, <String, Object>{
            'path': xFile.path,
            'targetRatio': targetAspectRatio,
          });
        } catch (e) {
          AppLogger.w('Capture crop skipped: $e', component: 'CameraNotifier');
        }
      }
      AppLogger.i(
        'Photo captured successfully at: ${xFile.path}',
        component: 'CameraNotifier',
      );

      if (mounted) {
        state = state.copyWith(
          isCapturing: false,
          lastCapturedPath: xFile.path,
          recentGalleryPath: xFile.path,
        );
        HapticFeedback.lightImpact();
      }
      final previewKey = _scopedPrefKey('last_gallery_preview_path');
      SharedPreferences.getInstance()
          .then((prefs) => prefs.setString(previewKey, xFile.path))
          .catchError((_) => false);
      return xFile.path;
    } catch (error) {
      AppLogger.e('Capture failed: $error', component: 'CameraNotifier');
      if (mounted) {
        state = state.copyWith(
          isCapturing: false,
          errorMessage: 'Failed to capture photo.',
        );
      }
      return null;
    }
  }

  /// Handles app lifecycle pause (frees camera hardware).
  Future<void> pauseCamera() async {
    if (state.isInitialized) {
      await cameraService.dispose();
      if (mounted) {
        state = state.copyWith(isInitialized: false);
      }
    }
  }

  /// Handles app lifecycle resume (re-initializes camera).
  Future<void> resumeCamera() async {
    if (!state.isInitialized && state.availableCameras.isNotEmpty) {
      await initialize();
    }
  }

  @override
  void dispose() {
    liveZoomNotifier.dispose();
    super.dispose();
  }
}

void _cropCapturedImageToAspectRatio(Map<String, Object> args) {
  final String path = args['path'] as String;
  final double targetRatio = args['targetRatio'] as double;
  if (targetRatio <= 0) return;

  final File file = File(path);
  final bytes = file.readAsBytesSync();
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) return;

  final img.Image oriented = img.bakeOrientation(decoded);
  final int srcW = oriented.width;
  final int srcH = oriented.height;
  if (srcW <= 0 || srcH <= 0) return;

  final double actualRatio = srcW / srcH;
  if (((actualRatio - targetRatio).abs() / targetRatio) <= 0.015) {
    return;
  }

  final int cropW;
  final int cropH;
  if (actualRatio > targetRatio) {
    cropH = srcH;
    cropW = (srcH * targetRatio).round().clamp(1, srcW);
  } else {
    cropW = srcW;
    cropH = (srcW / targetRatio).round().clamp(1, srcH);
  }

  final int x = ((srcW - cropW) / 2).round().clamp(0, srcW - cropW);
  final int y = ((srcH - cropH) / 2).round().clamp(0, srcH - cropH);
  final img.Image cropped = img.copyCrop(
    oriented,
    x: x,
    y: y,
    width: cropW,
    height: cropH,
  );
  file.writeAsBytesSync(img.encodeJpg(cropped, quality: 94), flush: true);
}
