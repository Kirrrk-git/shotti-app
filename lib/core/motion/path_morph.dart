import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show Matrix4;

/// Arc-length sampling, winding alignment, and smooth path morphing between closed contours.
abstract final class PathMorph {
  /// Samples [count] evenly spaced points along the longest contour of [path].
  static List<Offset> sample(Path path, int count) {
    assert(count >= 3, 'PathMorph.sample requires at least 3 points');
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) {
      return List<Offset>.filled(count, Offset.zero);
    }

    // Prefer the longest contour if a path happens to contain multiple sub-paths.
    var primary = metrics.first;
    for (final m in metrics.skip(1)) {
      if (m.length > primary.length) primary = m;
    }

    final totalLength = primary.length;
    if (totalLength <= 1e-6) {
      final origin = primary.getTangentForOffset(0)?.position ?? Offset.zero;
      return List<Offset>.filled(count, origin);
    }

    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final distance = (i / count) * totalLength;
      final tangent = primary.getTangentForOffset(distance);
      points.add(tangent?.position ?? Offset.zero);
    }
    return points;
  }

  /// Rotates (and optionally reverses) [target] to minimize total squared distance to [source].
  static List<Offset> align(List<Offset> source, List<Offset> target) {
    assert(source.length == target.length);
    final n = source.length;
    if (n == 0) return target;

    double bestScore = double.infinity;
    int bestShift = 0;
    bool bestReversed = false;

    for (final reversed in [false, true]) {
      for (int shift = 0; shift < n; shift++) {
        double score = 0.0;
        for (int i = 0; i < n; i++) {
          final idx = reversed
              ? (n - 1 - ((i + shift) % n))
              : ((i + shift) % n);
          final dx = source[i].dx - target[idx].dx;
          final dy = source[i].dy - target[idx].dy;
          score += dx * dx + dy * dy;
          if (score >= bestScore) break;
        }
        if (score < bestScore) {
          bestScore = score;
          bestShift = shift;
          bestReversed = reversed;
        }
      }
    }

    return List<Offset>.generate(n, (i) {
      final idx = bestReversed
          ? (n - 1 - ((i + bestShift) % n))
          : ((i + bestShift) % n);
      return target[idx];
    });
  }

  /// Linearly interpolates between aligned point rings [a] and [b] at [t] and builds a smooth closed [Path].
  static Path lerp(List<Offset> a, List<Offset> b, double t) {
    assert(a.length == b.length);
    final n = a.length;
    if (n < 3) return Path();
    final clampedT = t.clamp(0.0, 1.0);

    final pts = List<Offset>.generate(
      n,
      (i) => Offset.lerp(a[i], b[i], clampedT)!,
    );

    final path = Path();
    final firstMid = Offset(
      (pts[n - 1].dx + pts[0].dx) * 0.5,
      (pts[n - 1].dy + pts[0].dy) * 0.5,
    );
    path.moveTo(firstMid.dx, firstMid.dy);
    for (int i = 0; i < n; i++) {
      final p0 = pts[i];
      final p1 = pts[(i + 1) % n];
      final mid = Offset((p0.dx + p1.dx) * 0.5, (p0.dy + p1.dy) * 0.5);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  /// Scales and centers [path] from [fromViewBox] into [targetRect] preserving aspect ratio (BoxFit.contain).
  static Path transformPath(Path path, Size fromViewBox, Rect targetRect) {
    final scale = math.min(
      targetRect.width / fromViewBox.width,
      targetRect.height / fromViewBox.height,
    );
    final dx =
        targetRect.left + (targetRect.width - fromViewBox.width * scale) * 0.5;
    final dy =
        targetRect.top + (targetRect.height - fromViewBox.height * scale) * 0.5;

    final matrix = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
    return path.transform(matrix.storage);
  }
}
