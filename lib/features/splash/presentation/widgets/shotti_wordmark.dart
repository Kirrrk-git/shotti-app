import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

/// Normalized geometric path definitions for Shotti's bold studio wordmark.
///
/// Normalized coordinate box spans `[0, emWidth] x [0, emHeight]` (`3.06 x 1.0`).
abstract final class ShottiWordmark {
  static const double emWidth = 3.06;
  static const double emHeight = 1.0;

  /// Normalized center and radius of the signature `'o'` optical ring glyph.
  static const Offset oCenterNorm = Offset(1.51, 0.56);
  static const double oRadiusNorm = 0.275;

  /// Normalized center and radius of the shutter-beat `'i'` dot.
  static const Offset iDotNorm = Offset(2.94, 0.13);
  static const double iDotRadiusNorm = 0.082;

  /// Bold geometric stroke weight relative to `emSize`.
  static const double strokeRatio = 0.168;

  /// Builds the six normalized glyph strokes (`s`, `h`, `o`, `t`, `t`, `i`).
  static List<WordmarkGlyph> buildNormalizedGlyphs() {
    return [
      WordmarkGlyph(char: 's', path: _buildS(), centerX: 0.29, staggerIndex: 2),
      WordmarkGlyph(char: 'h', path: _buildH(), centerX: 0.83, staggerIndex: 1),
      WordmarkGlyph(
        char: 'o',
        path: buildOPath(),
        centerX: oCenterNorm.dx,
        isO: true,
        staggerIndex: 0,
      ),
      WordmarkGlyph(
        char: 't',
        path: _buildT(stemX: 2.09, barLeft: 1.98, barRight: 2.21),
        centerX: 2.09,
        staggerIndex: 1,
      ),
      WordmarkGlyph(
        char: 't',
        path: _buildT(stemX: 2.50, barLeft: 2.39, barRight: 2.62),
        centerX: 2.50,
        staggerIndex: 2,
      ),
      WordmarkGlyph(
        char: 'i',
        path: _buildI(stemX: iDotNorm.dx),
        centerX: iDotNorm.dx,
        isI: true,
        staggerIndex: 3,
      ),
    ];
  }

  /// Normalized circular `'o'` optical contour.
  static Path buildOPath() {
    return Path()
      ..addOval(Rect.fromCircle(center: oCenterNorm, radius: oRadiusNorm));
  }

  static Path _buildS() {
    return Path()
      ..moveTo(0.45, 0.37)
      ..cubicTo(0.41, 0.28, 0.21, 0.26, 0.14, 0.37)
      ..cubicTo(0.08, 0.46, 0.16, 0.53, 0.30, 0.56)
      ..cubicTo(0.44, 0.59, 0.51, 0.66, 0.45, 0.76)
      ..cubicTo(0.39, 0.86, 0.18, 0.86, 0.11, 0.76);
  }

  static Path _buildH() {
    return Path()
      ..moveTo(0.66, 0.13)
      ..lineTo(0.66, 0.84)
      ..moveTo(0.66, 0.48)
      ..cubicTo(0.67, 0.29, 0.99, 0.28, 1.00, 0.48)
      ..lineTo(1.00, 0.84);
  }

  static Path _buildT({
    required double stemX,
    required double barLeft,
    required double barRight,
  }) {
    return Path()
      ..moveTo(stemX, 0.17)
      ..lineTo(stemX, 0.70)
      ..cubicTo(stemX, 0.81, stemX + 0.05, 0.85, stemX + 0.14, 0.82)
      ..moveTo(barLeft, 0.34)
      ..lineTo(barRight, 0.34);
  }

  static Path _buildI({required double stemX}) {
    return Path()
      ..moveTo(stemX, 0.84)
      ..lineTo(stemX, 0.34);
  }

  /// Extracts partial multi-subpath length up to `progress` (`0..1`).
  static Path extractTrimmedPath(Path path, double progress) {
    final double clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0.0) return Path();
    if (clamped >= 1.0) return Path.from(path);

    final List<PathMetric> metrics = path.computeMetrics().toList(
      growable: false,
    );
    if (metrics.isEmpty) return Path();

    final Path result = Path();
    if (metrics.length == 1) {
      final PathMetric metric = metrics.first;
      result.addPath(
        metric.extractPath(0.0, metric.length * clamped),
        Offset.zero,
      );
      return result;
    }

    final double stepDelay = 0.20 / metrics.length;
    for (var i = 0; i < metrics.length; i++) {
      final PathMetric metric = metrics[i];
      final double start = i * stepDelay;
      final double local = ((clamped - start) / (1.0 - start)).clamp(0.0, 1.0);
      if (local <= 0.0) continue;
      result.addPath(
        metric.extractPath(0.0, metric.length * local),
        Offset.zero,
      );
    }
    return result;
  }

  /// Scales and translates a normalized glyph [Path] into canvas coordinates.
  static Path scalePath(Path path, double emSize, Offset origin) {
    final Matrix4 matrix = Matrix4.identity()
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
    this.isO = false,
    this.isI = false,
    this.staggerIndex = 0,
  });

  final String char;
  final Path path;
  final double centerX;
  final bool isO;
  final bool isI;
  final int staggerIndex;
}
