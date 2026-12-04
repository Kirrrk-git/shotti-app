import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:shotti_app/features/camera/domain/subject_mask.dart';

export 'package:shotti_app/features/camera/domain/subject_mask.dart';

/// Encapsulates parameters passed to the outline extraction isolate.
class OutlinePayload {
  const OutlinePayload({
    required this.bytes,
    this.minX,
    this.minY,
    this.maxX,
    this.maxY,
    this.maskWidth,
    this.maskHeight,
    this.maskConfidences,
  });

  final Uint8List bytes;
  final double? minX;
  final double? minY;
  final double? maxX;
  final double? maxY;
  final int? maskWidth;
  final int? maskHeight;
  final Float32List? maskConfidences;
}

/// High-precision edge and outline tracer for photographic references in Outline Mode.
///
/// Extracts genuine structural contours from luminance and chrominance channels
/// using color-aware Sobel gradients, directional non-maximum suppression (NMS),
/// adaptive percentile hysteresis thresholding, and connected-component noise
/// filtering inside a background isolate.
class ImageContourService {
  static final Map<String, Uint8List> _stencilCache = {};

  /// Clears in-memory stencil cache.
  static void clearCache() => _stencilCache.clear();

  static Future<Uint8List?> _loadRawBytes({
    String? filePath,
    String? assetPath,
  }) async {
    if (filePath != null && filePath.isNotEmpty) {
      final file = File(filePath);
      if (await file.exists()) {
        return file.readAsBytes();
      }
    }
    if (assetPath != null && assetPath.isNotEmpty) {
      final byteData = await rootBundle.load(assetPath);
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
    }
    return null;
  }

  /// Extracts a crisp, transparent contour-line PNG stencil matching the true
  /// edges and silhouettes of the reference image.
  static Future<Uint8List?> extractOutlineStencil({
    String? filePath,
    String? assetPath,
    Rect? subjectBounds,
    SubjectMask? subjectMask,
  }) async {
    final baseKey = filePath ?? assetPath ?? '';
    if (baseKey.isEmpty) return null;
    final boundsSuffix = subjectBounds != null
        ? '_b${subjectBounds.left.toStringAsFixed(2)}_${subjectBounds.top.toStringAsFixed(2)}_${subjectBounds.right.toStringAsFixed(2)}_${subjectBounds.bottom.toStringAsFixed(2)}'
        : '';
    final maskSuffix = subjectMask != null
        ? '_m${subjectMask.width}x${subjectMask.height}'
        : '';
    final key = 'contour_v8_$baseKey$boundsSuffix$maskSuffix';

    if (_stencilCache.containsKey(key)) {
      return _stencilCache[key];
    }

    try {
      final rawBytes = await _loadRawBytes(
        filePath: filePath,
        assetPath: assetPath,
      );
      if (rawBytes == null) return null;

      final payload = OutlinePayload(
        bytes: rawBytes,
        minX: subjectBounds?.left,
        minY: subjectBounds?.top,
        maxX: subjectBounds?.right,
        maxY: subjectBounds?.bottom,
        maskWidth: subjectMask?.width,
        maskHeight: subjectMask?.height,
        maskConfidences: subjectMask?.confidences,
      );

      final processed = await compute(_processOutlineIsolate, payload);
      if (processed != null) {
        _stencilCache[key] = processed;
      }
      return processed;
    } catch (e) {
      debugPrint('Error extracting outline stencil: $e');
      return null;
    }
  }

  /// Alias for backward compatibility with existing tests and callers.
  static Future<Uint8List?> extractEdgeStencil({
    String? filePath,
    String? assetPath,
    Rect? subjectBounds,
    SubjectMask? subjectMask,
  }) => extractOutlineStencil(
    filePath: filePath,
    assetPath: assetPath,
    subjectBounds: subjectBounds,
    subjectMask: subjectMask,
  );

  /// Separable 5-tap Gaussian [1, 4, 6, 4, 1] / 16 in floating point to remove
  /// sensor noise, wood grain, and JPEG macroblocks without uint8 quantization banding.
  static void _smoothGaussian5Float(
    Float32List plane,
    Float32List scratch,
    int width,
    int height,
  ) {
    // Horizontal pass
    for (var y = 0; y < height; y++) {
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final x0 = (x - 2).clamp(0, width - 1);
        final x1 = (x - 1).clamp(0, width - 1);
        final x3 = (x + 1).clamp(0, width - 1);
        final x4 = (x + 2).clamp(0, width - 1);
        scratch[row + x] =
            (plane[row + x0] +
                4.0 * plane[row + x1] +
                6.0 * plane[row + x] +
                4.0 * plane[row + x3] +
                plane[row + x4]) *
            0.0625;
      }
    }
    // Vertical pass
    for (var y = 0; y < height; y++) {
      final y0 = (y - 2).clamp(0, height - 1) * width;
      final y1 = (y - 1).clamp(0, height - 1) * width;
      final y2 = y * width;
      final y3 = (y + 1).clamp(0, height - 1) * width;
      final y4 = (y + 2).clamp(0, height - 1) * width;
      for (var x = 0; x < width; x++) {
        plane[y2 + x] =
            (scratch[y0 + x] +
                4.0 * scratch[y1 + x] +
                6.0 * scratch[y2 + x] +
                4.0 * scratch[y3 + x] +
                scratch[y4 + x]) *
            0.0625;
      }
    }
  }

  /// Background isolate: Float separable Gaussian -> rotation-invariant Scharr ->
  /// continuous bilinear NMS (1px ridge) -> adaptive hysteresis + speckle pruning ->
  /// clean anti-aliased line-art PNG on transparent canvas.
  static Uint8List? _processOutlineIsolate(OutlinePayload payload) {
    var decoded = img.decodeImage(payload.bytes);
    if (decoded == null) return null;

    // Ensure upright pixels matching Flutter Image.asset / Image.file rendering.
    decoded = img.bakeOrientation(decoded);

    const int maxDim = 520;
    if (decoded.width > maxDim || decoded.height > maxDim) {
      decoded = decoded.width >= decoded.height
          ? img.copyResize(
              decoded,
              width: maxDim,
              interpolation: img.Interpolation.linear,
            )
          : img.copyResize(
              decoded,
              height: maxDim,
              interpolation: img.Interpolation.linear,
            );
    }

    final width = decoded.width;
    final height = decoded.height;
    if (width < 6 || height < 6) return null;

    // Optional explicit neural segmentation mask from ML Kit
    final hasNeuralMask =
        payload.maskConfidences != null &&
        payload.maskWidth != null &&
        payload.maskHeight != null &&
        payload.maskWidth! > 0 &&
        payload.maskHeight! > 0;

    Uint8List? neuralMask;
    if (hasNeuralMask) {
      final mW = payload.maskWidth!;
      final mH = payload.maskHeight!;
      final confidences = payload.maskConfidences!;
      neuralMask = Uint8List(width * height);
      for (var y = 0; y < height; y++) {
        final my = ((y / height) * mH).round().clamp(0, mH - 1);
        for (var x = 0; x < width; x++) {
          final mx = ((x / width) * mW).round().clamp(0, mW - 1);
          if (confidences[my * mW + mx] >= 0.45) {
            neuralMask[y * width + x] = 1;
          }
        }
      }
    }

    // Extract floating-point Y (luma) + Cb + Cr planes to separate luminance
    // boundaries cleanly from isoluminant color contours without RGB overhead.
    final total = width * height;
    final yPlane = Float32List(total);
    final cbPlane = Float32List(total);
    final crPlane = Float32List(total);
    final scratch = Float32List(total);

    for (var y = 0; y < height; y++) {
      final rowOffset = y * width;
      for (var x = 0; x < width; x++) {
        final p = decoded.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final idx = rowOffset + x;
        yPlane[idx] = 0.299 * r + 0.587 * g + 0.114 * b;
        cbPlane[idx] = -0.1687 * r - 0.3313 * g + 0.500 * b;
        crPlane[idx] = 0.500 * r - 0.4187 * g - 0.0813 * b;
      }
    }

    // Two gentle floating-point separable Gaussian passes on larger photos suppress
    // fine grain/wood-table streaks cleanly while smaller inputs keep crisp shapes.
    final smoothingPasses = math.min(width, height) >= 200 ? 2 : 1;
    for (var pass = 0; pass < smoothingPasses; pass++) {
      _smoothGaussian5Float(yPlane, scratch, width, height);
      _smoothGaussian5Float(cbPlane, scratch, width, height);
      _smoothGaussian5Float(crPlane, scratch, width, height);
    }

    // 1. Rotation-invariant Scharr gradient ([3, 10, 3] / 16) across Y, Cb, Cr
    final gradMag = Float32List(total);
    final gradX = Float32List(total);
    final gradY = Float32List(total);

    double scharrX(Float32List p, int x, int y) {
      final t = (y - 1) * width;
      final m = y * width;
      final b = (y + 1) * width;
      return ((3.0 * p[t + x + 1] + 10.0 * p[m + x + 1] + 3.0 * p[b + x + 1]) -
              (3.0 * p[t + x - 1] + 10.0 * p[m + x - 1] + 3.0 * p[b + x - 1])) *
          0.0625;
    }

    double scharrY(Float32List p, int x, int y) {
      final t = (y - 1) * width;
      final b = (y + 1) * width;
      return ((3.0 * p[b + x - 1] + 10.0 * p[b + x] + 3.0 * p[b + x + 1]) -
              (3.0 * p[t + x - 1] + 10.0 * p[t + x] + 3.0 * p[t + x + 1])) *
          0.0625;
    }

    for (var y = 1; y < height - 1; y++) {
      final row = y * width;
      for (var x = 1; x < width - 1; x++) {
        final gxL = scharrX(yPlane, x, y);
        final gyL = scharrY(yPlane, x, y);
        var bestSq = gxL * gxL + gyL * gyL;
        var bestGx = gxL;
        var bestGy = gyL;

        final gxCb = scharrX(cbPlane, x, y) * 0.85;
        final gyCb = scharrY(cbPlane, x, y) * 0.85;
        final sqCb = gxCb * gxCb + gyCb * gyCb;
        if (sqCb > bestSq) {
          bestSq = sqCb;
          bestGx = gxCb;
          bestGy = gyCb;
        }

        final gxCr = scharrX(crPlane, x, y) * 0.85;
        final gyCr = scharrY(crPlane, x, y) * 0.85;
        final sqCr = gxCr * gxCr + gyCr * gyCr;
        if (sqCr > bestSq) {
          bestSq = sqCr;
          bestGx = gxCr;
          bestGy = gyCr;
        }

        final idx = row + x;
        gradMag[idx] = math.sqrt(bestSq);
        gradX[idx] = bestGx;
        gradY[idx] = bestGy;
      }
    }

    // 2. Continuous Bilinear Non-Maximum Suppression -> thin 1px curved ridges
    double sampleMag(double sx, double sy) {
      final ix = sx.floor().clamp(0, width - 2);
      final iy = sy.floor().clamp(0, height - 2);
      final fx = (sx - ix).clamp(0.0, 1.0);
      final fy = (sy - iy).clamp(0.0, 1.0);
      final i00 = iy * width + ix;
      final i10 = i00 + 1;
      final i01 = i00 + width;
      final i11 = i01 + 1;
      final top = gradMag[i00] + (gradMag[i10] - gradMag[i00]) * fx;
      final bot = gradMag[i01] + (gradMag[i11] - gradMag[i01]) * fx;
      return top + (bot - top) * fy;
    }

    final nms = Float32List(total);
    final hist = List<int>.filled(256, 0);
    var nonZeroCount = 0;

    for (var y = 2; y < height - 2; y++) {
      final row = y * width;
      for (var x = 2; x < width - 2; x++) {
        final idx = row + x;
        final m = gradMag[idx];
        if (m < 8.5) continue;

        final invM = 1.0 / m;
        final ux = gradX[idx] * invM;
        final uy = gradY[idx] * invM;

        final mPos = sampleMag(x + ux, y + uy);
        final mNeg = sampleMag(x - ux, y - uy);

        // Strict single-sided tie-break prevents double parallel contour walls.
        if (m >= mPos && m > mNeg) {
          nms[idx] = m;
          final bin = m.round().clamp(0, 255);
          hist[bin]++;
          nonZeroCount++;
        }
      }
    }

    // Compute adaptive hysteresis thresholds from clean structural ridge distribution
    double tHigh = 24.0;
    if (nonZeroCount > 0) {
      final targetRank = (nonZeroCount * 0.84).round();
      var acc = 0;
      for (var bin = 0; bin < 256; bin++) {
        acc += hist[bin];
        if (acc >= targetRank) {
          tHigh = bin.toDouble();
          break;
        }
      }
    }
    tHigh = tHigh.clamp(16.0, 56.0);
    final double tLow = math.max(9.0, tHigh * 0.42);

    // Optional pose envelope gently emphasizes subject region without creating any oval frame
    final hasPoseEnvelope =
        payload.minX != null &&
        payload.minY != null &&
        payload.maxX != null &&
        payload.maxY != null;
    final envMinX = hasPoseEnvelope
        ? ((payload.minX! - 0.14) * width).round().clamp(0, width - 1)
        : 0;
    final envMaxX = hasPoseEnvelope
        ? ((payload.maxX! + 0.14) * width).round().clamp(0, width - 1)
        : width - 1;
    final envMinY = hasPoseEnvelope
        ? ((payload.minY! - 0.14) * height).round().clamp(0, height - 1)
        : 0;
    final envMaxY = hasPoseEnvelope
        ? ((payload.maxY! + 0.14) * height).round().clamp(0, height - 1)
        : height - 1;

    // 3. Connected-component hysteresis edge tracing + texture clutter filtering
    final edgeStrength = Uint8List(total); // 0=none, 1=weak, 2=strong
    for (var y = 2; y < height - 2; y++) {
      final row = y * width;
      for (var x = 2; x < width - 2; x++) {
        final idx = row + x;
        if (neuralMask != null && neuralMask[idx] == 0) continue;

        final m = nms[idx];
        if (m <= 0) continue;

        var localHigh = tHigh;
        var localLow = tLow;
        if (hasNeuralMask) {
          localHigh *= 0.85;
          localLow *= 0.85;
        } else if (hasPoseEnvelope) {
          final insidePose =
              x >= envMinX && x <= envMaxX && y >= envMinY && y <= envMaxY;
          if (insidePose) {
            localHigh *= 0.85;
            localLow *= 0.85;
          } else {
            localHigh *= 1.50;
            localLow *= 1.65;
          }
        }

        if (m >= localHigh) {
          edgeStrength[idx] = 2;
        } else if (m >= localLow) {
          edgeStrength[idx] = 1;
        }
      }
    }

    final visited = Uint8List(total);
    final edgeCore = Uint8List(total);
    final queue = <int>[];
    final component = <int>[];
    final minChainLen = math.min(width, height) >= 200 ? 18 : 8;

    const dx8 = [-1, 0, 1, -1, 1, -1, 0, 1];
    const dy8 = [-1, -1, -1, 0, 0, 1, 1, 1];

    for (var i = 0; i < total; i++) {
      if (edgeStrength[i] != 2 || visited[i] == 1) continue;

      queue.clear();
      component.clear();
      visited[i] = 1;
      queue.add(i);
      var maxPeak = nms[i];

      var qHead = 0;
      while (qHead < queue.length) {
        final cur = queue[qHead++];
        component.add(cur);
        if (nms[cur] > maxPeak) maxPeak = nms[cur];
        final cx = cur % width;
        final cy = cur ~/ width;
        if (cx <= 1 || cx >= width - 2 || cy <= 1 || cy >= height - 2) continue;

        for (var k = 0; k < 8; k++) {
          final nIdx = (cy + dy8[k]) * width + (cx + dx8[k]);
          if (visited[nIdx] == 0 && edgeStrength[nIdx] > 0) {
            visited[nIdx] = 1;
            queue.add(nIdx);
          }
        }
      }

      // Discard textured micro-grain while preserving shorter high-contrast details (e.g. eyes/rims).
      final requiredLen = maxPeak >= tHigh * 1.45
          ? (minChainLen * 0.6).round()
          : minChainLen;
      if (component.length >= requiredLen) {
        for (final idx in component) {
          edgeCore[idx] = 1;
        }
      }
    }

    // If an explicit neural subject mask was passed, trace its clean outer silhouette
    if (neuralMask != null) {
      for (var y = 1; y < height - 1; y++) {
        final row = y * width;
        for (var x = 1; x < width - 1; x++) {
          final idx = row + x;
          if (neuralMask[idx] == 1) {
            if (neuralMask[idx - 1] == 0 ||
                neuralMask[idx + 1] == 0 ||
                neuralMask[idx - width] == 0 ||
                neuralMask[idx + width] == 0) {
              edgeCore[idx] = 1;
            }
          }
        }
      }
    }

    // 4. Render delicate anti-aliased white line-art PNG on transparent canvas
    final alphaBuf = Uint8List(total);
    for (var y = 1; y < height - 1; y++) {
      final row = y * width;
      for (var x = 1; x < width - 1; x++) {
        final idx = row + x;
        if (edgeCore[idx] == 1) {
          alphaBuf[idx] = 232;
          if (alphaBuf[idx - 1] < 64) alphaBuf[idx - 1] = 64;
          if (alphaBuf[idx + 1] < 64) alphaBuf[idx + 1] = 64;
          if (alphaBuf[idx - width] < 64) alphaBuf[idx - width] = 64;
          if (alphaBuf[idx + width] < 64) alphaBuf[idx + width] = 64;
        }
      }
    }

    final stencil = img.Image(width: width, height: height, numChannels: 4);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final a = alphaBuf[row + x];
        if (a > 0) {
          stencil.setPixelRgba(x, y, 255, 255, 255, a);
        } else {
          stencil.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(stencil));
  }

  /// Extracts a high-contrast silhouette outline mask.
  static Future<Uint8List?> extractSilhouetteMask({
    String? filePath,
    String? assetPath,
  }) async {
    final key = '${filePath ?? assetPath ?? ''}_silhouette_v2';
    if (key.isEmpty) return null;
    if (_stencilCache.containsKey(key)) {
      return _stencilCache[key];
    }

    try {
      final rawBytes = await _loadRawBytes(
        filePath: filePath,
        assetPath: assetPath,
      );
      if (rawBytes == null) return null;

      final processed = await compute(_processSilhouetteIsolate, rawBytes);
      if (processed != null) {
        _stencilCache[key] = processed;
      }
      return processed;
    } catch (e) {
      debugPrint('Error extracting silhouette: $e');
      return null;
    }
  }

  /// Background isolate: High-contrast silhouette mask.
  static Uint8List? _processSilhouetteIsolate(Uint8List bytes) {
    var decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    decoded = img.bakeOrientation(decoded);

    if (decoded.width > 380) {
      decoded = img.copyResize(decoded, width: 380);
    }

    final gray = img.grayscale(decoded);
    final stencil = img.Image(
      width: gray.width,
      height: gray.height,
      numChannels: 4,
    );

    var totalLum = 0;
    final totalPixels = gray.width * gray.height;
    for (var y = 0; y < gray.height; y++) {
      for (var x = 0; x < gray.width; x++) {
        totalLum += gray.getPixel(x, y).r.toInt();
      }
    }
    final avgLum = totalPixels > 0 ? (totalLum / totalPixels).round() : 128;
    final isDarkBg = avgLum < 128;

    for (var y = 0; y < gray.height; y++) {
      for (var x = 0; x < gray.width; x++) {
        final lum = gray.getPixel(x, y).r.toInt();
        final isForeground = isDarkBg
            ? lum > (avgLum + 20)
            : lum < (avgLum - 20);

        if (isForeground) {
          stencil.setPixelRgba(x, y, 255, 255, 255, 200);
        } else {
          stencil.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(stencil));
  }
}
