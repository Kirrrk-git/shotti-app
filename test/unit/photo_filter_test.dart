import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

void main() {
  group('PhotoFilterPreset Unit Tests', () {
    test('Every preset defines a valid 20-element 4x5 color matrix', () {
      for (final preset in PhotoFilterPreset.values) {
        expect(preset.matrix.length, 20);
      }
    });

    test('Original preset is inactive and returns null ColorFilter', () {
      expect(PhotoFilterPreset.original.isActiveAt(1.0), isFalse);
      expect(PhotoFilterPreset.original.toColorFilter(1.0), isNull);
    });

    test('Interpolates smoothly between identity and target matrix', () {
      const preset = PhotoFilterPreset.bwStudio;
      final atZero = preset.interpolatedMatrix(0.0);
      final atHalf = preset.interpolatedMatrix(0.5);
      final atFull = preset.interpolatedMatrix(1.0);

      expect(atZero, PhotoFilterPreset.original.matrix);
      expect(atFull, preset.matrix);
      expect(atHalf[0], closeTo((1.0 + preset.matrix[0]) / 2.0, 1e-6));
      expect(atHalf[4], closeTo(preset.matrix[4] / 2.0, 1e-6));
    });

    test('isActiveAt reflects threshold for non-original presets', () {
      expect(PhotoFilterPreset.warmFilm.isActiveAt(0.0), isFalse);
      expect(PhotoFilterPreset.warmFilm.isActiveAt(0.5), isTrue);
      expect(PhotoFilterPreset.warmFilm.toColorFilter(0.5), isNotNull);
    });
  });
}
