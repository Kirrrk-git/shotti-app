import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/level_sensor_service.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';

class FakeCameraService implements BaseCameraService {
  bool _isInit = false;
  int takePictureCallCount = 0;

  @override
  CameraController? get controller => null;

  @override
  bool get isInitialized => _isInit;

  @override
  Future<List<CameraDescription>> getAvailableCameras() async {
    return const [
      CameraDescription(
        name: 'back_cam',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      ),
      CameraDescription(
        name: 'front_cam',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 270,
      ),
    ];
  }

  @override
  Future<void> initializeCamera(CameraDescription description) async {
    _isInit = true;
  }

  @override
  Future<XFile> takePicture() async {
    takePictureCallCount++;
    return XFile('/tmp/test_captured.jpg');
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<double> getMinZoomLevel() async => 1.0;

  @override
  Future<double> getMaxZoomLevel() async => 4.0;

  @override
  Future<void> setZoomLevel(double zoom) async {}

  @override
  Future<double> getMinExposureOffset() async => -2.0;

  @override
  Future<double> getMaxExposureOffset() async => 2.0;

  @override
  Future<double> setExposureOffset(double offset) async => offset;

  @override
  Future<void> setExposureMode(ExposureMode mode) async {}

  @override
  Future<void> setExposurePoint(Offset? point) async {}

  @override
  Future<void> setFocusMode(FocusMode mode) async {}

  @override
  Future<void> setFocusPoint(Offset? point) async {}

  @override
  Future<void> dispose() async {
    _isInit = false;
  }
}

class FakeLevelSensorService implements BaseLevelSensorService {
  final StreamController<double> _controller =
      StreamController<double>.broadcast();

  @override
  Stream<double> get rollAngleStream => _controller.stream;

  void emitRoll(double angle) => _controller.add(angle);

  @override
  void dispose() => _controller.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeCameraService fakeCameraService;
  late FakeLevelSensorService fakeLevelSensorService;
  late CameraNotifier notifier;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakeCameraService = FakeCameraService();
    fakeLevelSensorService = FakeLevelSensorService();
    notifier = CameraNotifier(
      cameraService: fakeCameraService,
      levelSensor: fakeLevelSensorService,
    );
  });

  tearDown(() {
    notifier.dispose();
    fakeLevelSensorService.dispose();
  });

  group('CameraNotifier State Unit Tests', () {
    test('Initializes camera and selects back camera by default', () async {
      expect(notifier.state.isInitialized, isFalse);
      expect(notifier.state.isLoading, isFalse);

      await notifier.initialize();

      expect(notifier.state.isInitialized, isTrue);
      expect(notifier.state.availableCameras.length, 2);
      expect(notifier.state.selectedCameraIndex, 0); // Back camera
      expect(notifier.state.errorMessage, isNull);
    });

    test('Switches between available cameras cleanly', () async {
      await notifier.initialize();
      expect(notifier.state.selectedCameraIndex, 0);

      await notifier.switchCamera();
      expect(notifier.state.selectedCameraIndex, 1);

      await notifier.switchCamera();
      expect(notifier.state.selectedCameraIndex, 0);
    });

    test('Manages overlay transform properties: opacity, scale, flip, lock, visibility', () {
      notifier.setOpacity(0.55);
      expect(notifier.state.overlayTransform.opacity, 0.55);

      notifier.updateScaleMultiplier(1.5);
      expect(notifier.state.overlayTransform.scale, 1.5);

      notifier.toggleHorizontalFlip();
      expect(notifier.state.overlayTransform.isFlippedHorizontally, isTrue);

      notifier.toggleLock();
      expect(notifier.state.overlayTransform.isLocked, isTrue);

      // When locked, scale should not change
      notifier.updateScaleMultiplier(2.0);
      expect(notifier.state.overlayTransform.scale, 1.5);

      notifier.toggleVisibility();
      expect(notifier.state.overlayTransform.isVisible, isFalse);

      notifier.resetGeometry();
      expect(notifier.state.overlayTransform.scale, 1.0);
      expect(notifier.state.overlayTransform.isFlippedHorizontally, isFalse);
      expect(notifier.state.overlayTransform.opacity, 0.55); // Preserved
    });

    test('Level sensor roll angle updates state', () async {
      fakeLevelSensorService.emitRoll(1.2);
      await pumpEventQueue();

      expect(notifier.state.deviceRollAngle, 1.2);
      expect(notifier.state.isLevel, isTrue);

      fakeLevelSensorService.emitRoll(5.5);
      await pumpEventQueue();

      expect(notifier.state.deviceRollAngle, 5.5);
      expect(notifier.state.isLevel, isFalse);
    });

    test(
      'Captures photo and preserves reference image and overlay state',
      () async {
        await notifier.initialize();

        // Set a sample reference image
        notifier.updateStateForTesting(
          notifier.state.copyWith(
            referenceImage: ReferenceImage(
              id: 'test_ref',
              filePath: '/tmp/test_ref.jpg',
              width: 800,
              height: 1200,
              importedAt: DateTime.now(),
            ),
          ),
        );
        notifier.setOpacity(0.42);

        final resultPath = await notifier.takePicture();

        expect(resultPath, '/tmp/test_captured.jpg');
        expect(fakeCameraService.takePictureCallCount, 1);
        // Invariant: Reference and overlay setup are preserved for retakes!
        expect(notifier.state.hasReference, isTrue);
        expect(notifier.state.referenceImage?.id, 'test_ref');
        expect(notifier.state.overlayTransform.opacity, 0.42);
        expect(notifier.state.lastCapturedPath, '/tmp/test_captured.jpg');
      },
    );

    test('Toggles grid and leveler flags', () {
      final initialGrid = notifier.state.isGridEnabled;
      notifier.toggleGrid();
      expect(notifier.state.isGridEnabled, !initialGrid);

      final initialLeveler = notifier.state.isLevelerEnabled;
      notifier.toggleLeveler();
      expect(notifier.state.isLevelerEnabled, !initialLeveler);
    });
  });
}
