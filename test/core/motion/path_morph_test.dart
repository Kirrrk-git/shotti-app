import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:shotti_app/core/motion/path_morph.dart';
import 'package:shotti_app/core/widgets/mascot/shotti_silhouette.dart';

void main() {
  group('PathMorph', () {
    test('sample returns exact requested point count', () {
      final circle = Path()
        ..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 24));
      final pts = PathMorph.sample(circle, 120);
      expect(pts.length, 120);
    });

    test('lerp at 0 and 1 matches source and target bounds within 0.5 px', () {
      const n = 160;
      final source = Path()
        ..addArc(
          Rect.fromCircle(center: const Offset(100, 100), radius: 30),
          -math.pi / 2,
          2 * math.pi - 0.001,
        )
        ..close();
      final target = Path()..addRect(const Rect.fromLTWH(40, 40, 120, 120));

      final a = PathMorph.sample(source, n);
      final b = PathMorph.align(a, PathMorph.sample(target, n));

      final at0 = PathMorph.lerp(a, b, 0.0).getBounds();
      final at1 = PathMorph.lerp(a, b, 1.0).getBounds();
      final srcBounds = source.getBounds();
      final dstBounds = target.getBounds();

      expect((at0.left - srcBounds.left).abs(), lessThanOrEqualTo(0.5));
      expect((at0.right - srcBounds.right).abs(), lessThanOrEqualTo(0.5));
      expect((at0.top - srcBounds.top).abs(), lessThanOrEqualTo(0.5));
      expect((at0.bottom - srcBounds.bottom).abs(), lessThanOrEqualTo(0.5));

      expect((at1.left - dstBounds.left).abs(), lessThanOrEqualTo(0.5));
      expect((at1.right - dstBounds.right).abs(), lessThanOrEqualTo(0.5));
      expect((at1.top - dstBounds.top).abs(), lessThanOrEqualTo(0.5));
      expect((at1.bottom - dstBounds.bottom).abs(), lessThanOrEqualTo(0.5));
    });

    test('circle morphs cleanly into kShottiSilhouettePath', () {
      const n = 160;
      const targetRect = Rect.fromLTWH(20, 20, 132 * 1.15, 132);
      final ring = Path()
        ..addArc(
          Rect.fromCircle(center: targetRect.center, radius: 34),
          -math.pi / 2,
          2 * math.pi - 0.001,
        )
        ..close();
      final silhouette = PathMorph.transformPath(
        parseSvgPathData(kShottiSilhouettePath),
        kShottiViewBox,
        targetRect,
      );

      final src = PathMorph.sample(ring, n);
      final dst = PathMorph.align(src, PathMorph.sample(silhouette, n));

      final mid = PathMorph.lerp(src, dst, 0.5);
      final end = PathMorph.lerp(src, dst, 1.0);
      expect(mid.getBounds().width, greaterThan(40));
      expect(end.getBounds().height, greaterThan(80));
      expect(
        (end.getBounds().center - silhouette.getBounds().center).distance,
        lessThan(1.5),
      );
    });
  });
}
