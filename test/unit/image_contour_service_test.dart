import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shotti_app/features/camera/data/image_contour_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ImageContourService extracts edge stencil from file', () async {
    // Generate a test 100x100 white image with a black square in the middle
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
    final encoded = img.encodeJpg(testImg);

    final tempFile = File('test_temp_contour.jpg');
    await tempFile.writeAsBytes(encoded);

    try {
      final stencil = await ImageContourService.extractEdgeStencil(
        filePath: tempFile.path,
      );
      expect(stencil, isNotNull);
      expect(stencil!.isNotEmpty, true);

      // Verify decoded stencil has alpha channel
      final decodedStencil = img.decodePng(stencil);
      expect(decodedStencil, isNotNull);
      expect(decodedStencil!.hasAlpha, true);
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  });

  test(
    'ImageContourService extracts outline stencil with subject bounds',
    () async {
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
      final encoded = img.encodeJpg(testImg);

      final tempFile = File('test_temp_bounded_contour.jpg');
      await tempFile.writeAsBytes(encoded);

      try {
        final stencil = await ImageContourService.extractOutlineStencil(
          filePath: tempFile.path,
          subjectBounds: const Rect.fromLTRB(0.2, 0.2, 0.8, 0.8),
        );
        expect(stencil, isNotNull);
        expect(stencil!.isNotEmpty, true);
      } finally {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }
    },
  );

  test('SubjectMask samples confidences correctly', () {
    final confidences = Float32List.fromList([0.1, 0.2, 0.8, 0.9]);
    final mask = SubjectMask(width: 2, height: 2, confidences: confidences);
    expect(mask.sample(0.0, 0.0), closeTo(0.1, 0.001));
    expect(mask.sample(1.0, 0.0), closeTo(0.2, 0.001));
    expect(mask.sample(0.0, 1.0), closeTo(0.8, 0.001));
    expect(mask.sample(1.0, 1.0), closeTo(0.9, 0.001));
  });

  test('ImageContourService applies neural subject mask', () async {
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
    final encoded = img.encodeJpg(testImg);

    final tempFile = File('test_temp_masked_contour.jpg');
    await tempFile.writeAsBytes(encoded);

    final maskConf = Float32List(100 * 100);
    // Set middle region as high confidence foreground
    for (var y = 20; y < 80; y++) {
      for (var x = 20; x < 80; x++) {
        maskConf[y * 100 + x] = 0.95;
      }
    }
    final mask = SubjectMask(width: 100, height: 100, confidences: maskConf);

    try {
      final stencil = await ImageContourService.extractOutlineStencil(
        filePath: tempFile.path,
        subjectMask: mask,
      );
      expect(stencil, isNotNull);
      expect(stencil!.isNotEmpty, true);
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  });

  test(
    'ImageContourService traces real square boundary without fake center oval',
    () async {
      // Sharp white canvas with dark centered square (30..110 on 140x140)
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
      final encoded = img.encodePng(testImg);
      final tempFile = File('test_temp_square_contour.png');
      await tempFile.writeAsBytes(encoded);

      try {
        final stencil = await ImageContourService.extractOutlineStencil(
          filePath: tempFile.path,
        );
        expect(stencil, isNotNull);
        final decoded = img.decodePng(stencil!);
        expect(decoded, isNotNull);

        // Interior of uniform black square should stay transparent (no oval mist fill)
        expect(decoded!.getPixel(70, 70).a.toInt(), 0);

        // Left border around x=30, y=70 should contain crisp high-alpha contour pixels
        var borderMaxAlpha = 0;
        for (var dx = -2; dx <= 2; dx++) {
          final a = decoded.getPixel(30 + dx, 70).a.toInt();
          if (a > borderMaxAlpha) borderMaxAlpha = a;
        }
        expect(borderMaxAlpha, greaterThan(150));

        // Top corner near x=30, y=30 should also be present (a square, not a clipped oval)
        var cornerMaxAlpha = 0;
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            final a = decoded.getPixel(30 + dx, 30 + dy).a.toInt();
            if (a > cornerMaxAlpha) cornerMaxAlpha = a;
          }
        }
        expect(cornerMaxAlpha, greaterThan(150));
      } finally {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }
    },
  );

  test('ImageContourService does not hallucinate an oval outline on flat/smooth frames', () async {
    // Smooth subtle studio backdrop with zero sharp subject contours
    final smoothImg = img.Image(width: 120, height: 160);
    for (var y = 0; y < 160; y++) {
      final luma = 180 + (y ~/ 8);
      for (var x = 0; x < 120; x++) {
        smoothImg.setPixelRgb(x, y, luma, luma, luma);
      }
    }
    final encoded = img.encodePng(smoothImg);
    final tempFile = File('test_temp_smooth_contour.png');
    await tempFile.writeAsBytes(encoded);

    try {
      final stencil = await ImageContourService.extractOutlineStencil(
        filePath: tempFile.path,
      );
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
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  });
}
