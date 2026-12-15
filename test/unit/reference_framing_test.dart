import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';

void main() {
  group('ReferenceFramingSpec', () {
    test('fromOverlay copies geometry and ignores opacity/display mode', () {
      const transform = OverlayTransform(
        opacity: 0.25,
        scale: 1.4,
        normalizedOffset: Offset(0.15, -0.3),
        isFlippedHorizontally: true,
        displayMode: OverlayDisplayMode.outline,
      );

      final spec = ReferenceFramingSpec.fromOverlay(
        transform,
        coverFill: false,
      );

      expect(spec.scale, 1.4);
      expect(spec.normalizedOffset, const Offset(0.15, -0.3));
      expect(spec.isFlippedHorizontally, isTrue);
      expect(spec.coverFill, isFalse);
      expect(
        spec,
        const ReferenceFramingSpec(
          scale: 1.4,
          normalizedOffset: Offset(0.15, -0.3),
          isFlippedHorizontally: true,
          coverFill: false,
        ),
      );
    });
  });

  group('resolveReferenceFramePlacement', () {
    const frame = Size(300, 400); // 3:4 portrait frame
    const tallRefAspect = 1080 / 1920; // 0.5625

    test('coverFill expands reference to cover frame and crop overflow', () {
      final placement = resolveReferenceFramePlacement(
        frameSize: frame,
        referenceAspectRatio: tallRefAspect,
        spec: const ReferenceFramingSpec(scale: 1.0, coverFill: true),
      );

      expect(placement.fitRect.width, closeTo(300, 0.001));
      expect(placement.fitRect.height, closeTo(300 / tallRefAspect, 0.001));
      expect(placement.fitRect.center, const Offset(150, 200));
      expect(placement.pixelOffset, Offset.zero);
    });

    test('contain fits full reference inside frame with centered margins', () {
      final placement = resolveReferenceFramePlacement(
        frameSize: frame,
        referenceAspectRatio: tallRefAspect,
        spec: const ReferenceFramingSpec(scale: 1.0, coverFill: false),
      );

      expect(placement.fitRect.height, closeTo(400, 0.001));
      expect(placement.fitRect.width, closeTo(400 * tallRefAspect, 0.001));
      expect(placement.fitRect.center, const Offset(150, 200));
    });

    test(
      'converts normalized offset to pixels and applies flip scale sign',
      () {
        final placement = resolveReferenceFramePlacement(
          frameSize: frame,
          referenceAspectRatio: tallRefAspect,
          spec: const ReferenceFramingSpec(
            scale: 1.5,
            normalizedOffset: Offset(0.2, -0.4),
            isFlippedHorizontally: true,
            coverFill: true,
          ),
        );

        expect(placement.pixelOffset.dx, closeTo(30, 0.001));
        expect(placement.pixelOffset.dy, closeTo(-80, 0.001));
        expect(placement.scale, 1.5);
        expect(placement.scaleX, -1.5);
      },
    );

    test('landscape frame covers full width for tall reference', () {
      final placement = resolveReferenceFramePlacement(
        frameSize: const Size(400, 300),
        referenceAspectRatio: tallRefAspect,
        spec: const ReferenceFramingSpec(scale: 1.0, coverFill: true),
      );

      expect(placement.fitRect.width, closeTo(400, 0.001));
      expect(placement.fitRect.height, closeTo(400 / tallRefAspect, 0.001));
      expect(placement.fitRect.center, const Offset(200, 150));
    });

    test('returns zero placement for empty frame', () {
      final placement = resolveReferenceFramePlacement(
        frameSize: Size.zero,
        referenceAspectRatio: tallRefAspect,
        spec: ReferenceFramingSpec.initial,
      );

      expect(placement.fitRect, Rect.zero);
      expect(placement.pixelOffset, Offset.zero);
    });
  });

  group('fitFrameToAspectRatio', () {
    test('limits width for tall aspect inside wide slot', () {
      final size = fitFrameToAspectRatio(
        available: const Size(300, 400),
        aspectRatio: 9 / 16,
      );

      expect(size.height, closeTo(400, 0.001));
      expect(size.width, closeTo(225, 0.001));
    });

    test('limits height for wide aspect inside tall slot', () {
      final size = fitFrameToAspectRatio(
        available: const Size(300, 400),
        aspectRatio: 4 / 3,
      );

      expect(size.width, closeTo(300, 0.001));
      expect(size.height, closeTo(225, 0.001));
    });
  });
}
