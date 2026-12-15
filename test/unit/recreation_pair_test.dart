import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';

void main() {
  group('RecreationPair Domain Unit Tests', () {
    final now = DateTime.utc(2026, 11, 2, 10, 30);

    final samplePair = RecreationPair(
      id: 'rec_101',
      referenceId: 'ref_202',
      referenceImagePath: '/storage/ref_202.jpg',
      recreationImagePath: '/storage/rec_101.jpg',
      createdAt: now,
      referenceTitle: 'Golden Hour Portrait',
      overlayOpacity: 0.65,
      overlayScale: 1.25,
      overlayDx: 0.1,
      overlayDy: -0.2,
      isFlippedHorizontally: true,
      overlayDisplayMode: OverlayDisplayMode.outline,
      referenceCoverFill: false,
      notes: 'Matched the shoulder tilt well.',
    );

    test('Serializes toMap and deserializes fromMap accurately', () {
      final map = samplePair.toMap();
      final deserialized = RecreationPair.fromMap(map);

      expect(deserialized.id, samplePair.id);
      expect(deserialized.referenceId, samplePair.referenceId);
      expect(deserialized.referenceImagePath, samplePair.referenceImagePath);
      expect(deserialized.recreationImagePath, samplePair.recreationImagePath);
      expect(deserialized.createdAt, samplePair.createdAt);
      expect(deserialized.referenceTitle, 'Golden Hour Portrait');
      expect(deserialized.overlayOpacity, 0.65);
      expect(deserialized.overlayScale, 1.25);
      expect(deserialized.overlayDx, 0.1);
      expect(deserialized.overlayDy, -0.2);
      expect(deserialized.isFlippedHorizontally, isTrue);
      expect(deserialized.overlayDisplayMode, OverlayDisplayMode.outline);
      expect(deserialized.referenceCoverFill, isFalse);
      expect(deserialized.referenceFraming.scale, 1.25);
      expect(deserialized.notes, 'Matched the shoulder tilt well.');
    });

    test('Legacy maps default to ghost mode and cover-fill framing', () {
      final legacyMap = {
        'id': 'rec_legacy',
        'reference_id': 'ref_legacy',
        'reference_image_path': '/storage/ref.jpg',
        'recreation_image_path': '/storage/rec.jpg',
        'created_at': now.toIso8601String(),
        'reference_title': 'Legacy',
        'overlay_opacity': 0.5,
        'overlay_scale': 1.2,
        'overlay_dx': 0.1,
        'overlay_dy': -0.1,
        'is_flipped_horizontally': 1,
        'notes': null,
        'cloud_recreation_url': null,
        'cloud_reference_url': null,
      };

      final pair = RecreationPair.fromMap(legacyMap);

      expect(pair.overlayDisplayMode, OverlayDisplayMode.ghost);
      expect(pair.referenceCoverFill, isTrue);
      expect(pair.referenceFraming.coverFill, isTrue);
      expect(pair.referenceFraming.isFlippedHorizontally, isTrue);
    });

    test('copyWith updates properties immutably', () {
      final updated = samplePair.copyWith(
        referenceTitle: 'Updated Title',
        overlayOpacity: 0.8,
        isFlippedHorizontally: false,
        overlayDisplayMode: OverlayDisplayMode.split,
        referenceCoverFill: true,
      );

      expect(updated.id, samplePair.id);
      expect(updated.referenceTitle, 'Updated Title');
      expect(updated.overlayOpacity, 0.8);
      expect(updated.isFlippedHorizontally, isFalse);
      expect(updated.overlayDisplayMode, OverlayDisplayMode.split);
      expect(updated.referenceCoverFill, isTrue);
      expect(updated.referenceImagePath, samplePair.referenceImagePath);
    });

    test('Value equality and hashCode contract behave correctly', () {
      final copy = RecreationPair.fromMap(samplePair.toMap());
      expect(copy, equals(samplePair));
      expect(copy.hashCode, equals(samplePair.hashCode));

      final modified = samplePair.copyWith(overlayScale: 2.0);
      expect(modified, isNot(equals(samplePair)));
    });

    test(
      'isCloudBackedUp returns true only when cloudRecreationUrl is non-empty',
      () {
        expect(samplePair.isCloudBackedUp, isFalse);

        final withCloud = samplePair.copyWith(
          cloudRecreationUrl:
              'https://res.cloudinary.com/demo/image/upload/sample.jpg',
        );
        expect(withCloud.isCloudBackedUp, isTrue);
      },
    );
  });
}
