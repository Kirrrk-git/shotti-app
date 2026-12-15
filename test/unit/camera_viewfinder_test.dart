import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_viewfinder.dart';

void main() {
  const description = CameraDescription(
    name: 'back_cam',
    lensDirection: CameraLensDirection.back,
    sensorOrientation: 90,
  );

  CameraValue valueFor({
    Size? previewSize,
    DeviceOrientation orientation = DeviceOrientation.portraitUp,
  }) {
    return CameraValue.uninitialized(description).copyWith(
      isInitialized: true,
      previewSize: previewSize,
      deviceOrientation: orientation,
    );
  }

  group('resolveCameraPreviewAspectRatio', () {
    test('portrait device uses inverse landscape sensor ratio', () {
      final ratio = resolveCameraPreviewAspectRatio(
        valueFor(previewSize: const Size(1920, 1080)),
      );
      expect(ratio, closeTo(9 / 16, 0.0001));
    });

    test('landscape devices keep landscape sensor ratio', () {
      for (final orientation in const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]) {
        final ratio = resolveCameraPreviewAspectRatio(
          valueFor(
            previewSize: const Size(1920, 1080),
            orientation: orientation,
          ),
        );
        expect(ratio, closeTo(16 / 9, 0.0001), reason: '$orientation');
      }
    });

    test('landscape device normalizes portrait-shaped preview size', () {
      final ratio = resolveCameraPreviewAspectRatio(
        valueFor(
          previewSize: const Size(1080, 1920),
          orientation: DeviceOrientation.landscapeLeft,
        ),
      );
      expect(ratio, closeTo(16 / 9, 0.0001));
    });

    test('square sensor keeps 1:1 preview in both orientations', () {
      expect(
        resolveCameraPreviewAspectRatio(
          valueFor(previewSize: const Size(1080, 1080)),
        ),
        closeTo(1.0, 0.0001),
      );
      expect(
        resolveCameraPreviewAspectRatio(
          valueFor(
            previewSize: const Size(1080, 1080),
            orientation: DeviceOrientation.landscapeRight,
          ),
        ),
        closeTo(1.0, 0.0001),
      );
    });

    test('missing preview size falls back by device orientation', () {
      expect(
        resolveCameraPreviewAspectRatio(valueFor()),
        closeTo(9 / 16, 0.0001),
      );
      expect(
        resolveCameraPreviewAspectRatio(
          valueFor(orientation: DeviceOrientation.landscapeLeft),
        ),
        closeTo(16 / 9, 0.0001),
      );
    });
  });
}
