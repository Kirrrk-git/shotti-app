import 'package:flutter/foundation.dart';

/// Lightweight representation of a subject segmentation confidence mask.
class SubjectMask {
  const SubjectMask({
    required this.width,
    required this.height,
    required this.confidences,
  });

  final int width;
  final int height;
  final Float32List confidences;

  /// Returns confidence in range [0.0, 1.0] at normalized coordinates [nx, ny].
  double sample(double nx, double ny) {
    if (width <= 0 || height <= 0) return 0.0;
    final px = (nx * width).round().clamp(0, width - 1);
    final py = (ny * height).round().clamp(0, height - 1);
    return confidences[py * width + px];
  }
}
