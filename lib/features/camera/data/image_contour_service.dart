import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:shotti_app/features/camera/data/blueprint_outline_tracer.dart';

/// High-precision blueprint outline tracer for photographic references in
/// Outline Mode.
///
/// Extracts clean, constant-width vector ink lines from any scene (people,
/// objects, architecture, still life, scenery) without pose landmarks,
/// subject masks, or bundled ML models. Processing runs in a background
/// isolate so the camera UI stays responsive.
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

  /// Extracts a crisp, transparent blueprint line-art PNG stencil matching the
  /// true outline structure of the reference image.
  static Future<Uint8List?> extractOutlineStencil({
    String? filePath,
    String? assetPath,
  }) async {
    final baseKey = filePath ?? assetPath ?? '';
    if (baseKey.isEmpty) return null;
    // Versioned so cached outlines regenerate when tracer tuning changes.
    final key = 'blueprint_v2_$baseKey';

    if (_stencilCache.containsKey(key)) {
      return _stencilCache[key];
    }

    try {
      final rawBytes = await _loadRawBytes(
        filePath: filePath,
        assetPath: assetPath,
      );
      if (rawBytes == null) return null;

      final processed = await compute(traceBlueprintOutline, rawBytes);
      if (processed != null) {
        _stencilCache[key] = processed;
      }
      return processed;
    } catch (error) {
      debugPrint('Error extracting outline stencil: $error');
      return null;
    }
  }

  /// Alias for backward compatibility with existing tests and callers.
  static Future<Uint8List?> extractEdgeStencil({
    String? filePath,
    String? assetPath,
  }) => extractOutlineStencil(filePath: filePath, assetPath: assetPath);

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
    } catch (error) {
      debugPrint('Error extracting silhouette: $error');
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
