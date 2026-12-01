import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:shotti_app/core/logging/app_logger.dart';

/// Abstract contract for camera operations to enable hermetic testing and test seams.
abstract class BaseCameraService {
  CameraController? get controller;
  bool get isInitialized;

  Future<List<CameraDescription>> getAvailableCameras();
  Future<void> initializeCamera(CameraDescription description);
  Future<XFile> takePicture();
  Future<void> setFlashMode(FlashMode mode);
  Future<double> getMinZoomLevel();
  Future<double> getMaxZoomLevel();
  Future<void> setZoomLevel(double zoom);
  Future<double> getMinExposureOffset();
  Future<double> getMaxExposureOffset();
  Future<double> setExposureOffset(double offset);
  Future<void> setExposureMode(ExposureMode mode);
  Future<void> setExposurePoint(Offset? point);
  Future<void> setFocusMode(FocusMode mode);
  Future<void> setFocusPoint(Offset? point);
  Future<void> dispose();
}

/// Production camera service wrapping the official Flutter camera plugin.
class CameraService implements BaseCameraService {
  CameraController? _controller;

  @override
  CameraController? get controller => _controller;

  @override
  bool get isInitialized =>
      _controller != null && _controller!.value.isInitialized;

  @override
  Future<List<CameraDescription>> getAvailableCameras() async {
    try {
      return await availableCameras();
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to discover available cameras: $error',
        component: 'CameraService',
        error: error,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  @override
  Future<void> initializeCamera(CameraDescription description) async {
    await dispose();

    final newController = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false, // Invariant: Do not request microphone permission
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await newController.initialize();
      _controller = newController;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to initialize CameraController: $error',
        component: 'CameraService',
        error: error,
        stackTrace: stackTrace,
      );
      await newController.dispose();
      rethrow;
    }
  }

  @override
  Future<XFile> takePicture() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      throw StateError('Cannot capture: CameraController is not initialized.');
    }

    if (activeController.value.isTakingPicture) {
      throw StateError('Capture in progress.');
    }

    try {
      // Invariant: Capture takes the raw sensor image without the overlay burned in
      final file = await activeController.takePicture();
      return file;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed taking picture: $error',
        component: 'CameraService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setFlashMode(mode);
      } catch (e) {
        AppLogger.w('setFlashMode failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<double> getMinZoomLevel() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return 1.0;
    }
    try {
      return await activeController.getMinZoomLevel();
    } catch (e) {
      AppLogger.w('getMinZoomLevel failed: $e', component: 'CameraService');
      return 1.0;
    }
  }

  @override
  Future<double> getMaxZoomLevel() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return 4.0;
    }
    try {
      return await activeController.getMaxZoomLevel();
    } catch (e) {
      AppLogger.w('getMaxZoomLevel failed: $e', component: 'CameraService');
      return 4.0;
    }
  }

  @override
  Future<void> setZoomLevel(double zoom) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setZoomLevel(zoom);
      } catch (e) {
        AppLogger.w('setZoomLevel failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<double> getMinExposureOffset() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return -2.0;
    }
    try {
      return await activeController.getMinExposureOffset();
    } catch (e) {
      AppLogger.w(
        'getMinExposureOffset failed: $e',
        component: 'CameraService',
      );
      return -2.0;
    }
  }

  @override
  Future<double> getMaxExposureOffset() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return 2.0;
    }
    try {
      return await activeController.getMaxExposureOffset();
    } catch (e) {
      AppLogger.w(
        'getMaxExposureOffset failed: $e',
        component: 'CameraService',
      );
      return 2.0;
    }
  }

  @override
  Future<double> setExposureOffset(double offset) async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return offset;
    }
    try {
      return await activeController.setExposureOffset(offset);
    } catch (e) {
      AppLogger.w('setExposureOffset failed: $e', component: 'CameraService');
      return offset;
    }
  }

  @override
  Future<void> setExposureMode(ExposureMode mode) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setExposureMode(mode);
      } catch (e) {
        AppLogger.w('setExposureMode failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<void> setExposurePoint(Offset? point) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setExposurePoint(point);
      } catch (e) {
        AppLogger.w('setExposurePoint failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<void> setFocusMode(FocusMode mode) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setFocusMode(mode);
      } catch (e) {
        AppLogger.w('setFocusMode failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<void> setFocusPoint(Offset? point) async {
    final activeController = _controller;
    if (activeController != null && activeController.value.isInitialized) {
      try {
        await activeController.setFocusPoint(point);
      } catch (e) {
        AppLogger.w('setFocusPoint failed: $e', component: 'CameraService');
      }
    }
  }

  @override
  Future<void> dispose() async {
    final oldController = _controller;
    _controller = null;
    if (oldController != null) {
      try {
        await oldController.dispose();
      } catch (error) {
        AppLogger.w(
          'Error disposing controller: $error',
          component: 'CameraService',
        );
      }
    }
  }
}
