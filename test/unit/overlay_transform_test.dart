import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

void main() {
  group('OverlayTransform Domain Unit Tests', () {
    test('Default values follow docs/DESIGN_SYSTEM.md specifications', () {
      const transform = OverlayTransform.initial;
      expect(transform.opacity, 0.35);
      expect(transform.scale, 1.0);
      expect(transform.normalizedOffset, Offset.zero);
      expect(transform.isFlippedHorizontally, isFalse);
      expect(transform.isLocked, isFalse);
      expect(transform.isVisible, isTrue);
    });

    test('Clamps opacity within [0.10, 1.00]', () {
      final transformLow = OverlayTransform.initial.copyWith(opacity: 0.02);
      expect(transformLow.opacity, 0.10);

      final transformHigh = OverlayTransform.initial.copyWith(opacity: 1.50);
      expect(transformHigh.opacity, 1.00);
    });

    test('Clamps scale within [0.40, 3.00]', () {
      final transformMin = OverlayTransform.initial.copyWith(scale: 0.1);
      expect(transformMin.scale, 0.4);

      final transformMax = OverlayTransform.initial.copyWith(scale: 5.0);
      expect(transformMax.scale, 3.0);
    });

    test('resetGeometry resets position and scale while preserving opacity and lock', () {
      final modified = OverlayTransform.initial.copyWith(
        opacity: 0.60,
        scale: 2.2,
        normalizedOffset: const Offset(0.5, -0.4),
        isFlippedHorizontally: true,
        isLocked: true,
      );

      final reset = modified.resetGeometry();
      expect(reset.scale, 1.0);
      expect(reset.normalizedOffset, Offset.zero);
      expect(reset.isFlippedHorizontally, isFalse);
      // Preserved attributes:
      expect(reset.opacity, 0.60);
      expect(reset.isLocked, isTrue);
    });

    test('Toggles flip, lock, and visibility cleanly', () {
      var transform = OverlayTransform.initial;

      transform = transform.copyWith(isFlippedHorizontally: true);
      expect(transform.isFlippedHorizontally, isTrue);

      transform = transform.copyWith(isLocked: true);
      expect(transform.isLocked, isTrue);

      transform = transform.copyWith(isVisible: false);
      expect(transform.isVisible, isFalse);
    });
  });
}
