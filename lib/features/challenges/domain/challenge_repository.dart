import 'package:shotti_app/features/challenges/domain/challenge_entry.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/domain/recreation_streak.dart';

/// Contract for managing recreation challenges, community entries, and user streaks.
abstract class ChallengeRepository {
  /// Stream of active community challenges.
  Stream<List<RecreationChallenge>> watchActiveChallenges();

  /// Retrieves active challenges for display.
  Future<List<RecreationChallenge>> getActiveChallenges();

  /// Creates a new recreation challenge prompt.
  Future<void> createChallenge(RecreationChallenge challenge);

  /// Retrieves entries submitted for a challenge.
  Future<List<ChallengeEntry>> getChallengeEntries(String challengeId);

  /// Submits a user recreation for an active challenge.
  Future<void> submitChallengeEntry(ChallengeEntry entry);

  /// Fetches a user's current recreation streak.
  Future<RecreationStreak?> getUserStreak(String userId);

  /// Updates or increments a user's recreation streak.
  Future<void> recordStreakActivity(String userId);
}
