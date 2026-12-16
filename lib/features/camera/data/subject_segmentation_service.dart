import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart'
    as ml;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:shotti_app/features/camera/domain/subject_mask.dart';

/// On-device foreground subject segmentation backed by Google ML Kit.
///
/// Produces a normalized [SubjectMask] for prominent people, pets, and objects
/// on Android so Outline Mode can isolate the subject from background clutter.
/// Gracefully returns `null` on unsupported platforms, during first-run Play
/// Services model download, or when a scene has no distinct foreground subject.
class SubjectSegmentationService {
  SubjectSegmentationService._();

  static const int _maxInputLongEdge = 512;
  static const Duration _inferenceTimeout = Duration(seconds: 6);
  static const double _minForegroundRatio = 0.015;
  static const double _maxForegroundRatio = 0.88;

  static ml.SubjectSegmenter? _segmenter;

  static ml.SubjectSegmenter _getSegmenter() {
    return _segmenter ??= ml.SubjectSegmenter(
      options: ml.SubjectSegmenterOptions(
        enableForegroundBitmap: false,
        enableForegroundConfidenceMask: true,
        enableMultipleSubjects: ml.SubjectResultOptions(
          enableConfidenceMask: false,
          enableSubjectBitmap: false,
        ),
      ),
    );
  }

  /// Releases the cached native ML Kit segmenter if initialized.
  static Future<void> dispose() async {
    final active = _segmenter;
    _segmenter = null;
    if (active != null) {
      await active.close();
    }
  }

  /// Extracts a foreground [SubjectMask] from upright [rawBytes].
  ///
  /// Returns `null` when unavailable or when no clear foreground subject exists.
  static Future<SubjectMask?> segmentSubject(Uint8List rawBytes) async {
    if (kIsWeb || !Platform.isAndroid || rawBytes.isEmpty) {
      return null;
    }

    final prepared = await compute(_prepareSegmentationInput, rawBytes);
    if (prepared == null) return null;

    File? tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      tempFile = File(
        '${tempDir.path}${Platform.pathSeparator}shotti_seg_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await tempFile.writeAsBytes(prepared.jpegBytes, flush: true);

      final inputImage = ml.InputImage.fromFilePath(tempFile.path);
      final result = await _getSegmenter()
          .processImage(inputImage)
          .timeout(_inferenceTimeout);

      final rawMask = result.foregroundConfidenceMask;
      if (rawMask == null ||
          rawMask.length != prepared.width * prepared.height) {
        return null;
      }

      return buildUsableSubjectMask(
        width: prepared.width,
        height: prepared.height,
        rawConfidences: rawMask,
      );
    } catch (error) {
      debugPrint('Subject segmentation fallback to scene tracer: $error');
      return null;
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {
          // Ignore temporary file cleanup errors.
        }
      }
    }
  }

  /// Validates and packages a raw confidence buffer into a [SubjectMask].
  ///
  /// Rejects empty masks or near-full-frame masks (e.g., wide landscapes,
  /// clouds, or architecture) so those fall back to scene-agnostic tracing.
  @visibleForTesting
  static SubjectMask? buildUsableSubjectMask({
    required int width,
    required int height,
    required List<double> rawConfidences,
  }) {
    final total = width * height;
    if (width < 4 || height < 4 || rawConfidences.length != total) {
      return null;
    }

    final confidences = Float32List(total);
    var foregroundCount = 0;
    var peak = 0.0;

    for (var i = 0; i < total; i++) {
      final v = rawConfidences[i].clamp(0.0, 1.0);
      confidences[i] = v;
      if (v > peak) peak = v;
      if (v >= 0.45) foregroundCount++;
    }

    if (peak < 0.55) return null;
    final ratio = foregroundCount / total;
    if (ratio < _minForegroundRatio || ratio > _maxForegroundRatio) {
      return null;
    }

    return SubjectMask(width: width, height: height, confidences: confidences);
  }
}

class _PreparedSegmentationInput {
  const _PreparedSegmentationInput({
    required this.width,
    required this.height,
    required this.jpegBytes,
  });

  final int width;
  final int height;
  final Uint8List jpegBytes;
}

_PreparedSegmentationInput? _prepareSegmentationInput(Uint8List rawBytes) {
  var decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;

  // Bake EXIF orientation so mask dimensions align 1:1 with traceBlueprintOutline.
  decoded = img.bakeOrientation(decoded);
  if (decoded.width < 8 || decoded.height < 8) return null;

  if (decoded.width > SubjectSegmentationService._maxInputLongEdge ||
      decoded.height > SubjectSegmentationService._maxInputLongEdge) {
    decoded = decoded.width >= decoded.height
        ? img.copyResize(
            decoded,
            width: SubjectSegmentationService._maxInputLongEdge,
            interpolation: img.Interpolation.linear,
          )
        : img.copyResize(
            decoded,
            height: SubjectSegmentationService._maxInputLongEdge,
            interpolation: img.Interpolation.linear,
          );
  }

  // Composite over white if alpha exists before encoding upright JPEG.
  if (decoded.hasAlpha) {
    final rgb = img.Image(width: decoded.width, height: decoded.height);
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final p = decoded.getPixel(x, y);
        final a = p.a / 255.0;
        final r = (p.r * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        final g = (p.g * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        final b = (p.b * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        rgb.setPixelRgba(x, y, r, g, b, 255);
      }
    }
    decoded = rgb;
  }

  final jpegBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 92));
  return _PreparedSegmentationInput(
    width: math.max(1, decoded.width),
    height: math.max(1, decoded.height),
    jpegBytes: jpegBytes,
  );
}
