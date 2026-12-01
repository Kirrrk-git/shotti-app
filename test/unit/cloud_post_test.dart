import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';

void main() {
  group('CloudPost Domain Unit Tests', () {
    test('Constructs, serializes toMap and deserializes fromMap', () {
      final now = DateTime(2026, 11, 2, 12, 0, 0);
      final post = CloudPost(
        id: 'post_999',
        ownerId: 'user_1',
        ownerDisplayName: 'Alex Frame',
        referenceImageUrl: 'https://cloudinary.com/ref.jpg',
        recreationImageUrl: 'https://cloudinary.com/rec.jpg',
        createdAt: now,
        caption: 'Matched the golden hour angle perfectly!',
        likeCount: 15,
        visibility: 'public',
      );

      final map = post.toMap();
      expect(map['id'], 'post_999');
      expect(map['owner_id'], 'user_1');
      expect(map['owner_display_name'], 'Alex Frame');
      expect(map['reference_image_url'], 'https://cloudinary.com/ref.jpg');
      expect(map['recreation_image_url'], 'https://cloudinary.com/rec.jpg');
      expect(map['created_at'], now.toIso8601String());
      expect(map['caption'], 'Matched the golden hour angle perfectly!');
      expect(map['like_count'], 15);
      expect(map['visibility'], 'public');

      final fromMap = CloudPost.fromMap(map, docId: 'post_999');
      expect(fromMap.id, post.id);
      expect(fromMap.ownerId, post.ownerId);
      expect(fromMap.ownerDisplayName, post.ownerDisplayName);
      expect(fromMap.referenceImageUrl, post.referenceImageUrl);
      expect(fromMap.recreationImageUrl, post.recreationImageUrl);
      expect(fromMap.caption, post.caption);
      expect(fromMap.likeCount, post.likeCount);
      expect(fromMap.visibility, post.visibility);
    });

    test('copyWith updates properties correctly', () {
      final now = DateTime.now();
      final original = CloudPost(
        id: 'p1',
        ownerId: 'u1',
        ownerDisplayName: 'Original',
        referenceImageUrl: 'ref',
        recreationImageUrl: 'rec',
        createdAt: now,
      );

      final updated = original.copyWith(
        likeCount: 42,
        caption: 'Updated caption',
      );

      expect(updated.id, 'p1');
      expect(updated.likeCount, 42);
      expect(updated.caption, 'Updated caption');
      expect(updated.ownerDisplayName, 'Original');
    });

    test('Value equality and hashCode contract work as expected', () {
      final now = DateTime(2026, 11, 2);
      final a = CloudPost(
        id: 'p1',
        ownerId: 'u1',
        ownerDisplayName: 'User',
        referenceImageUrl: 'ref',
        recreationImageUrl: 'rec',
        createdAt: now,
      );
      final b = CloudPost(
        id: 'p1',
        ownerId: 'u1',
        ownerDisplayName: 'User',
        referenceImageUrl: 'ref',
        recreationImageUrl: 'rec',
        createdAt: now,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });
}
