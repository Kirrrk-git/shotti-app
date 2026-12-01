import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show Matrix4;

/// Geometry and stroke helper for Shotti's custom rounded monoline wordmark.
///
/// All paths are defined in a normalized unit coordinate space where
/// width = [emWidth] (`3.04`) and height = `1.0` (`em`), with `"o"` centered
/// nearly symmetrically at `x = 1.50` so surrounding letters collapse cleanly
/// into the ring before it morphs into Shotti's silhouette.
abstract final class ShottiWordmark {
  static const double emWidth = 3.04;
  static const double emHeight = 1.0;

  /// Center of the geometric `'o'` ring in normalized em coordinates.
  static const Offset oCenterNorm = Offset(1.50, 0.56);
  static const double oRadiusNorm = 0.28;

  /// Center and radius of the `'i'` dot in normalized em coordinates.
  static const Offset iDotNorm = Offset(2.96, 0.13);
  static const double iDotRadiusNorm = 0.074;

  /// Recommended stroke thickness as a fraction of the rendered em height.
  static const double strokeRatio = 0.135;

  /// Returns the six letter glyphs (`s`, `h`, `o`, `t`, `t`, `i` stem) in normalized space.
  static List<WordmarkGlyph> buildNormalizedGlyphs() {
    final sPath = Path()
      ..moveTo(0.41, 0.37)
      ..cubicTo(0.35, 0.27, 0.16, 0.25, 0.07, 0.34)
      ..cubicTo(0.01, 0.41, 0.04, 0.50, 0.19, 0.54)
      ..lineTo(0.28, 0.56)
      ..cubicTo(0.42, 0.60, 0.45, 0.72, 0.37, 0.80)
      ..cubicTo(0.28, 0.88, 0.10, 0.86, 0.04, 0.75);

    final hPath = Path()
      ..moveTo(0.60, 0.07)
      ..lineTo(0.60, 0.84)
      ..moveTo(0.60, 0.50)
      ..cubicTo(0.60, 0.26, 1.04, 0.26, 1.04, 0.50)
      ..lineTo(1.04, 0.84);

    final oRect = Rect.fromCircle(center: oCenterNorm, radius: oRadiusNorm);
    final oPath = Path()
      ..addArc(oRect, -math.pi / 2, 2 * math.pi - 0.001)
      ..close();

    Path buildT(double x) {
      return Path()
        ..moveTo(x + 0.15, 0.11)
        ..lineTo(x + 0.15, 0.67)
        ..cubicTo(x + 0.15, 0.81, x + 0.22, 0.85, x + 0.33, 0.83)
        ..moveTo(x, 0.34)
        ..lineTo(x + 0.32, 0.34);
    }

    final t1Path = buildT(1.94);
    final t2Path = buildT(2.41);

    final iStemPath = Path()
      ..moveTo(2.96, 0.34)
      ..lineTo(2.96, 0.84);

    return [
      WordmarkGlyph(
        char: 's',
        path: sPath,
        centerX: 0.23,
        isO: false,
        isI: false,
      ),
      WordmarkGlyph(
        char: 'h',
        path: hPath,
        centerX: 0.82,
        isO: false,
        isI: false,
      ),
      WordmarkGlyph(
        char: 'o',
        path: oPath,
        centerX: 1.50,
        isO: true,
        isI: false,
      ),
      WordmarkGlyph(
        char: 't',
        path: t1Path,
        centerX: 2.10,
        isO: false,
        isI: false,
      ),
      WordmarkGlyph(
        char: 't',
        path: t2Path,
        centerX: 2.57,
        isO: false,
        isI: false,
      ),
      WordmarkGlyph(
        char: 'i',
        path: iStemPath,
        centerX: 2.96,
        isO: false,
        isI: true,
      ),
    ];
  }

  /// Extracts [progress] (`0.0..1.0`) of all sub-contours inside [path].
  static Path extractTrimmedPath(Path path, double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.0) return Path();
    if (p >= 1.0) return path;

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return Path();

    final totalLength = metrics.fold<double>(0.0, (sum, m) => sum + m.length);
    if (totalLength <= 1e-6) return Path();

    var remaining = totalLength * p;
    final out = Path();
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final take = math.min(metric.length, remaining);
      out.addPath(metric.extractPath(0.0, take), Offset.zero);
      remaining -= take;
    }
    return out;
  }

  /// Scales a normalized path by [emSize] and shifts by [origin].
  static Path scalePath(Path path, double emSize, Offset origin) {
    final matrix = Matrix4.identity()
      ..translateByDouble(origin.dx, origin.dy, 0.0, 1.0)
      ..scaleByDouble(emSize, emSize, 1.0, 1.0);
    return path.transform(matrix.storage);
  }
}

class WordmarkGlyph {
  const WordmarkGlyph({
    required this.char,
    required this.path,
    required this.centerX,
    required this.isO,
    required this.isI,
  });

  final String char;
  final Path path;
  final double centerX;
  final bool isO;
  final bool isI;
}
