import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:shotti_app/features/camera/domain/subject_mask.dart';

/// Pure-Dart vector blueprint outline tracer for photographic references.
///
/// Supports optional [subjectMask] gating (from on-device ML segmentation) to
/// isolate foreground subjects and suppress background clutter, while falling
/// back seamlessly to the scene-agnostic pipeline for landscapes, clouds,
/// architecture, or when no mask is provided:
/// 1. Decode upright and downsample to a bounded working resolution.
/// 2. Edge-preserving guided-filter smoothing removes grain and texture.
/// 3. Multi-channel Scharr gradients feed a structure tensor (reinforced on
///    low-contrast subject boundaries and gated outside [subjectMask] when
///    present).
/// 4. Bilinear non-maximum suppression, adaptive hysteresis, and component
///    pruning produce a thin single-pixel ridge map.
/// 5. Ridge pixels are linked into contour chains, simplified with
///    Ramer-Douglas-Peucker, corner-preserved, and smoothed with Chaikin
///    subdivision into vector polylines.
/// 6. Polylines render as anti-aliased constant-width capsule strokes with a
///    subtle primary/detail line-weight hierarchy on a transparent canvas.
Uint8List? traceBlueprintOutline(Uint8List bytes, {SubjectMask? subjectMask}) {
  // Detection grid bound keeps CPU time and memory predictable on phones.
  const int maxDim = 760;
  // Vector strokes render at 2x detection resolution for crisp phone output.
  const int renderScale = 2;
  // Guided-filter strength preserves real pose, object, and scene details while
  // flattening grain, fabric weave, and low-contrast surface texture.
  const double guidedEpsY = 420.0;
  const double guidedEpsC = 600.0;
  const double coherenceFloor = 0.20;
  const double ridgePercentile = 0.84;
  const double highThresholdMin = 16.0;
  const double highThresholdMax = 82.0;
  const double lowThresholdRatio = 0.38;
  const double minComponentPct = 0.020;
  const double minChainPct = 0.006;
  const double maxCoreCoverage = 0.024;
  const double rdpEpsilon = 0.80;

  var decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Upright pixels matching Flutter Image.asset / Image.file rendering.
  decoded = img.bakeOrientation(decoded);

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

  final int width = decoded.width;
  final int height = decoded.height;
  if (width < 6 || height < 6) return null;

  final int total = width * height;
  final bool hasAlpha = decoded.hasAlpha;

  // Extract floating-point Y (luma) + Cb + Cr planes. Transparent regions are
  // composited over white so alpha edges do not create phantom outlines.
  final yPlane = Float32List(total);
  final cbPlane = Float32List(total);
  final crPlane = Float32List(total);

  for (var y = 0; y < height; y++) {
    final rowOffset = y * width;
    for (var x = 0; x < width; x++) {
      final pixel = decoded.getPixel(x, y);
      double r = pixel.r.toDouble();
      double g = pixel.g.toDouble();
      double b = pixel.b.toDouble();
      if (hasAlpha) {
        final alpha = pixel.a / 255.0;
        if (alpha < 1.0) {
          r = r * alpha + 255.0 * (1.0 - alpha);
          g = g * alpha + 255.0 * (1.0 - alpha);
          b = b * alpha + 255.0 * (1.0 - alpha);
        }
      }
      final idx = rowOffset + x;
      yPlane[idx] = 0.299 * r + 0.587 * g + 0.114 * b;
      cbPlane[idx] = -0.1687 * r - 0.3313 * g + 0.500 * b;
      crPlane[idx] = 0.500 * r - 0.4187 * g - 0.0813 * b;
    }
  }

  // 1. Edge-preserving guided-filter smoothing. Keeps genuine object
  // boundaries while flattening grain, wood texture, and fabric noise.
  final guideA = Float32List(total);
  final guideB = Float32List(total);
  final integral1 = Float64List((width + 1) * (height + 1));
  final integral2 = Float64List((width + 1) * (height + 1));

  final int smoothRadius = math.min(width, height) >= 240 ? 5 : 2;
  _guidedSmoothPlane(
    yPlane,
    guideA,
    guideB,
    integral1,
    integral2,
    width,
    height,
    smoothRadius,
    guidedEpsY,
  );
  _guidedSmoothPlane(
    cbPlane,
    guideA,
    guideB,
    integral1,
    integral2,
    width,
    height,
    smoothRadius,
    guidedEpsC,
  );
  _guidedSmoothPlane(
    crPlane,
    guideA,
    guideB,
    integral1,
    integral2,
    width,
    height,
    smoothRadius,
    guidedEpsC,
  );
  guideA.fillRange(0, total, 0);
  guideB.fillRange(0, total, 0);

  // 2. Multi-channel Scharr gradients accumulated into a structure tensor.
  final tensorXX = Float32List(total);
  final tensorXY = Float32List(total);
  final tensorYY = Float32List(total);

  _accumulateStructureTensor(
    yPlane,
    1.0,
    tensorXX,
    tensorXY,
    tensorYY,
    width,
    height,
  );
  _accumulateStructureTensor(
    cbPlane,
    0.55,
    tensorXX,
    tensorXY,
    tensorYY,
    width,
    height,
  );
  _accumulateStructureTensor(
    crPlane,
    0.55,
    tensorXX,
    tensorXY,
    tensorYY,
    width,
    height,
  );

  // Light Gaussian integration of the tensor for coherent local orientation.
  final tensorScratch = Float32List(total);
  _smoothGaussian3Float(tensorXX, tensorScratch, width, height);
  _smoothGaussian3Float(tensorXY, tensorScratch, width, height);
  _smoothGaussian3Float(tensorYY, tensorScratch, width, height);
  tensorScratch.fillRange(0, total, 0);

  // Optional ML subject-mask gating: reinforce low-contrast subject edges
  // where photo gradients fade, keep crisp photo edges intact, and suppress
  // background clutter outside the subject boundary.
  final bool hasMask = _isUsableSubjectMask(subjectMask);
  var subjectArea = total;
  if (hasMask) {
    final maskPlane = _sampleSubjectMaskPlane(subjectMask!, width, height);
    _smoothGaussian3Float(maskPlane, tensorScratch, width, height);
    _smoothGaussian3Float(maskPlane, tensorScratch, width, height);

    subjectArea = 0;
    for (var i = 0; i < total; i++) {
      if (maskPlane[i] >= 0.45) subjectArea++;
    }

    final dilatedMask = _maxFilter2D(
      maskPlane,
      tensorScratch,
      width,
      height,
      5,
    );
    final photoMag = Float32List(total);
    for (var i = 0; i < total; i++) {
      final jxx = tensorXX[i];
      final jxy = tensorXY[i];
      final jyy = tensorYY[i];
      final trace = jxx + jyy;
      final diff = jxx - jyy;
      final disc = math.sqrt(diff * diff + 4.0 * jxy * jxy);
      final lambda1 = 0.5 * (trace + disc);
      photoMag[i] = math.sqrt(math.max(0.0, lambda1));
    }
    final photoLocalMax = _maxFilter2D(
      photoMag,
      tensorScratch,
      width,
      height,
      2,
    );

    final maskScaled = Float32List(total);
    for (var i = 0; i < total; i++) {
      maskScaled[i] = maskPlane[i] * 107.0;
    }
    final maskXX = Float32List(total);
    final maskXY = Float32List(total);
    final maskYY = Float32List(total);
    _accumulateStructureTensor(
      maskScaled,
      1.0,
      maskXX,
      maskXY,
      maskYY,
      width,
      height,
    );
    _smoothGaussian3Float(maskXX, tensorScratch, width, height);
    _smoothGaussian3Float(maskXY, tensorScratch, width, height);
    _smoothGaussian3Float(maskYY, tensorScratch, width, height);

    for (var i = 0; i < total; i++) {
      if (dilatedMask[i] < 0.20) {
        tensorXX[i] = 0.0;
        tensorXY[i] = 0.0;
        tensorYY[i] = 0.0;
        continue;
      }
      // Prefer crisp photo boundaries; fill low-contrast subject edges with mask.
      final maskBlend = 1.0 - (photoLocalMax[i] / 42.0).clamp(0.0, 0.90);
      final gate = maskPlane[i] >= 0.18
          ? 1.0
          : (dilatedMask[i] / 0.40).clamp(0.0, 1.0);
      tensorXX[i] = (tensorXX[i] + maskBlend * maskXX[i]) * gate * gate;
      tensorXY[i] = (tensorXY[i] + maskBlend * maskXY[i]) * gate * gate;
      tensorYY[i] = (tensorYY[i] + maskBlend * maskYY[i]) * gate * gate;
    }
    tensorScratch.fillRange(0, total, 0);
  }

  // Collapse the tensor into gradient magnitude (coherence-weighted) and unit
  // gradient direction. Reuses tensor buffers in place.
  for (var i = 0; i < total; i++) {
    final jxx = tensorXX[i];
    final jxy = tensorXY[i];
    final jyy = tensorYY[i];
    final trace = jxx + jyy;
    final diff = jxx - jyy;
    final disc = math.sqrt(diff * diff + 4.0 * jxy * jxy);
    final lambda1 = 0.5 * (trace + disc);
    final lambda2 = 0.5 * (trace - disc);
    final coherence = lambda1 > 1e-5
        ? ((lambda1 - lambda2) / lambda1).clamp(0.0, 1.0)
        : 0.0;
    final magnitude =
        math.sqrt(math.max(0.0, lambda1)) *
        (coherenceFloor + (1.0 - coherenceFloor) * coherence);
    final theta = 0.5 * math.atan2(2.0 * jxy, jxx - jyy);
    tensorXX[i] = magnitude;
    tensorXY[i] = math.cos(theta);
    tensorYY[i] = math.sin(theta);
  }
  final gradMag = tensorXX;
  final gradDirX = tensorXY;
  final gradDirY = tensorYY;

  // 3. Subpixel bilinear non-maximum suppression -> single-pixel ridges.
  final nms = Float32List(total);
  final int border = 2;
  final double sampleEps = 1e-6;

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
    final bottom = gradMag[i01] + (gradMag[i11] - gradMag[i01]) * fx;
    return top + (bottom - top) * fy;
  }

  final hist = List<int>.filled(256, 0);
  var ridgeCount = 0;

  for (var y = border; y < height - border; y++) {
    final row = y * width;
    for (var x = border; x < width - border; x++) {
      final idx = row + x;
      final m = gradMag[idx];
      if (m < 4.0) continue;

      final ux = gradDirX[idx];
      final uy = gradDirY[idx];
      if (ux.abs() < sampleEps && uy.abs() < sampleEps) continue;

      final mPos = sampleMag(x + ux, y + uy);
      final mNeg = sampleMag(x - ux, y - uy);
      // Strict single-sided tie-break prevents double parallel ridges.
      if (m >= mPos && m > mNeg) {
        nms[idx] = m;
        final bin = m.floor().clamp(0, 255);
        hist[bin]++;
        ridgeCount++;
      }
    }
  }

  // 4. Adaptive percentile hysteresis thresholds.
  var highThreshold = 24.0;
  if (ridgeCount > 0) {
    final targetRank = (ridgeCount * ridgePercentile).round();
    var accumulated = 0;
    for (var bin = 0; bin < 256; bin++) {
      accumulated += hist[bin];
      if (accumulated >= targetRank) {
        highThreshold = bin.toDouble();
        break;
      }
    }
  }
  highThreshold = highThreshold.clamp(highThresholdMin, highThresholdMax);
  final double lowThreshold = math.max(6.0, highThreshold * lowThresholdRatio);

  // Connected-component hysteresis + texture clutter pruning.
  final edgeStrength = Uint8List(total); // 0 none, 1 weak, 2 strong
  for (var y = border; y < height - border; y++) {
    final row = y * width;
    for (var x = border; x < width - border; x++) {
      final idx = row + x;
      final m = nms[idx];
      if (m >= highThreshold) {
        edgeStrength[idx] = 2;
      } else if (m >= lowThreshold) {
        edgeStrength[idx] = 1;
      }
    }
  }

  const dx8 = [-1, 0, 1, -1, 1, -1, 0, 1];
  const dy8 = [-1, -1, -1, 0, 0, 1, 1, 1];

  final visited = Uint8List(total);
  final edgeCore = Uint8List(total);
  final queue = <int>[];
  final component = <int>[];
  final int minDimension = math.min(width, height);
  final int minComponentPixels = math.max(
    hasMask ? 4 : 5,
    (minDimension * (hasMask ? 0.015 : minComponentPct)).round(),
  );
  final candidates = <_OutlineCandidate>[];

  for (var i = 0; i < total; i++) {
    if (edgeStrength[i] != 2 || visited[i] == 1) continue;

    queue.clear();
    component.clear();
    visited[i] = 1;
    queue.add(i);

    var head = 0;
    var peakStrength = nms[i];
    while (head < queue.length) {
      final cur = queue[head++];
      component.add(cur);
      if (nms[cur] > peakStrength) peakStrength = nms[cur];
      final cx = cur % width;
      final cy = cur ~/ width;
      if (cx <= border ||
          cx >= width - border - 1 ||
          cy <= border ||
          cy >= height - border - 1) {
        continue;
      }
      for (var k = 0; k < 8; k++) {
        final nIdx = (cy + dy8[k]) * width + (cx + dx8[k]);
        if (visited[nIdx] == 0 && edgeStrength[nIdx] > 0) {
          visited[nIdx] = 1;
          queue.add(nIdx);
        }
      }
    }

    final requiredLength = peakStrength >= highThreshold * 1.5
        ? math.max(4, (minComponentPixels * 0.6).round())
        : minComponentPixels;
    if (component.length >= requiredLength) {
      candidates.add(
        _OutlineCandidate(
          pixels: List<int>.of(component),
          peakStrength: peakStrength,
        ),
      );
    }
  }

  // Rank components by salience (length x peak contrast) and cap total ridge
  // coverage so high-texture scenes (foliage, wood grain, street clutter) stay
  // clean without pruning small high-contrast details in simpler scenes.
  if (candidates.isNotEmpty) {
    candidates.sort((a, b) {
      final bScore = b.pixels.length * b.peakStrength;
      final aScore = a.pixels.length * a.peakStrength;
      return bScore.compareTo(aScore);
    });
    final int maxCorePixels = hasMask
        ? math
              .max(
                (subjectArea * 0.25).round(),
                math.max(256, (total * maxCoreCoverage).round()),
              )
              .clamp(256, math.max(256, (total * 0.04).round()))
        : math.max(64, (total * maxCoreCoverage).round());
    var usedCorePixels = 0;
    for (final candidate in candidates) {
      final length = candidate.pixels.length;
      if (usedCorePixels > 0 && usedCorePixels + length > maxCorePixels) {
        if (usedCorePixels >= maxCorePixels) break;
        continue;
      }
      for (final idx in candidate.pixels) {
        edgeCore[idx] = 1;
      }
      usedCorePixels += length;
    }
  }

  // 5. Link ridge pixels into ordered contour chains.
  visited.fillRange(0, total, 0);

  bool hasEdgeAt(int x, int y) =>
      x >= 0 &&
      x < width &&
      y >= 0 &&
      y < height &&
      edgeCore[y * width + x] == 1;

  int edgeDegree(int idx) {
    final x = idx % width;
    final y = idx ~/ width;
    if (x <= 0 || x >= width - 1 || y <= 0 || y >= height - 1) return 0;
    var degree = 0;
    for (var k = 0; k < 8; k++) {
      if (hasEdgeAt(x + dx8[k], y + dy8[k])) degree++;
    }
    return degree;
  }

  _RawOutlineChain traceChain(int start) {
    final pixels = <int>[start];
    visited[start] = 1;
    var current = start;
    var closed = false;
    var sumStrength = nms[start];
    var peakStrength = nms[start];

    while (true) {
      final cx = current % width;
      final cy = current ~/ width;

      // Reference direction from a short span back to keep corners natural
      // and avoid diagonal shortcuts in small 2x2 clusters.
      double refX = 0.0;
      double refY = 0.0;
      if (pixels.length >= 4) {
        final ref = pixels[pixels.length - 4];
        final rx = (cx - ref % width).toDouble();
        final ry = (cy - ref ~/ width).toDouble();
        final len = math.sqrt(rx * rx + ry * ry);
        if (len > 1e-6) {
          refX = rx / len;
          refY = ry / len;
        }
      } else if (pixels.length >= 2) {
        final prev = pixels[pixels.length - 2];
        final rx = (cx - prev % width).toDouble();
        final ry = (cy - prev ~/ width).toDouble();
        final len = math.sqrt(rx * rx + ry * ry);
        if (len > 1e-6) {
          refX = rx / len;
          refY = ry / len;
        }
      }

      var bestNext = -1;
      var bestScore = -3.0;
      if (cx > 0 && cx < width - 1 && cy > 0 && cy < height - 1) {
        for (var k = 0; k < 8; k++) {
          final nx = cx + dx8[k];
          final ny = cy + dy8[k];
          final nIdx = ny * width + nx;
          if (visited[nIdx] != 0 || edgeCore[nIdx] == 0) continue;

          final double stepLen = (dx8[k] == 0 || dy8[k] == 0)
              ? 1.0
              : 1.41421356;
          double score;
          if (refX == 0.0 && refY == 0.0) {
            // Prefer cardinal steps when no direction is known yet.
            score = 1.0 / stepLen;
          } else {
            score = (dx8[k] * refX + dy8[k] * refY) / stepLen;
          }
          // Mild preference for cardinal steps on ties.
          if (stepLen == 1.0) score += 0.02;

          if (score > bestScore) {
            bestScore = score;
            bestNext = nIdx;
          }
        }
      }

      if (bestNext == -1) {
        if (start != current &&
            pixels.length >= 4 &&
            (current % width - start % width).abs() <= 1 &&
            (current ~/ width - start ~/ width).abs() <= 1) {
          closed = true;
        }
        break;
      }

      visited[bestNext] = 1;
      pixels.add(bestNext);
      sumStrength += nms[bestNext];
      if (nms[bestNext] > peakStrength) peakStrength = nms[bestNext];
      current = bestNext;
    }

    return _RawOutlineChain(
      pixels: pixels,
      closed: closed,
      meanStrength: sumStrength / pixels.length,
      peakStrength: peakStrength,
    );
  }

  final rawChains = <_RawOutlineChain>[];
  final int minChainPixels = math.max(4, (minDimension * minChainPct).round());

  // Endpoints first so open contours follow their natural path, then
  // remaining loops and branches.
  for (var i = 0; i < total; i++) {
    if (edgeCore[i] == 0 || visited[i] != 0) continue;
    if (edgeDegree(i) > 1) continue;
    final chain = traceChain(i);
    if (chain.pixels.length >= minChainPixels) rawChains.add(chain);
  }
  for (var i = 0; i < total; i++) {
    if (edgeCore[i] == 0 || visited[i] != 0) continue;
    final chain = traceChain(i);
    if (chain.pixels.length >= minChainPixels) rawChains.add(chain);
  }

  final int outputWidth = width * renderScale;
  final int outputHeight = height * renderScale;

  if (rawChains.isEmpty) {
    return _encodeTransparentPng(outputWidth, outputHeight);
  }

  // 6. Vectorize each chain into smooth, simplified polylines.
  final double unit = (minDimension / 520.0).clamp(0.7, 1.4);
  final double primaryWidth = 2.15 * unit;
  final double detailWidth = 1.35 * unit;
  final int primaryMinLength = math.max(
    minChainPixels * 2,
    (minDimension * 0.09).round(),
  );

  final coverage = Float32List(outputWidth * outputHeight);
  var renderedChains = 0;

  for (final chain in rawChains) {
    final pixels = chain.pixels;
    final int count = pixels.length;
    final points = List<_OutlinePoint>.generate(count, (i) {
      final idx = pixels[i];
      return _OutlinePoint((idx % width) + 0.5, (idx ~/ width) + 0.5);
    }, growable: false);

    final smoothed = _smoothPixelChain(points, chain.closed);
    final simplified = _simplifyRdp(smoothed, rdpEpsilon, closed: chain.closed);
    if (simplified.length < 2) continue;

    final strokes = _buildSmoothPath(simplified, closed: chain.closed);
    if (strokes.points.length < 2) continue;

    final bool primary =
        count >= primaryMinLength &&
        (chain.meanStrength >= highThreshold * 1.02 ||
            chain.peakStrength >= highThreshold * 1.35);
    final double strokeWidth = primary ? primaryWidth : detailWidth;
    _drawPolyline(
      coverage,
      outputWidth,
      outputHeight,
      strokes.points,
      strokeWidth * 0.5,
      closed: strokes.closed,
      scale: renderScale.toDouble(),
    );
    renderedChains++;
  }

  if (renderedChains == 0) {
    return _encodeTransparentPng(outputWidth, outputHeight);
  }

  // 7. Encode transparent white-ink PNG. RGB is white; the UI tints via srcIn.
  final outputTotal = outputWidth * outputHeight;
  final rgba = Uint8List(outputTotal * 4);
  for (var i = 0; i < outputTotal; i++) {
    final cov = coverage[i];
    if (cov <= 0.002) continue;
    final alpha = (cov * 255.0).round().clamp(0, 255);
    if (alpha == 0) continue;
    final o = i * 4;
    rgba[o] = 255;
    rgba[o + 1] = 255;
    rgba[o + 2] = 255;
    rgba[o + 3] = alpha;
  }

  final stencil = img.Image.fromBytes(
    width: outputWidth,
    height: outputHeight,
    bytes: rgba.buffer,
    numChannels: 4,
  );
  return Uint8List.fromList(img.encodePng(stencil));
}

bool _isUsableSubjectMask(SubjectMask? mask) {
  if (mask == null || mask.width < 4 || mask.height < 4) return false;
  final total = mask.width * mask.height;
  if (mask.confidences.length != total) return false;
  var fg = 0;
  var peak = 0.0;
  for (var i = 0; i < total; i++) {
    final v = mask.confidences[i];
    if (v > peak) peak = v;
    if (v >= 0.45) fg++;
  }
  if (peak < 0.55) return false;
  final ratio = fg / total;
  return ratio >= 0.015 && ratio <= 0.88;
}

/// Bilinearly upsamples [mask] to [width] x [height] pixel centers.
Float32List _sampleSubjectMaskPlane(SubjectMask mask, int width, int height) {
  final out = Float32List(width * height);
  final mw = mask.width;
  final mh = mask.height;
  final src = mask.confidences;

  for (var y = 0; y < height; y++) {
    final sy = ((y + 0.5) / height * mh - 0.5).clamp(0.0, (mh - 1).toDouble());
    final y0 = sy.floor();
    final y1 = math.min(mh - 1, y0 + 1);
    final fy = sy - y0;
    final row0 = y0 * mw;
    final row1 = y1 * mw;
    final outRow = y * width;

    for (var x = 0; x < width; x++) {
      final sx = ((x + 0.5) / width * mw - 0.5).clamp(0.0, (mw - 1).toDouble());
      final x0 = sx.floor();
      final x1 = math.min(mw - 1, x0 + 1);
      final fx = sx - x0;
      final top = src[row0 + x0] + (src[row0 + x1] - src[row0 + x0]) * fx;
      final bot = src[row1 + x0] + (src[row1 + x1] - src[row1 + x0]) * fx;
      out[outRow + x] = top + (bot - top) * fy;
    }
  }
  return out;
}

/// Separable 2D max filter over a (2*[radius]+1) square window.
Float32List _maxFilter2D(
  Float32List source,
  Float32List scratch,
  int width,
  int height,
  int radius,
) {
  final dest = Float32List(source.length);
  for (var y = 0; y < height; y++) {
    final row = y * width;
    for (var x = 0; x < width; x++) {
      var m = 0.0;
      final x0 = math.max(0, x - radius);
      final x1 = math.min(width - 1, x + radius);
      for (var k = x0; k <= x1; k++) {
        final v = source[row + k];
        if (v > m) m = v;
      }
      scratch[row + x] = m;
    }
  }
  for (var y = 0; y < height; y++) {
    final y0 = math.max(0, y - radius);
    final y1 = math.min(height - 1, y + radius);
    final row = y * width;
    for (var x = 0; x < width; x++) {
      var m = 0.0;
      for (var k = y0; k <= y1; k++) {
        final v = scratch[k * width + x];
        if (v > m) m = v;
      }
      dest[row + x] = m;
    }
  }
  return dest;
}

class _OutlineCandidate {
  const _OutlineCandidate({required this.pixels, required this.peakStrength});

  final List<int> pixels;
  final double peakStrength;
}

class _RawOutlineChain {
  const _RawOutlineChain({
    required this.pixels,
    required this.closed,
    required this.meanStrength,
    required this.peakStrength,
  });

  final List<int> pixels;
  final bool closed;
  final double meanStrength;
  final double peakStrength;
}

class _OutlinePoint {
  const _OutlinePoint(this.x, this.y);

  final double x;
  final double y;
}

class _SmoothOutlinePath {
  const _SmoothOutlinePath(this.points, {required this.closed});

  final List<_OutlinePoint> points;
  final bool closed;
}

/// Edge-preserving guided filter (self-guided, O(N) via integral images).
/// Smooths [plane] in place.
void _guidedSmoothPlane(
  Float32List plane,
  Float32List aBuffer,
  Float32List bBuffer,
  Float64List integral1,
  Float64List integral2,
  int width,
  int height,
  int radius,
  double epsilon,
) {
  final stride = width + 1;

  // Build integral images of I and I^2.
  for (var x = 0; x <= width; x++) {
    integral1[x] = 0;
    integral2[x] = 0;
  }
  for (var y = 0; y < height; y++) {
    var rowSum = 0.0;
    var rowSumSq = 0.0;
    final row = y * width;
    final intRow = (y + 1) * stride;
    final prevIntRow = y * stride;
    integral1[intRow] = 0;
    integral2[intRow] = 0;
    for (var x = 0; x < width; x++) {
      final v = plane[row + x];
      rowSum += v;
      rowSumSq += v * v;
      integral1[intRow + x + 1] = integral1[prevIntRow + x + 1] + rowSum;
      integral2[intRow + x + 1] = integral2[prevIntRow + x + 1] + rowSumSq;
    }
  }

  // Compute linear coefficients a, b for each pixel window.
  final xStart = Int32List(width);
  final xEnd = Int32List(width);
  for (var x = 0; x < width; x++) {
    xStart[x] = math.max(0, x - radius);
    xEnd[x] = math.min(width - 1, x + radius) + 1;
  }

  for (var y = 0; y < height; y++) {
    final y0 = math.max(0, y - radius);
    final y1 = math.min(height - 1, y + radius) + 1;
    final topRow = y0 * stride;
    final bottomRow = y1 * stride;
    final row = y * width;
    for (var x = 0; x < width; x++) {
      final x0 = xStart[x];
      final x1 = xEnd[x];
      final area = (y1 - y0) * (x1 - x0);
      final sum =
          integral1[bottomRow + x1] -
          integral1[bottomRow + x0] -
          integral1[topRow + x1] +
          integral1[topRow + x0];
      final sumSq =
          integral2[bottomRow + x1] -
          integral2[bottomRow + x0] -
          integral2[topRow + x1] +
          integral2[topRow + x0];
      final mean = sum / area;
      final meanSq = sumSq / area;
      final variance = meanSq - mean * mean;
      final a = variance <= 0.0 ? 0.0 : variance / (variance + epsilon);
      aBuffer[row + x] = a;
      bBuffer[row + x] = mean * (1.0 - a);
    }
  }

  // Build integral images of a and b.
  for (var x = 0; x <= width; x++) {
    integral1[x] = 0;
    integral2[x] = 0;
  }
  for (var y = 0; y < height; y++) {
    var rowSumA = 0.0;
    var rowSumB = 0.0;
    final row = y * width;
    final intRow = (y + 1) * stride;
    final prevIntRow = y * stride;
    integral1[intRow] = 0;
    integral2[intRow] = 0;
    for (var x = 0; x < width; x++) {
      rowSumA += aBuffer[row + x];
      rowSumB += bBuffer[row + x];
      integral1[intRow + x + 1] = integral1[prevIntRow + x + 1] + rowSumA;
      integral2[intRow + x + 1] = integral2[prevIntRow + x + 1] + rowSumB;
    }
  }

  for (var y = 0; y < height; y++) {
    final y0 = math.max(0, y - radius);
    final y1 = math.min(height - 1, y + radius) + 1;
    final topRow = y0 * stride;
    final bottomRow = y1 * stride;
    final row = y * width;
    for (var x = 0; x < width; x++) {
      final x0 = xStart[x];
      final x1 = xEnd[x];
      final area = (y1 - y0) * (x1 - x0);
      final sumA =
          integral1[bottomRow + x1] -
          integral1[bottomRow + x0] -
          integral1[topRow + x1] +
          integral1[topRow + x0];
      final sumB =
          integral2[bottomRow + x1] -
          integral2[bottomRow + x0] -
          integral2[topRow + x1] +
          integral2[topRow + x0];
      plane[row + x] = (sumA / area) * plane[row + x] + (sumB / area);
    }
  }
}

/// Accumulates weighted Scharr gradients of [plane] into the structure tensor.
void _accumulateStructureTensor(
  Float32List plane,
  double weight,
  Float32List xx,
  Float32List xy,
  Float32List yy,
  int width,
  int height,
) {
  for (var y = 1; y < height - 1; y++) {
    final top = (y - 1) * width;
    final mid = y * width;
    final bot = (y + 1) * width;
    for (var x = 1; x < width - 1; x++) {
      final tl = plane[top + x - 1];
      final tc = plane[top + x];
      final tr = plane[top + x + 1];
      final ml = plane[mid + x - 1];
      final mr = plane[mid + x + 1];
      final bl = plane[bot + x - 1];
      final bc = plane[bot + x];
      final br = plane[bot + x + 1];

      final gx =
          ((3.0 * tr + 10.0 * mr + 3.0 * br) -
              (3.0 * tl + 10.0 * ml + 3.0 * bl)) *
          0.0625;
      final gy =
          ((3.0 * bl + 10.0 * bc + 3.0 * br) -
              (3.0 * tl + 10.0 * tc + 3.0 * tr)) *
          0.0625;

      final idx = mid + x;
      xx[idx] += weight * gx * gx;
      xy[idx] += weight * gx * gy;
      yy[idx] += weight * gy * gy;
    }
  }
}

/// Separable 3-tap Gaussian [1, 2, 1] / 4 blur in place.
void _smoothGaussian3Float(
  Float32List plane,
  Float32List scratch,
  int width,
  int height,
) {
  for (var y = 0; y < height; y++) {
    final row = y * width;
    for (var x = 0; x < width; x++) {
      final xl = x > 0 ? x - 1 : 0;
      final xr = x < width - 1 ? x + 1 : width - 1;
      scratch[row + x] =
          (plane[row + xl] + 2.0 * plane[row + x] + plane[row + xr]) * 0.25;
    }
  }
  for (var y = 0; y < height; y++) {
    final up = (y > 0 ? y - 1 : 0) * width;
    final row = y * width;
    final down = (y < height - 1 ? y + 1 : height - 1) * width;
    for (var x = 0; x < width; x++) {
      plane[row + x] =
          (scratch[up + x] + 2.0 * scratch[row + x] + scratch[down + x]) * 0.25;
    }
  }
}

/// Corner-preserving light smoothing of the raw pixel chain.
List<_OutlinePoint> _smoothPixelChain(List<_OutlinePoint> points, bool closed) {
  final n = points.length;
  if (n < 5) return points;

  final corners = _detectRawCorners(points, closed);
  var xs = List<double>.generate(n, (i) => points[i].x, growable: false);
  var ys = List<double>.generate(n, (i) => points[i].y, growable: false);
  var nextXs = List<double>.filled(n, 0.0);
  var nextYs = List<double>.filled(n, 0.0);

  const weights = [1.0, 2.0, 3.0, 2.0, 1.0];

  for (var pass = 0; pass < 2; pass++) {
    for (var i = 0; i < n; i++) {
      if (corners[i] || (!closed && (i == 0 || i == n - 1))) {
        nextXs[i] = xs[i];
        nextYs[i] = ys[i];
        continue;
      }
      var sumX = 0.0;
      var sumY = 0.0;
      var actualWeight = 0.0;
      for (var k = -2; k <= 2; k++) {
        var j = i + k;
        if (closed) {
          j %= n;
          if (j < 0) j += n;
        } else if (j < 0 || j >= n) {
          continue;
        }
        final w = weights[k + 2];
        sumX += xs[j] * w;
        sumY += ys[j] * w;
        actualWeight += w;
      }
      nextXs[i] = sumX / actualWeight;
      nextYs[i] = sumY / actualWeight;
    }
    final tmpX = xs;
    xs = nextXs;
    nextXs = tmpX;
    final tmpY = ys;
    ys = nextYs;
    nextYs = tmpY;
  }

  return List<_OutlinePoint>.generate(
    n,
    (i) => _OutlinePoint(xs[i], ys[i]),
    growable: false,
  );
}

List<bool> _detectRawCorners(List<_OutlinePoint> points, bool closed) {
  final n = points.length;
  final corners = List<bool>.filled(n, false);
  final span = math.min(4, math.max(1, n ~/ 4));
  const cosThreshold = 0.573576; // ~55 degrees turning angle

  for (var i = 0; i < n; i++) {
    if (!closed && (i == 0 || i == n - 1)) {
      corners[i] = true;
      continue;
    }
    final prevIdx = closed ? (i - span + n) % n : math.max(0, i - span);
    final nextIdx = closed ? (i + span) % n : math.min(n - 1, i + span);
    final p = points[i];
    final prev = points[prevIdx];
    final next = points[nextIdx];
    final ax = p.x - prev.x;
    final ay = p.y - prev.y;
    final bx = next.x - p.x;
    final by = next.y - p.y;
    final aLen = math.sqrt(ax * ax + ay * ay);
    final bLen = math.sqrt(bx * bx + by * by);
    if (aLen < 1e-6 || bLen < 1e-6) continue;
    final cosTurn = (ax * bx + ay * by) / (aLen * bLen);
    if (cosTurn < cosThreshold) corners[i] = true;
  }
  return corners;
}

List<_OutlinePoint> _simplifyRdp(
  List<_OutlinePoint> points,
  double epsilon, {
  required bool closed,
}) {
  var input = points;
  if (closed) {
    // Close the loop for RDP; the duplicated endpoint is removed afterwards.
    input = [...points, points.first];
  }
  final n = input.length;
  if (n <= 2) {
    return closed ? input.sublist(0, n - 1) : input;
  }

  final keep = List<bool>.filled(n, false);
  keep[0] = true;
  keep[n - 1] = true;
  final stack = <int>[0, n - 1];
  final epsSq = epsilon * epsilon;

  while (stack.isNotEmpty) {
    final end = stack.removeLast();
    final start = stack.removeLast();
    if (end - start <= 1) continue;

    final a = input[start];
    final b = input[end];
    final abx = b.x - a.x;
    final aby = b.y - a.y;
    final abLenSq = abx * abx + aby * aby;

    var maxDistSq = -1.0;
    var maxIndex = -1;
    for (var i = start + 1; i < end; i++) {
      final p = input[i];
      double distSq;
      if (abLenSq < 1e-9) {
        final dx = p.x - a.x;
        final dy = p.y - a.y;
        distSq = dx * dx + dy * dy;
      } else {
        final t = (((p.x - a.x) * abx + (p.y - a.y) * aby) / abLenSq).clamp(
          0.0,
          1.0,
        );
        final projX = a.x + abx * t;
        final projY = a.y + aby * t;
        final dx = p.x - projX;
        final dy = p.y - projY;
        distSq = dx * dx + dy * dy;
      }
      if (distSq > maxDistSq) {
        maxDistSq = distSq;
        maxIndex = i;
      }
    }

    if (maxIndex != -1 && maxDistSq > epsSq) {
      keep[maxIndex] = true;
      stack.add(start);
      stack.add(maxIndex);
      stack.add(maxIndex);
      stack.add(end);
    }
  }

  final simplified = <_OutlinePoint>[];
  for (var i = 0; i < n; i++) {
    if (keep[i]) simplified.add(input[i]);
  }
  if (closed && simplified.length > 1) {
    final first = simplified.first;
    final last = simplified.last;
    if ((first.x - last.x).abs() < 1e-6 && (first.y - last.y).abs() < 1e-6) {
      simplified.removeLast();
    }
  }
  return simplified;
}

_SmoothOutlinePath _buildSmoothPath(
  List<_OutlinePoint> simplified, {
  required bool closed,
}) {
  final n = simplified.length;
  if (n < 2) return _SmoothOutlinePath(simplified, closed: closed);

  final corners = _detectSimplifiedCorners(simplified, closed: closed);

  if (closed) {
    final cornerIndices = <int>[];
    for (var i = 0; i < n; i++) {
      if (corners[i]) cornerIndices.add(i);
    }
    if (cornerIndices.isEmpty) {
      return _SmoothOutlinePath(_chaikinClosed(simplified, 2), closed: true);
    }

    // Rotate the ring so the first corner anchors split runs.
    final rotation = cornerIndices.first;
    final rotated = List<_OutlinePoint>.generate(
      n,
      (i) => simplified[(rotation + i) % n],
      growable: false,
    );
    final relCorners = cornerIndices.map((c) => (c - rotation + n) % n).toList()
      ..sort();

    final output = <_OutlinePoint>[];
    for (var k = 0; k < relCorners.length; k++) {
      final start = relCorners[k];
      final end = k + 1 < relCorners.length
          ? relCorners[k + 1]
          : relCorners[0] + n;
      final run = <_OutlinePoint>[
        for (var t = start; t <= end; t++) rotated[t % n],
      ];
      final smoothRun = run.length <= 2 ? run : _chaikinOpen(run, 2);
      if (k == 0) {
        output.addAll(smoothRun);
      } else {
        output.addAll(smoothRun.skip(1));
      }
    }
    if (output.length > 1) {
      final first = output.first;
      final last = output.last;
      if ((first.x - last.x).abs() < 1e-6 && (first.y - last.y).abs() < 1e-6) {
        output.removeLast();
      }
    }
    return _SmoothOutlinePath(output, closed: true);
  }

  final cornerIndices = <int>[0];
  for (var i = 1; i < n - 1; i++) {
    if (corners[i]) cornerIndices.add(i);
  }
  cornerIndices.add(n - 1);

  final output = <_OutlinePoint>[];
  for (var k = 0; k < cornerIndices.length - 1; k++) {
    final start = cornerIndices[k];
    final end = cornerIndices[k + 1];
    final run = simplified.sublist(start, end + 1);
    final smoothRun = run.length <= 2 ? run : _chaikinOpen(run, 2);
    if (k == 0) {
      output.addAll(smoothRun);
    } else {
      output.addAll(smoothRun.skip(1));
    }
  }
  return _SmoothOutlinePath(output, closed: false);
}

List<bool> _detectSimplifiedCorners(
  List<_OutlinePoint> points, {
  required bool closed,
}) {
  final n = points.length;
  final corners = List<bool>.filled(n, false);
  const cosCorner = 0.788010; // ~38 degrees turning angle

  for (var i = 0; i < n; i++) {
    if (!closed && (i == 0 || i == n - 1)) {
      corners[i] = true;
      continue;
    }
    final prevIdx = closed ? (i - 1 + n) % n : i - 1;
    final nextIdx = closed ? (i + 1) % n : i + 1;
    final p = points[i];
    final prev = points[prevIdx];
    final next = points[nextIdx];
    final ax = p.x - prev.x;
    final ay = p.y - prev.y;
    final bx = next.x - p.x;
    final by = next.y - p.y;
    final aLen = math.sqrt(ax * ax + ay * ay);
    final bLen = math.sqrt(bx * bx + by * by);
    if (aLen < 1e-6 || bLen < 1e-6) continue;
    final cosTurn = (ax * bx + ay * by) / (aLen * bLen);
    if (cosTurn < cosCorner) corners[i] = true;
  }
  return corners;
}

List<_OutlinePoint> _chaikinOpen(List<_OutlinePoint> points, int iterations) {
  if (points.length <= 2) return points;
  var current = points;
  for (var iteration = 0; iteration < iterations; iteration++) {
    final next = <_OutlinePoint>[current.first];
    for (var i = 0; i < current.length - 1; i++) {
      final p = current[i];
      final q = current[i + 1];
      next.add(_OutlinePoint(0.75 * p.x + 0.25 * q.x, 0.75 * p.y + 0.25 * q.y));
      next.add(_OutlinePoint(0.25 * p.x + 0.75 * q.x, 0.25 * p.y + 0.75 * q.y));
    }
    next.add(current.last);
    current = next;
  }
  return current;
}

List<_OutlinePoint> _chaikinClosed(List<_OutlinePoint> points, int iterations) {
  if (points.length < 3) return points;
  var current = points;
  for (var iteration = 0; iteration < iterations; iteration++) {
    final next = <_OutlinePoint>[];
    final n = current.length;
    for (var i = 0; i < n; i++) {
      final p = current[i];
      final q = current[(i + 1) % n];
      next.add(_OutlinePoint(0.75 * p.x + 0.25 * q.x, 0.75 * p.y + 0.25 * q.y));
      next.add(_OutlinePoint(0.25 * p.x + 0.75 * q.x, 0.25 * p.y + 0.75 * q.y));
    }
    current = next;
  }
  return current;
}

/// Rasterizes a constant-width anti-aliased polyline as the union of capsule
/// segments (round caps and joins) into [coverage] (range 0..1).
void _drawPolyline(
  Float32List coverage,
  int width,
  int height,
  List<_OutlinePoint> points,
  double radius, {
  required bool closed,
  double scale = 1.0,
}) {
  final segmentCount = closed ? points.length : points.length - 1;
  if (segmentCount <= 0 || radius <= 0.0) return;

  radius *= scale;
  final outerRadius = radius + 0.5;
  final outerRadiusSq = outerRadius * outerRadius;

  for (var i = 0; i < segmentCount; i++) {
    final a = points[i];
    final b = points[(i + 1) % points.length];
    final ax = a.x * scale;
    final ay = a.y * scale;
    final bx = b.x * scale;
    final by = b.y * scale;
    final vx = bx - ax;
    final vy = by - ay;
    final lenSq = vx * vx + vy * vy;
    if (lenSq < 1e-9) continue;

    final minX = math.max(0, (math.min(ax, bx) - outerRadius).floor());
    final maxX = math.min(width - 1, (math.max(ax, bx) + outerRadius).ceil());
    final minY = math.max(0, (math.min(ay, by) - outerRadius).floor());
    final maxY = math.min(height - 1, (math.max(ay, by) + outerRadius).ceil());

    for (var py = minY; py <= maxY; py++) {
      final cy = py + 0.5;
      final row = py * width;
      for (var px = minX; px <= maxX; px++) {
        final cx = px + 0.5;
        final wx = cx - ax;
        final wy = cy - ay;
        final t = ((wx * vx + wy * vy) / lenSq).clamp(0.0, 1.0);
        final dx = wx - vx * t;
        final dy = wy - vy * t;
        final distSq = dx * dx + dy * dy;
        if (distSq > outerRadiusSq) continue;
        final cov = (radius + 0.5 - math.sqrt(distSq)).clamp(0.0, 1.0);
        final idx = row + px;
        if (cov > coverage[idx]) coverage[idx] = cov;
      }
    }
  }
}

Uint8List _encodeTransparentPng(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  return Uint8List.fromList(img.encodePng(image));
}
