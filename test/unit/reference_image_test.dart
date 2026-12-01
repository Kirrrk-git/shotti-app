import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';

void main() {
  group('ReferenceImage Domain Unit Tests', () {
    test('Calculates aspect ratio accurately for portrait and landscape', () {
      final portrait = ReferenceImage(
        id: 'ref_1',
        filePath: '/tmp/portrait.jpg',
        width: 1080,
        height: 1920,
        importedAt: DateTime.now(),
      );
      expect(portrait.aspectRatio, closeTo(1080 / 1920, 0.001));

      final landscape = ReferenceImage(
        id: 'ref_2',
        filePath: '/tmp/landscape.jpg',
        width: 1920,
        height: 1080,
        importedAt: DateTime.now(),
      );
      expect(landscape.aspectRatio, closeTo(1920 / 1080, 0.001));
    });

    test('Safely handles zero height without division by zero crash', () {
      final zeroHeight = ReferenceImage(
        id: 'ref_zero',
        filePath: '/tmp/zero.jpg',
        width: 100,
        height: 0,
        importedAt: DateTime.now(),
      );
      expect(zeroHeight.aspectRatio, 1.0);
    });

    test('Equality and copyWith behave as value objects', () {
      final now = DateTime.now();
      final imgA = ReferenceImage(
        id: 'ref_a',
        filePath: '/path/to/img.jpg',
        width: 800,
        height: 600,
        importedAt: now,
      );

      final imgB = ReferenceImage(
        id: 'ref_a',
        filePath: '/path/to/img.jpg',
        width: 800,
        height: 600,
        importedAt: now,
      );

      expect(imgA, equals(imgB));

      final imgUpdated = imgA.copyWith(title: 'New Title');
      expect(imgUpdated.title, 'New Title');
      expect(imgUpdated.width, 800);
    });
  });
}
