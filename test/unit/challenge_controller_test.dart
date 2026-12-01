import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/challenges/domain/challenge_entry.dart';
import 'package:shotti_app/features/challenges/domain/challenge_repository.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/domain/recreation_streak.dart';
import 'package:shotti_app/features/challenges/presentation/challenge_controller.dart';

class FakeChallengeRepository implements ChallengeRepository {
  final List<RecreationChallenge> _challenges = [];
  final Map<String, List<ChallengeEntry>> _entries = {};
  final Map<String, RecreationStreak> _streaks = {};
  final _challengesStreamController =
      StreamController<List<RecreationChallenge>>.broadcast();

  @override
  Stream<List<RecreationChallenge>> watchActiveChallenges() =>
      _challengesStreamController.stream;

  @override
  Future<List<RecreationChallenge>> getActiveChallenges() async {
    return _challenges
        .where((c) => c.status == ChallengeStatus.active)
        .toList();
  }

  @override
  Future<void> createChallenge(RecreationChallenge challenge) async {
    _challenges.insert(0, challenge);
    _challengesStreamController.add(List.unmodifiable(_challenges));
  }

  @override
  Future<List<ChallengeEntry>> getChallengeEntries(String challengeId) async {
    return List.unmodifiable(_entries[challengeId] ?? []);
  }

  @override
  Future<void> submitChallengeEntry(ChallengeEntry entry) async {
    _entries.putIfAbsent(entry.challengeId, () => []).insert(0, entry);
  }

  @override
  Future<RecreationStreak?> getUserStreak(String userId) async {
    return _streaks[userId];
  }

  @override
  Future<void> recordStreakActivity(String userId) async {
    final current = _streaks[userId];
    final now = DateTime.now();
    if (current == null) {
      _streaks[userId] = RecreationStreak(
        userId: userId,
        currentStreak: 1,
        longestStreak: 1,
        lastActiveDate: now,
      );
    } else {
      final newStreak = current.currentStreak + 1;
      _streaks[userId] = current.copyWith(
        currentStreak: newStreak,
        longestStreak: newStreak > current.longestStreak
            ? newStreak
            : current.longestStreak,
        lastActiveDate: now,
      );
    }
  }

  void dispose() {
    _challengesStreamController.close();
  }
}

void main() {
  group('ChallengeController & Providers Unit Tests', () {
    late FakeChallengeRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeChallengeRepository();
      container = ProviderContainer(
        overrides: [challengeRepositoryProvider.overrideWithValue(fakeRepo)],
      );
    });

    tearDown(() {
      container.dispose();
      fakeRepo.dispose();
    });

    test(
      'createChallenge creates active challenge and updates repository',
      () async {
        final controller = container.read(challengeControllerProvider.notifier);

        await controller.createChallenge(
          creatorId: 'user_1',
          creatorDisplayName: 'Alex Host',
          referenceImageUrl: 'https://cloudinary.com/sample_ref.jpg',
          referenceTitle: 'Symmetry Challenge',
          description: 'Recreate with architectural symmetry',
          duration: const Duration(days: 5),
        );

        final active = await fakeRepo.getActiveChallenges();
        expect(active.length, 1);
        expect(active.first.creatorId, 'user_1');
        expect(active.first.referenceTitle, 'Symmetry Challenge');
        expect(active.first.status, ChallengeStatus.active);
        expect(active.first.participantIds, contains('user_1'));
        expect(
          active.first.description,
          'Recreate with architectural symmetry',
        );
      },
    );

    test('submitEntry saves recreation entry and records streak', () async {
      final controller = container.read(challengeControllerProvider.notifier);

      await controller.submitEntry(
        challengeId: 'chal_01',
        participantId: 'user_99',
        participantDisplayName: 'Sam Shooter',
        recreationImageUrl: 'https://cloudinary.com/rec_99.jpg',
        notes: 'Angle matched using 50% opacity',
      );

      final entries = await fakeRepo.getChallengeEntries('chal_01');
      expect(entries.length, 1);
      expect(entries.first.participantId, 'user_99');
      expect(entries.first.participantDisplayName, 'Sam Shooter');
      expect(entries.first.notes, 'Angle matched using 50% opacity');

      final streak = await fakeRepo.getUserStreak('user_99');
      expect(streak, isNotNull);
      expect(streak!.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });

    test('userStreakProvider reads streak data correctly', () async {
      await fakeRepo.recordStreakActivity('user_streaker');
      await fakeRepo.recordStreakActivity('user_streaker');

      final streak = await container.read(
        userStreakProvider('user_streaker').future,
      );
      expect(streak, isNotNull);
      expect(streak!.currentStreak, 2);
    });

    test(
      'challengeEntriesProvider returns entries list for a challenge',
      () async {
        final entry = ChallengeEntry(
          id: 'entry_1',
          challengeId: 'chal_test',
          participantId: 'u1',
          participantDisplayName: 'User 1',
          recreationImageUrl: 'https://cloudinary.com/img.jpg',
          submittedAt: DateTime.now(),
        );
        await fakeRepo.submitChallengeEntry(entry);

        final entries = await container.read(
          challengeEntriesProvider('chal_test').future,
        );
        expect(entries.length, 1);
        expect(entries.first.id, 'entry_1');
      },
    );
  });
}
