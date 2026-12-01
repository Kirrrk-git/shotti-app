import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/challenges/data/firestore_challenge_repository.dart';
import 'package:shotti_app/features/challenges/domain/challenge_entry.dart';
import 'package:shotti_app/features/challenges/domain/challenge_repository.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/domain/recreation_streak.dart';

/// Provider exposing the [ChallengeRepository] implementation.
final challengeRepositoryProvider = Provider<ChallengeRepository>((ref) {
  return FirestoreChallengeRepository();
});

/// Stream provider for listening to active recreation challenges in real time.
final activeChallengesStreamProvider =
    StreamProvider<List<RecreationChallenge>>((ref) {
      final repo = ref.watch(challengeRepositoryProvider);
      return repo.watchActiveChallenges();
    });

/// Future provider fetching entries submitted for a specific challenge.
final challengeEntriesProvider =
    FutureProvider.family<List<ChallengeEntry>, String>((ref, challengeId) {
      final repo = ref.watch(challengeRepositoryProvider);
      return repo.getChallengeEntries(challengeId);
    });

/// Future provider fetching user's recreation streak.
final userStreakProvider = FutureProvider.family<RecreationStreak?, String>((
  ref,
  userId,
) {
  final repo = ref.watch(challengeRepositoryProvider);
  return repo.getUserStreak(userId);
});

/// Async notifier for challenge actions (creating challenges, submitting entries).
class ChallengeController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Launches a new recreation challenge with an inspiration photo reference.
  Future<void> createChallenge({
    required String creatorId,
    required String creatorDisplayName,
    required String referenceImageUrl,
    required String referenceTitle,
    String? description,
    Duration duration = const Duration(days: 7),
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(challengeRepositoryProvider);
      final now = DateTime.now();

      final challenge = RecreationChallenge(
        id: 'chal_${now.millisecondsSinceEpoch}',
        creatorId: creatorId,
        creatorDisplayName: creatorDisplayName,
        referenceImageUrl: referenceImageUrl,
        referenceTitle: referenceTitle,
        status: ChallengeStatus.active,
        participantIds: [creatorId],
        createdAt: now,
        deadline: now.add(duration),
        description: description,
      );

      await repo.createChallenge(challenge);
      AppLogger.i('Created challenge ${challenge.id}');
    });
  }

  /// Submits a recreated photo for an active challenge.
  Future<void> submitEntry({
    required String challengeId,
    required String participantId,
    required String participantDisplayName,
    required String recreationImageUrl,
    String? notes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(challengeRepositoryProvider);
      final entry = ChallengeEntry(
        id: 'entry_${DateTime.now().millisecondsSinceEpoch}',
        challengeId: challengeId,
        participantId: participantId,
        participantDisplayName: participantDisplayName,
        recreationImageUrl: recreationImageUrl,
        submittedAt: DateTime.now(),
        notes: notes,
      );

      await repo.submitChallengeEntry(entry);
      await repo.recordStreakActivity(participantId);
      ref.invalidate(challengeEntriesProvider(challengeId));
      ref.invalidate(userStreakProvider(participantId));
      AppLogger.i('Submitted entry for challenge $challengeId');
    });
  }
}

/// Provider for [ChallengeController].
final challengeControllerProvider =
    AsyncNotifierProvider<ChallengeController, void>(ChallengeController.new);
