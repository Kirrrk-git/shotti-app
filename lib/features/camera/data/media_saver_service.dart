import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Abstract service for saving to device photos and native sharing.
abstract class BaseMediaSaverService {
  Future<bool> saveToGallery(String filePath);
  Future<void> shareImage(String filePath, {String? text});
  Future<String> renderFilteredCopy({
    required String sourcePath,
    required PhotoFilterPreset preset,
    required double intensity,
  });
  Future<String> createComparisonImage({
    required String referencePath,
    required String capturedPath,
  });
}

/// Production implementation of gallery save, sharing, and composite generation.
class MediaSaverService implements BaseMediaSaverService {
  @override
  Future<bool> saveToGallery(String filePath) async {
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final requestGranted = await Gal.requestAccess();
        if (!requestGranted) {
          AppLogger.w(
            'Permission to save to photos denied by user.',
            component: 'MediaSaver',
          );
          return false;
        }
      }

      await Gal.putImage(filePath);
      AppLogger.i(
        'Photo successfully saved to device library.',
        component: 'MediaSaver',
      );
      return true;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to save image to gallery: $error',
        component: 'MediaSaver',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<void> shareImage(String filePath, {String? text}) async {
    try {
      final xFile = XFile(filePath);
      await SharePlus.instance.share(
        ShareParams(files: [xFile], text: text ?? 'Captured with Shotti'),
      );
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to share photo: $error',
        component: 'MediaSaver',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<String> renderFilteredCopy({
    required String sourcePath,
    required PhotoFilterPreset preset,
    required double intensity,
  }) async {
    if (!preset.isActiveAt(intensity)) {
      return sourcePath;
    }

    ui.Codec? codec;
    ui.Image? srcImage;
    ui.Picture? picture;
    ui.Image? filteredImage;

    try {
      final bytes = await File(sourcePath).readAsBytes();
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      srcImage = frame.image;

      final width = srcImage.width;
      final height = srcImage.height;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final paint = Paint()
        ..colorFilter = preset.toColorFilter(intensity)
        ..filterQuality = FilterQuality.high;

      canvas.drawImage(srcImage, Offset.zero, paint);
      picture = recorder.endRecording();
      filteredImage = await picture.toImage(width, height);

      final byteData = await filteredImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) {
        throw StateError('Failed to encode filtered image bytes');
      }

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outPath =
          '${tempDir.path}/shotti_filtered_${preset.id}_$timestamp.png';
      await File(outPath).writeAsBytes(byteData.buffer.asUint8List());

      AppLogger.i(
        'Rendered filtered copy (${preset.id} @ ${(intensity * 100).round()}%) at $outPath',
        component: 'MediaSaver',
      );
      return outPath;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to render filtered image copy: $error',
        component: 'MediaSaver',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      srcImage?.dispose();
      codec?.dispose();
      picture?.dispose();
      filteredImage?.dispose();
    }
  }

  @override
  Future<String> createComparisonImage({
    required String referencePath,
    required String capturedPath,
  }) async {
    ui.Image? refImg;
    ui.Image? capImg;
    ui.Picture? picture;
    ui.Image? compositeImg;

    try {
      Uint8List refBytes;
      if (referencePath.startsWith('assets/')) {
        final byteData = await rootBundle.load(referencePath);
        refBytes = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );
      } else {
        refBytes = await File(referencePath).readAsBytes();
      }
      final capBytes = await File(capturedPath).readAsBytes();

      final refCodec = await ui.instantiateImageCodec(refBytes);
      final refImageFrame = await refCodec.getNextFrame();
      refImg = refImageFrame.image;

      final capCodec = await ui.instantiateImageCodec(capBytes);
      final capFrame = await capCodec.getNextFrame();
      capImg = capFrame.image;

      // Target size for each side in composite
      const targetHeight = 1200;
      final refTargetWidth = (refImg.width * (targetHeight / refImg.height))
          .round();
      final capTargetWidth = (capImg.width * (targetHeight / capImg.height))
          .round();
      const padding = 24.0;
      const headerHeight = 80.0;

      final totalWidth = (refTargetWidth + capTargetWidth + (padding * 3))
          .toDouble();
      final totalHeight = (targetHeight + headerHeight + (padding * 2))
          .toDouble();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Background
      final bgPaint = Paint()..color = const Color(0xFF1B1B1F);
      canvas.drawRect(Rect.fromLTWH(0, 0, totalWidth, totalHeight), bgPaint);

      // Header Text: "Shotti Inspiration & Recreation"
      final titlePainter = TextPainter(
        text: const TextSpan(
          text: 'Shotti Comparison',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      titlePainter.paint(canvas, const Offset(padding, padding));

      // Draw Reference Image
      final refDstRect = Rect.fromLTWH(
        padding,
        headerHeight + padding,
        refTargetWidth.toDouble(),
        targetHeight.toDouble(),
      );
      canvas.drawImageRect(
        refImg,
        Rect.fromLTWH(0, 0, refImg.width.toDouble(), refImg.height.toDouble()),
        refDstRect,
        Paint(),
      );

      // Draw Captured Image
      final capDstRect = Rect.fromLTWH(
        padding * 2 + refTargetWidth,
        headerHeight + padding,
        capTargetWidth.toDouble(),
        targetHeight.toDouble(),
      );
      canvas.drawImageRect(
        capImg,
        Rect.fromLTWH(0, 0, capImg.width.toDouble(), capImg.height.toDouble()),
        capDstRect,
        Paint(),
      );

      picture = recorder.endRecording();
      compositeImg = await picture.toImage(
        totalWidth.round(),
        totalHeight.round(),
      );
      final byteData = await compositeImg.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw StateError('Failed to encode comparison PNG bytes');
      }

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outPath = '${tempDir.path}/shotti_comparison_$timestamp.png';
      final outFile = File(outPath);
      await outFile.writeAsBytes(byteData.buffer.asUint8List());

      AppLogger.i(
        'Created composite comparison image at $outPath',
        component: 'MediaSaver',
      );
      return outPath;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to generate comparison image: $error',
        component: 'MediaSaver',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      // Vital: Dispose native Skia / Impeller handles to prevent fatal OOM crashes
      refImg?.dispose();
      capImg?.dispose();
      picture?.dispose();
      compositeImg?.dispose();
    }
  }
}
