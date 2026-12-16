import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shotti_app/features/camera/data/blueprint_outline_tracer.dart';
import 'package:shotti_app/features/camera/data/image_contour_service.dart';
import 'package:shotti_app/features/camera/data/subject_segmentation_service.dart';
import 'package:shotti_app/features/camera/domain/subject_mask.dart';

Future<Uint8List?> _extractPng(img.Image source) async {
  final dir = Directory.systemTemp.createTempSync('shotti_outline_test_');
  final file = File('${dir.path}${Platform.pathSeparator}input.png');
  try {
    file.writeAsBytesSync(img.encodePng(source));
    return await ImageContourService.extractOutlineStencil(filePath: file.path);
  } finally {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ImageContourService extracts edge stencil from file', () async {
    final testImg = img.Image(width: 100, height: 100);
    img.fill(testImg, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      testImg,
      x1: 25,
      y1: 25,
      x2: 75,
      y2: 75,
      color: img.ColorRgb8(0, 0, 0),
    );

    final stencil = await _extractPng(testImg);
    expect(stencil, isNotNull);
    expect(stencil!.isNotEmpty, true);

    final decodedStencil = img.decodePng(stencil);
    expect(decodedStencil, isNotNull);
    expect(decodedStencil!.hasAlpha, true);
  });

  test('SubjectMask samples confidences correctly', () {
    final confidences = Float32List.fromList([0.1, 0.2, 0.8, 0.9]);
    final mask = SubjectMask(width: 2, height: 2, confidences: confidences);
    expect(mask.sample(0.0, 0.0), closeTo(0.1, 0.001));
    expect(mask.sample(1.0, 0.0), closeTo(0.2, 0.001));
    expect(mask.sample(0.0, 1.0), closeTo(0.8, 0.001));
    expect(mask.sample(1.0, 1.0), closeTo(0.9, 0.001));
  });

  test(
    'ImageContourService traces real square boundary as thin uniform lines',
    () async {
      final testImg = img.Image(width: 140, height: 140);
      img.fill(testImg, color: img.ColorRgb8(255, 255, 255));
      img.fillRect(
        testImg,
        x1: 30,
        y1: 30,
        x2: 110,
        y2: 110,
        color: img.ColorRgb8(15, 15, 15),
      );

      final stencil = await _extractPng(testImg);
      expect(stencil, isNotNull);
      final decoded = img.decodePng(stencil!);
      expect(decoded, isNotNull);
      expect(decoded!.width, 280);
      expect(decoded.height, 280);

      final scale = decoded.width / 140.0;
      // Interior of uniform dark square stays fully transparent.
      expect(
        decoded.getPixel((70 * scale).round(), (70 * scale).round()).a.toInt(),
        0,
      );

      var borderMaxAlpha = 0;
      final borderX = (30 * scale).round();
      final midY = (70 * scale).round();
      for (var dx = -6; dx <= 6; dx++) {
        final a = decoded.getPixel(borderX + dx, midY).a.toInt();
        if (a > borderMaxAlpha) borderMaxAlpha = a;
      }
      expect(borderMaxAlpha, greaterThan(150));

      // Corner remains sharp (square, not rounded oval).
      final cornerX = (30 * scale).round();
      final cornerY = (30 * scale).round();
      var cornerMaxAlpha = 0;
      for (var dy = -6; dy <= 6; dy++) {
        for (var dx = -6; dx <= 6; dx++) {
          final a = decoded.getPixel(cornerX + dx, cornerY + dy).a.toInt();
          if (a > cornerMaxAlpha) cornerMaxAlpha = a;
        }
      }
      expect(cornerMaxAlpha, greaterThan(150));

      // Constant-width monoline stroke, not a fuzzy/brushstroke band.
      var strokePixels = 0;
      for (var x = (20 * scale).round(); x <= (40 * scale).round(); x++) {
        if (decoded.getPixel(x, midY).a.toInt() > 20) strokePixels++;
      }
      expect(strokePixels, greaterThan(0));
      expect(strokePixels, lessThanOrEqualTo(10));
    },
  );

  test('ImageContourService extracts a structured non-human scene without pose data', () async {
    final scene = img.Image(width: 240, height: 160);
    for (var y = 0; y < 160; y++) {
      final blue = 235 - (y ~/ 4);
      for (var x = 0; x < 240; x++) {
        scene.setPixelRgb(x, y, 210, 225, blue);
      }
    }
    final ink = img.ColorRgb8(35, 40, 48);
    // House body.
    img.fillRect(scene, x1: 70, y1: 85, x2: 170, y2: 150, color: ink);
    // Pitched roof.
    for (var y = 50; y <= 85; y++) {
      final inset = 85 - y;
      img.fillRect(
        scene,
        x1: 70 - inset,
        y1: y,
        x2: 170 + inset,
        y2: y,
        color: ink,
      );
    }

    final stencil = await _extractPng(scene);
    expect(stencil, isNotNull);
    final decoded = img.decodePng(stencil!)!;
    expect(decoded.width, 480);
    expect(decoded.height, 320);

    var litPixels = 0;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        if (decoded.getPixel(x, y).a.toInt() > 20) litPixels++;
      }
    }
    expect(litPixels, greaterThan(200));

    // Smooth sky region stays clean.
    var skyLit = 0;
    for (var y = 20; y < 60; y++) {
      for (var x = 20; x < 80; x++) {
        if (decoded.getPixel(x, y).a.toInt() > 20) skyLit++;
      }
    }
    expect(skyLit, lessThan(10));
  });

  test(
    'ImageContourService prunes tiny texture detail while keeping main object',
    () async {
      final source = img.Image(width: 200, height: 160);
      img.fill(source, color: img.ColorRgb8(238, 235, 230));
      final dark = img.ColorRgb8(30, 30, 30);
      // Main object.
      img.fillRect(source, x1: 70, y1: 50, x2: 130, y2: 110, color: dark);
      // Scattered specks and tiny dashes (unnecessary detail).
      for (var i = 0; i < 18; i++) {
        final x = 8 + (i % 6) * 30 + (i ~/ 6) * 5;
        final y = 12 + (i ~/ 6) * 45;
        if ((x - 100).abs() < 50 && (y - 80).abs() < 45) continue;
        img.fillRect(source, x1: x, y1: y, x2: x + 1, y2: y + 1, color: dark);
        img.fillRect(
          source,
          x1: x + 4,
          y1: y + 6,
          x2: x + 7,
          y2: y + 6,
          color: dark,
        );
      }

      final stencil = await _extractPng(source);
      expect(stencil, isNotNull);
      final decoded = img.decodePng(stencil!)!;

      // Main square border survives.
      var borderMaxAlpha = 0;
      for (var dy = -8; dy <= 8; dy++) {
        for (var dx = -8; dx <= 8; dx++) {
          final a = decoded.getPixel(140 + dx, 160 + dy).a.toInt();
          if (a > borderMaxAlpha) borderMaxAlpha = a;
        }
      }
      expect(borderMaxAlpha, greaterThan(140));

      // Background keeps almost no texture strokes.
      var backgroundLit = 0;
      for (var y = 0; y < decoded.height; y++) {
        for (var x = 0; x < decoded.width; x++) {
          final inObjectBand = x >= 120 && x <= 280 && y >= 80 && y <= 240;
          if (!inObjectBand && decoded.getPixel(x, y).a.toInt() > 20) {
            backgroundLit++;
          }
        }
      }
      expect(backgroundLit, lessThan(15));
    },
  );

  test(
    'ImageContourService preserves aspect ratio and bounds large images',
    () async {
      final source = img.Image(width: 800, height: 400);
      img.fill(source, color: img.ColorRgb8(255, 255, 255));
      img.fillRect(
        source,
        x1: 250,
        y1: 80,
        x2: 550,
        y2: 320,
        color: img.ColorRgb8(20, 20, 20),
      );

      final stencil = await _extractPng(source);
      expect(stencil, isNotNull);
      final decoded = img.decodePng(stencil!)!;
      expect(decoded.width, 1520);
      expect(decoded.height, 760);
      expect(decoded.width / decoded.height, closeTo(2.0, 0.001));
    },
  );

  test(
    'ImageContourService does not hallucinate lines on flat/smooth frames',
    () async {
      final smoothImg = img.Image(width: 120, height: 160);
      for (var y = 0; y < 160; y++) {
        final luma = 180 + (y ~/ 8);
        for (var x = 0; x < 120; x++) {
          smoothImg.setPixelRgb(x, y, luma, luma, luma);
        }
      }

      final stencil = await _extractPng(smoothImg);
      expect(stencil, isNotNull);
      final decoded = img.decodePng(stencil!);
      expect(decoded, isNotNull);

      var litPixels = 0;
      for (var y = 0; y < decoded!.height; y++) {
        for (var x = 0; x < decoded.width; x++) {
          if (decoded.getPixel(x, y).a > 20) litPixels++;
        }
      }
      expect(litPixels, lessThan(25));
    },
  );

  test('traceBlueprintOutline uses SubjectMask to isolate foreground and drop background clutter', () {
    final scene = img.Image(width: 160, height: 160);
    img.fill(scene, color: img.ColorRgb8(240, 240, 240));
    // Strong foreground object in center.
    img.fillRect(
      scene,
      x1: 55,
      y1: 55,
      x2: 105,
      y2: 105,
      color: img.ColorRgb8(25, 25, 25),
    );
    // Strong background distractor object in top-left.
    img.fillRect(
      scene,
      x1: 10,
      y1: 10,
      x2: 40,
      y2: 40,
      color: img.ColorRgb8(15, 15, 15),
    );

    final maskData = Float32List(160 * 160);
    for (var y = 55; y <= 105; y++) {
      for (var x = 55; x <= 105; x++) {
        maskData[y * 160 + x] = 1.0;
      }
    }
    final mask = SubjectMask(width: 160, height: 160, confidences: maskData);

    final bytes = Uint8List.fromList(img.encodePng(scene));
    final stencil = traceBlueprintOutline(bytes, subjectMask: mask);
    expect(stencil, isNotNull);
    final decoded = img.decodePng(stencil!)!;

    // Foreground border is traced.
    var fgBorderLit = 0;
    for (var y = 104; y <= 116; y++) {
      for (var x = 104; x <= 216; x++) {
        if (decoded.getPixel(x, y).a.toInt() > 40) fgBorderLit++;
      }
    }
    expect(fgBorderLit, greaterThan(40));

    // Background distractor in top-left is completely gated out.
    var bgDistractorLit = 0;
    for (var y = 10; y <= 90; y++) {
      for (var x = 10; x <= 90; x++) {
        if (decoded.getPixel(x, y).a.toInt() > 20) bgDistractorLit++;
      }
    }
    expect(bgDistractorLit, 0);
  });

  test('traceBlueprintOutline recovers low-contrast subject contour from SubjectMask', () {
    // Dark subject on almost identical dark background (low photo contrast).
    final scene = img.Image(width: 160, height: 160);
    img.fill(scene, color: img.ColorRgb8(32, 32, 32));
    img.fillRect(
      scene,
      x1: 50,
      y1: 45,
      x2: 110,
      y2: 115,
      color: img.ColorRgb8(35, 35, 35),
    );

    final maskData = Float32List(160 * 160);
    for (var y = 45; y <= 115; y++) {
      for (var x = 50; x <= 110; x++) {
        maskData[y * 160 + x] = 1.0;
      }
    }
    final mask = SubjectMask(width: 160, height: 160, confidences: maskData);

    final bytes = Uint8List.fromList(img.encodePng(scene));
    final stencil = traceBlueprintOutline(bytes, subjectMask: mask);
    expect(stencil, isNotNull);
    final decoded = img.decodePng(stencil!)!;

    var borderAlphaMax = 0;
    for (var dx = -6; dx <= 6; dx++) {
      final a = decoded.getPixel(100 + dx, 160).a.toInt();
      if (a > borderAlphaMax) borderAlphaMax = a;
    }
    expect(borderAlphaMax, greaterThan(120));
  });

  test('SubjectSegmentationService rejects empty or full-frame masks', () {
    // Empty mask -> null.
    expect(
      SubjectSegmentationService.buildUsableSubjectMask(
        width: 20,
        height: 20,
        rawConfidences: List<double>.filled(400, 0.0),
      ),
      isNull,
    );

    // Full-frame landscape mask (>88%) -> null.
    expect(
      SubjectSegmentationService.buildUsableSubjectMask(
        width: 20,
        height: 20,
        rawConfidences: List<double>.filled(400, 0.9),
      ),
      isNull,
    );

    // Prominent 25% subject mask -> valid SubjectMask.
    final mixed = List<double>.generate(400, (i) => i < 100 ? 0.95 : 0.02);
    final usable = SubjectSegmentationService.buildUsableSubjectMask(
      width: 20,
      height: 20,
      rawConfidences: mixed,
    );
    expect(usable, isNotNull);
    expect(usable!.width, 20);
    expect(usable.height, 20);
  });
}
