import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeCameraService fakeCameraService;
  late CameraNotifier notifier;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakeCameraService = FakeCameraService();
    notifier = CameraNotifier(cameraService: fakeCameraService);
  });

  tearDown(() {
    notifier.dispose();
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

    test('Toggles grid flag', () {
      final initialGrid = notifier.state.isGridEnabled;
      notifier.toggleGrid();
      expect(notifier.state.isGridEnabled, !initialGrid);
    });

    test('Cycles timer, aspect ratio, and matches reference aspect ratio', () {
      expect(notifier.state.timerSeconds, 0);
      notifier.cycleTimer();
      expect(notifier.state.timerSeconds, 3);
      notifier.cycleTimer();
      expect(notifier.state.timerSeconds, 10);
      notifier.cycleTimer();
      expect(notifier.state.timerSeconds, 0);

      // Without reference, matchRef is skipped when cycling
      expect(notifier.state.aspectRatio, CameraAspectRatio.full);
      notifier.cycleAspectRatio();
      expect(notifier.state.aspectRatio, CameraAspectRatio.ratio3x4);

      notifier.setReferenceImage(
        ReferenceImage(
          id: 'ref_ratio',
          filePath: '/tmp/ref_ratio.jpg',
          width: 800,
          height: 1000,
          importedAt: DateTime.now(),
        ),
      );
      expect(notifier.state.aspectRatio, CameraAspectRatio.matchRef);
      expect(notifier.state.resolvedPortraitAspectRatio, closeTo(0.8, 0.001));

      // Toggles cleanly from Auto -> Full -> Auto
      notifier.matchReferenceAspectRatio();
      expect(notifier.state.aspectRatio, CameraAspectRatio.full);
      notifier.matchReferenceAspectRatio();
      expect(notifier.state.aspectRatio, CameraAspectRatio.matchRef);

      notifier.clearReference();
      expect(notifier.state.aspectRatio, CameraAspectRatio.full);
      expect(notifier.state.resolvedPortraitAspectRatio, isNull);
    });

    test('Supports Ghost, Outline, and Split overlay display modes', () {
      notifier.setDisplayMode(OverlayDisplayMode.split);
      expect(
        notifier.state.overlayTransform.displayMode,
        OverlayDisplayMode.split,
      );
      expect(OverlayDisplayMode.split.label, 'Split');
    });
  });

  group('ViewfinderFrameGeometry Unit Tests', () {
    test('Narrow/tall reference in Auto keeps full viewfinder and zooms reference to width', () {
      final geometry = ViewfinderFrameGeometry.resolve(
        availableSize: const Size(360, 600),
        aspectRatio: CameraAspectRatio.matchRef,
        referenceAspectRatio: 0.35,
      );

      expect(geometry.frameSize, const Size(360, 600));
      expect(geometry.isReferenceZoomedToWidth, isTrue);
      expect(geometry.overlayFitSize.width, closeTo(360, 0.01));
      expect(geometry.overlayFitSize.height, closeTo(360 / 0.35, 0.01));
    });

    test('Shorter/wider reference in Auto adapts viewfinder height with zero edge gaps', () {
      final squareGeo = ViewfinderFrameGeometry.resolve(
        availableSize: const Size(360, 600),
        aspectRatio: CameraAspectRatio.matchRef,
        referenceAspectRatio: 1.0,
      );
      expect(squareGeo.frameSize, const Size(360, 360));
      expect(squareGeo.overlayFitSize, const Size(360, 360));
      expect(squareGeo.isReferenceZoomedToWidth, isFalse);

      final landscapeGeo = ViewfinderFrameGeometry.resolve(
        availableSize: const Size(360, 600),
        aspectRatio: CameraAspectRatio.matchRef,
        referenceAspectRatio: 4.0 / 3.0,
      );
      expect(landscapeGeo.frameSize.width, closeTo(360, 0.01));
      expect(landscapeGeo.frameSize.height, closeTo(270, 0.01));
      expect(landscapeGeo.overlayFitSize, landscapeGeo.frameSize);
      expect(landscapeGeo.isReferenceZoomedToWidth, isFalse);
    });

    test('Ultra-wide panorama in Auto clamps viewfinder height at 2.2 aspect and fills height', () {
      final panoGeo = ViewfinderFrameGeometry.resolve(
        availableSize: const Size(360, 600),
        aspectRatio: CameraAspectRatio.matchRef,
        referenceAspectRatio: 3.0,
      );

      final expectedHeight = 360.0 / 2.2;
      expect(panoGeo.frameSize.width, closeTo(360, 0.01));
      expect(panoGeo.frameSize.height, closeTo(expectedHeight, 0.01));
      expect(panoGeo.overlayFitSize.height, closeTo(expectedHeight, 0.01));
      expect(panoGeo.overlayFitSize.width, closeTo(expectedHeight * 3.0, 0.01));
      expect(panoGeo.isReferenceZoomedToWidth, isFalse);
    });
  });

  group('Landscape Camera Framing Unit Tests', () {
    test('Landscape mirrors fixed aspect presets and keeps 1:1 square', () {
      expect(
        CameraAspectRatio.ratio3x4.aspectRatioForOrientation(isLandscape: true),
        closeTo(4 / 3, 0.001),
      );
      expect(
        CameraAspectRatio.ratio4x5.aspectRatioForOrientation(isLandscape: true),
        closeTo(5 / 4, 0.001),
      );
      expect(
        CameraAspectRatio.ratio9x16.aspectRatioForOrientation(
          isLandscape: true,
        ),
        closeTo(16 / 9, 0.001),
      );
      expect(
        CameraAspectRatio.ratio1x1.aspectRatioForOrientation(isLandscape: true),
        1.0,
      );
      expect(
        CameraAspectRatio.full.aspectRatioForOrientation(isLandscape: true),
        isNull,
      );
      expect(
        CameraAspectRatio.matchRef.aspectRatioForOrientation(isLandscape: true),
        isNull,
      );
    });

    test('State resolves Auto reference ratio in both orientations', () async {
      notifier.setReferenceImage(
        ReferenceImage(
          id: 'ref_auto_landscape',
          filePath: '/tmp/ref_auto.jpg',
          width: 1600,
          height: 1000,
          importedAt: DateTime.now(),
        ),
      );

      expect(notifier.state.resolvedPortraitAspectRatio, closeTo(1.6, 0.001));
      expect(
        notifier.state.resolvedAspectRatio(isLandscape: true),
        closeTo(1.6, 0.001),
      );
      notifier.setAspectRatio(CameraAspectRatio.ratio9x16);
      expect(
        notifier.state.resolvedAspectRatio(isLandscape: true),
        closeTo(16 / 9, 0.001),
      );
    });

    test(
      'Landscape geometry builds mirrored frame inside available bounds',
      () {
        final portraitFrame = ViewfinderFrameGeometry.resolve(
          availableSize: const Size(730, 378),
          aspectRatio: CameraAspectRatio.ratio3x4,
          isLandscape: true,
        );
        expect(portraitFrame.frameAspectRatio, closeTo(4 / 3, 0.001));
        expect(portraitFrame.frameSize.height, closeTo(378, 0.01));
        expect(portraitFrame.frameSize.width, closeTo(504, 0.01));

        final autoFrame = ViewfinderFrameGeometry.resolve(
          availableSize: const Size(730, 378),
          aspectRatio: CameraAspectRatio.matchRef,
          referenceAspectRatio: 0.8,
          isLandscape: true,
        );
        expect(autoFrame.frameAspectRatio, closeTo(0.8, 0.001));
        expect(autoFrame.frameSize.height, closeTo(378, 0.01));
        expect(autoFrame.frameSize.width, closeTo(302.4, 0.01));
        expect(autoFrame.overlayFitSize, autoFrame.frameSize);
      },
    );
  });
}
