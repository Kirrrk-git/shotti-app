import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/shell/presentation/widgets/intentional_page_scroll_physics.dart';

void main() {
  group('IntentionalPageScrollPhysics', () {
    const physics = IntentionalPageScrollPhysics(settledPage: 1, pageCount: 5);

    final metrics = FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 390.0 * 4,
      pixels: 390.0,
      viewportDimension: 390.0,
      axisDirection: AxisDirection.right,
      devicePixelRatio: 1.0,
    );

    test('enforces high drag threshold to prevent accidental inner swipes', () {
      expect(physics.dragStartDistanceMotionThreshold, 42.0);
      expect(physics.minFlingVelocity, 1150.0);
    });

    test('snaps back when slow drag is under 38% of viewport width', () {
      final slightRight = metrics.copyWith(pixels: 390.0 + 390.0 * 0.25);
      final slightLeft = metrics.copyWith(pixels: 390.0 - 390.0 * 0.28);

      expect(physics.computeTargetPixels(slightRight, 0.0), 390.0);
      expect(physics.computeTargetPixels(slightLeft, 0.0), 390.0);
    });

    test('advances cleanly when dragged past 38% commit threshold', () {
      final forwardPast = metrics.copyWith(pixels: 390.0 + 390.0 * 0.42);
      final backwardPast = metrics.copyWith(pixels: 390.0 - 390.0 * 0.42);

      expect(physics.computeTargetPixels(forwardPast, 0.0), 780.0);
      expect(physics.computeTargetPixels(backwardPast, 0.0), 0.0);
    });

    test(
      'requires deliberate fast velocity AND >=12% displacement on fling',
      () {
        final tinyDisplacement = metrics.copyWith(pixels: 390.0 + 390.0 * 0.08);
        final intentionalFling = metrics.copyWith(pixels: 390.0 + 390.0 * 0.16);

        expect(physics.computeTargetPixels(tinyDisplacement, 1500.0), 390.0);
        expect(physics.computeTargetPixels(intentionalFling, 1500.0), 780.0);
      },
    );
  });
}
