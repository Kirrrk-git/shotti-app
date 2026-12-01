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
}
