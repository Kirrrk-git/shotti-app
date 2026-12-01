import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/challenges/domain/challenge_entry.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/domain/recreation_streak.dart';

void main() {
  group('RecreationChallenge Domain Model', () {
    test('serializes to Map and deserializes from Map correctly', () {
      final now = DateTime(2026, 11, 2, 12, 0);
      final deadline = DateTime(2026, 11, 9, 12, 0);
      final challenge = RecreationChallenge(
        id: 'chal_001',
        creatorId: 'user_1',
        creatorDisplayName: 'Alex Shot',
        referenceImageUrl:
            'https://res.cloudinary.com/demo/image/upload/sample.jpg',
        referenceTitle: 'Golden Hour Silhouette',
        status: ChallengeStatus.active,
        participantIds: ['user_1', 'user_2'],
        createdAt: now,
        deadline: deadline,
        description: 'Recreate this low-angle silhouette at sunset!',
      );

      final map = challenge.toMap();
      expect(map['id'], 'chal_001');
      expect(map['creator_id'], 'user_1');
      expect(map['creator_display_name'], 'Alex Shot');
      expect(map['status'], 'active');
      expect(map['participant_ids'], ['user_1', 'user_2']);
      expect(
        map['description'],
        'Recreate this low-angle silhouette at sunset!',
      );

      final restored = RecreationChallenge.fromMap(map, docId: 'chal_001');
      expect(restored.id, 'chal_001');
      expect(restored.creatorId, 'user_1');
      expect(restored.creatorDisplayName, 'Alex Shot');
      expect(restored.referenceTitle, 'Golden Hour Silhouette');
      expect(restored.status, ChallengeStatus.active);
      expect(restored.participantIds, ['user_1', 'user_2']);
      expect(restored.description, challenge.description);
      expect(restored.isActive, isTrue);
      expect(restored.isCompleted, isFalse);
    });

    test('ChallengeStatus fromString handles various states and defaults', () {
      expect(ChallengeStatus.fromString('draft'), ChallengeStatus.draft);
      expect(ChallengeStatus.fromString('INVITED'), ChallengeStatus.invited);
      expect(ChallengeStatus.fromString('active'), ChallengeStatus.active);
      expect(
        ChallengeStatus.fromString('completed'),
        ChallengeStatus.completed,
      );
      expect(ChallengeStatus.fromString('expired'), ChallengeStatus.expired);
      expect(
        ChallengeStatus.fromString('cancelled'),
        ChallengeStatus.cancelled,
      );
      expect(
        ChallengeStatus.fromString('unknown_status'),
        ChallengeStatus.active,
      );
    });

    test('isExpired detects past deadline correctly', () {
      final pastChallenge = RecreationChallenge(
        id: 'chal_past',
        creatorId: 'u1',
        creatorDisplayName: 'User',
        referenceImageUrl: 'https://example.com/img.jpg',
        referenceTitle: 'Old Prompt',
        status: ChallengeStatus.active,
        participantIds: ['u1'],
        createdAt: DateTime(2025, 1, 1),
        deadline: DateTime(2025, 1, 8),
      );

      expect(pastChallenge.isExpired, isTrue);

      final futureChallenge = RecreationChallenge(
        id: 'chal_future',
        creatorId: 'u1',
        creatorDisplayName: 'User',
        referenceImageUrl: 'https://example.com/img.jpg',
        referenceTitle: 'Future Prompt',
        status: ChallengeStatus.active,
        participantIds: ['u1'],
        createdAt: DateTime.now(),
        deadline: DateTime.now().add(const Duration(days: 7)),
      );

      expect(futureChallenge.isExpired, isFalse);
    });

    test('copyWith updates specified fields only', () {
      final original = RecreationChallenge(
        id: 'chal_orig',
        creatorId: 'u1',
        creatorDisplayName: 'User',
        referenceImageUrl: 'https://example.com/img.jpg',
        referenceTitle: 'Title',
        status: ChallengeStatus.draft,
        participantIds: ['u1'],
        createdAt: DateTime(2026, 11, 1),
      );

      final updated = original.copyWith(
        status: ChallengeStatus.completed,
        participantIds: ['u1', 'u2', 'u3'],
      );

      expect(updated.status, ChallengeStatus.completed);
      expect(updated.participantIds.length, 3);
      expect(updated.id, original.id);
      expect(updated.creatorId, original.creatorId);
    });
  });

  group('ChallengeEntry Domain Model', () {
    test('serializes to Map and deserializes from Map correctly', () {
      final now = DateTime(2026, 11, 2, 14, 0);
      final entry = ChallengeEntry(
        id: 'entry_100',
        challengeId: 'chal_001',
        participantId: 'user_2',
        participantDisplayName: 'Sam Hunter',
        recreationImageUrl:
            'https://res.cloudinary.com/demo/image/upload/rec_sample.jpg',
        submittedAt: now,
        notes: 'Matched with 40% overlay opacity on wide lens',
        likeCount: 5,
      );

      final map = entry.toMap();
      expect(map['id'], 'entry_100');
      expect(map['challenge_id'], 'chal_001');
      expect(map['participant_id'], 'user_2');
      expect(map['participant_display_name'], 'Sam Hunter');
      expect(map['like_count'], 5);

      final restored = ChallengeEntry.fromMap(map, docId: 'entry_100');
      expect(restored.id, 'entry_100');
      expect(restored.challengeId, 'chal_001');
      expect(restored.participantId, 'user_2');
      expect(restored.notes, entry.notes);
      expect(restored.likeCount, 5);
    });

    test('equality and hashCode verify identity', () {
      final now = DateTime.now();
      final e1 = ChallengeEntry(
        id: 'e1',
        challengeId: 'c1',
        participantId: 'p1',
        participantDisplayName: 'User',
        recreationImageUrl: 'url1',
        submittedAt: now,
      );
      final e2 = ChallengeEntry(
        id: 'e1',
        challengeId: 'c1',
        participantId: 'p1',
        participantDisplayName: 'User',
        recreationImageUrl: 'url1',
        submittedAt: now,
      );

      expect(e1, equals(e2));
      expect(e1.hashCode, equals(e2.hashCode));
    });
  });

  group('RecreationStreak Domain Model', () {
    test('serializes and deserializes streak model correctly', () {
      final now = DateTime(2026, 11, 2, 10, 0);
      final streak = RecreationStreak(
        userId: 'user_42',
        currentStreak: 4,
        longestStreak: 7,
        lastActiveDate: now,
        isWeeklyPromptEnabled: true,
      );

      final map = streak.toMap();
      expect(map['user_id'], 'user_42');
      expect(map['current_streak'], 4);
      expect(map['longest_streak'], 7);
      expect(map['is_weekly_prompt_enabled'], isTrue);

      final restored = RecreationStreak.fromMap(map, docId: 'user_42');
      expect(restored.userId, 'user_42');
      expect(restored.currentStreak, 4);
      expect(restored.longestStreak, 7);
      expect(restored.isWeeklyPromptEnabled, isTrue);
    });

    test('copyWith modifies attributes preserving others', () {
      final streak = RecreationStreak(
        userId: 'user_42',
        currentStreak: 3,
        longestStreak: 5,
        lastActiveDate: DateTime(2026, 11, 1),
      );

      final incremented = streak.copyWith(
        currentStreak: 4,
        lastActiveDate: DateTime(2026, 11, 2),
      );

      expect(incremented.currentStreak, 4);
      expect(incremented.longestStreak, 5);
      expect(incremented.userId, 'user_42');
    });
  });
}
