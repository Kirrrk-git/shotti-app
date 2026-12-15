import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';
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
    required ReferenceFramingSpec referenceFraming,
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
    required ReferenceFramingSpec referenceFraming,
  }) async {
    ui.Codec? refCodec;
    ui.Codec? capCodec;
    ui.Codec? markCodec;
    ui.Image? refImg;
    ui.Image? capImg;
    ui.Image? markImg;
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

      refCodec = await ui.instantiateImageCodec(refBytes);
      final refImageFrame = await refCodec.getNextFrame();
      refImg = refImageFrame.image;

      capCodec = await ui.instantiateImageCodec(capBytes);
      final capFrame = await capCodec.getNextFrame();
      capImg = capFrame.image;

      try {
        final markData = await rootBundle.load(
          'assets/brand/shotti_s_mark.png',
        );
        markCodec = await ui.instantiateImageCodec(
          markData.buffer.asUint8List(
            markData.offsetInBytes,
            markData.lengthInBytes,
          ),
        );
        markImg = (await markCodec.getNextFrame()).image;
      } catch (_) {
        markImg = null;
      }

      Rect coverSrcRect(ui.Image img, double dstAspect) {
        final double srcW = img.width.toDouble();
        final double srcH = img.height.toDouble();
        final double srcAspect = srcW / srcH;
        if (srcAspect > dstAspect) {
          final double cropW = srcH * dstAspect;
          final double dx = (srcW - cropW) / 2.0;
          return Rect.fromLTWH(dx, 0, cropW, srcH);
        }
        final double cropH = srcW / dstAspect;
        final double dy = (srcH - cropH) / 2.0;
        return Rect.fromLTWH(0, dy, srcW, cropH);
      }

      const double cardW = 900.0;
      // Both print tiles use the captured shot's aspect ratio.
      final double targetAspect = (capImg.width / capImg.height)
          .clamp(0.55, 1.35)
          .toDouble();
      final double cardH = (cardW / targetAspect).roundToDouble();
      const double outerPad = 52.0;
      const double topHeaderH = 148.0;
      const double gutter = 32.0;
      const double footerH = 104.0;
      const double radius = 34.0;

      final double totalW = outerPad * 2 + cardW * 2 + gutter;
      final double totalH = outerPad + topHeaderH + cardH + footerH + outerPad;
      final double photoTop = outerPad + topHeaderH;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Pure gallery-white print mount (matches S-mark face seamlessly)
      canvas.drawRect(
        Rect.fromLTWH(0, 0, totalW, totalH),
        Paint()..color = Colors.white,
      );

      // Centered background-free S-mark + pink Fredoka wordmark at top center
      const double wordH = 86.0;
      final Paint wordGradientPaint = Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(240, wordH),
          const [Color(0xFFFA428B), Color(0xFFF62B7A), Color(0xFFE01064)],
          const [0.0, 0.5, 1.0],
        );

      final double centerY = outerPad + (topHeaderH - 16.0) / 2.0;
      if (markImg != null) {
        final TextPainter wordPainter = TextPainter(
          text: TextSpan(
            text: 'hotti',
            style: TextStyle(
              fontFamily: 'Fredoka',
              fontSize: wordH,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.6,
              height: 1.0,
              foreground: wordGradientPaint,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final double markH = wordH * 1.12;
        final double markW = markH * (markImg.width / markImg.height);
        const double overlap = wordH * 0.11;
        final double combinedW = markW - overlap + wordPainter.width;
        final double startX = (totalW - combinedW) / 2.0;

        canvas.drawImageRect(
          markImg,
          Rect.fromLTWH(
            0,
            0,
            markImg.width.toDouble(),
            markImg.height.toDouble(),
          ),
          Rect.fromLTWH(startX, centerY - markH / 2.0, markW, markH),
          Paint()..filterQuality = FilterQuality.high,
        );
        wordPainter.paint(
          canvas,
          Offset(
            startX + markW - overlap,
            centerY - wordPainter.height / 2.0 + wordH * 0.02,
          ),
        );
      } else {
        final TextPainter fallbackPainter = TextPainter(
          text: TextSpan(
            text: 'Shotti',
            style: TextStyle(
              fontFamily: 'Fredoka',
              fontSize: wordH,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.6,
              height: 1.0,
              foreground: wordGradientPaint,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        fallbackPainter.paint(
          canvas,
          Offset(
            (totalW - fallbackPainter.width) / 2.0,
            centerY - fallbackPainter.height / 2.0,
          ),
        );
      }

      final Paint imagePaint = Paint()..filterQuality = FilterQuality.high;
      final Paint borderPaint = Paint()
        ..color = const Color(0x14171216)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      // Left photo: 01 Reference (shot-framed as positioned in viewfinder)
      final Rect refDstRect = Rect.fromLTWH(outerPad, photoTop, cardW, cardH);
      final RRect refRRect = RRect.fromRectAndRadius(
        refDstRect,
        const Radius.circular(radius),
      );
      final ReferenceFramePlacement refPlacement =
          resolveReferenceFramePlacement(
            frameSize: refDstRect.size,
            referenceAspectRatio: refImg.width / refImg.height,
            spec: referenceFraming,
          );
      canvas.save();
      canvas.clipRRect(refRRect);
      // Dimmed cover backdrop matches FramedReferenceView when edges uncover.
      canvas.drawImageRect(
        refImg,
        coverSrcRect(refImg, targetAspect),
        refDstRect,
        imagePaint,
      );
      canvas.drawRect(refDstRect, Paint()..color = const Color(0x8C000000));
      // Crisp, true-color, full-opacity reference in viewfinder position.
      canvas.save();
      canvas.translate(refDstRect.left, refDstRect.top);
      final Offset refCenter = Offset(
        refDstRect.width / 2,
        refDstRect.height / 2,
      );
      canvas.translate(
        refCenter.dx + refPlacement.pixelOffset.dx,
        refCenter.dy + refPlacement.pixelOffset.dy,
      );
      canvas.scale(refPlacement.scaleX, refPlacement.scale);
      canvas.translate(-refCenter.dx, -refCenter.dy);
      canvas.drawImageRect(
        refImg,
        Rect.fromLTWH(0, 0, refImg.width.toDouble(), refImg.height.toDouble()),
        refPlacement.fitRect,
        imagePaint,
      );
      canvas.restore();
      canvas.restore();
      canvas.drawRRect(refRRect, borderPaint);

      // Right photo: 02 Recreation (matched frame and rounded corners)
      final Rect capDstRect = Rect.fromLTWH(
        outerPad + cardW + gutter,
        photoTop,
        cardW,
        cardH,
      );
      final RRect capRRect = RRect.fromRectAndRadius(
        capDstRect,
        const Radius.circular(radius),
      );
      canvas.save();
      canvas.clipRRect(capRRect);
      canvas.drawImageRect(
        capImg,
        coverSrcRect(capImg, targetAspect),
        capDstRect,
        imagePaint,
      );
      canvas.restore();
      canvas.drawRRect(capRRect, borderPaint);

      // Bold gallery footer labels below each frame
      final double footerY = photoTop + cardH + 34.0;

      final TextPainter refFooter = TextPainter(
        text: const TextSpan(
          children: [
            TextSpan(
              text: '01  ',
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                color: Color(0xFF8C8892),
                fontSize: 34,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: 'Reference',
              style: TextStyle(
                color: Color(0xFF4A4650),
                fontSize: 36,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      refFooter.paint(canvas, Offset(outerPad + 8, footerY));

      final TextPainter recFooter = TextPainter(
        text: const TextSpan(
          children: [
            TextSpan(
              text: '02  ',
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                color: Color(0xFF8C8892),
                fontSize: 34,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: 'Recreation',
              style: TextStyle(
                color: Color(0xFF171216),
                fontSize: 36,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      recFooter.paint(canvas, Offset(outerPad + cardW + gutter + 8, footerY));

      picture = recorder.endRecording();
      compositeImg = await picture.toImage(totalW.round(), totalH.round());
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
      refCodec?.dispose();
      capCodec?.dispose();
      markCodec?.dispose();
      refImg?.dispose();
      capImg?.dispose();
      markImg?.dispose();
      picture?.dispose();
      compositeImg?.dispose();
    }
  }
}
