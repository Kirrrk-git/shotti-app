import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/social/domain/post_comment.dart';
import 'package:shotti_app/features/social/domain/post_reaction.dart';
import 'package:shotti_app/features/social/domain/user_report.dart';

void main() {
  group('Social Interactions Domain Unit Tests', () {
    test('PostComment serializes and deserializes', () {
      final now = DateTime(2026, 11, 2, 11, 30);
      final comment = PostComment(
        id: 'c1',
        postId: 'p1',
        authorId: 'u1',
        authorDisplayName: 'Portrait Shooter',
        content: 'Try 35% opacity on the reference overlay!',
        createdAt: now,
      );

      final map = comment.toMap();
      expect(map['id'], 'c1');
      expect(map['content'], 'Try 35% opacity on the reference overlay!');

      final restored = PostComment.fromMap(map, docId: 'c1');
      expect(restored.id, 'c1');
      expect(restored.authorDisplayName, 'Portrait Shooter');
      expect(restored.content, comment.content);
    });

    test('PostReaction serializes and deserializes', () {
      final now = DateTime(2026, 11, 2, 11, 35);
      final reaction = PostReaction(
        id: 'r1',
        postId: 'p1',
        userId: 'u2',
        reactionType: 'like',
        createdAt: now,
      );

      final map = reaction.toMap();
      expect(map['post_id'], 'p1');
      expect(map['reaction_type'], 'like');

      final restored = PostReaction.fromMap(map, docId: 'r1');
      expect(restored.userId, 'u2');
      expect(restored.postId, 'p1');
    });

    test('UserReport serializes with valid target type and reason', () {
      final now = DateTime.now();
      final report = UserReport(
        id: 'rep_1',
        reporterId: 'u_mod',
        targetType: 'post',
        targetId: 'p_spam',
        reason: 'Spam promotional content',
        createdAt: now,
      );

      final map = report.toMap();
      expect(map['target_type'], 'post');
      expect(map['target_id'], 'p_spam');
      expect(map['reason'], 'Spam promotional content');

      final restored = UserReport.fromMap(map, docId: 'rep_1');
      expect(restored.reporterId, 'u_mod');
      expect(restored.targetId, 'p_spam');
    });
  });
}
