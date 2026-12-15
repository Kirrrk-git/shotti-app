import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/challenges/domain/challenge_entry.dart';
import 'package:shotti_app/features/challenges/domain/challenge_repository.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/domain/recreation_streak.dart';

/// Cloud Firestore implementation of [ChallengeRepository].
class FirestoreChallengeRepository implements ChallengeRepository {
  FirestoreChallengeRepository({FirebaseFirestore? firestore})
    : _overrideFirestore = firestore;

  final FirebaseFirestore? _overrideFirestore;

  FirebaseFirestore? get _firestore =>
      _overrideFirestore ??
      (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null);

  Future<FirebaseFirestore?> _ensureFirestore() async {
    final existing = _firestore;
    if (existing != null) return existing;
    await AppBootstrap.ensureFirebaseReady(timeout: const Duration(seconds: 6));
    return _firestore;
  }

  CollectionReference<Map<String, dynamic>>? get _challengesCol =>
      _firestore?.collection('challenges');

  CollectionReference<Map<String, dynamic>>? get _streaksCol =>
      _firestore?.collection('streaks');

  @override
  Stream<List<RecreationChallenge>> watchActiveChallenges() async* {
    final fs = await _ensureFirestore();
    if (fs == null) {
      yield [];
      return;
    }
    yield* fs
        .collection('challenges')
        .where('status', isEqualTo: 'active')
        .orderBy('created_at', descending: true)
        .limit(25)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RecreationChallenge.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  @override
  Future<List<RecreationChallenge>> getActiveChallenges() async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('challenges') ?? _challengesCol;
    if (col == null) return [];
    try {
      final snap = await col
          .where('status', isEqualTo: 'active')
          .orderBy('created_at', descending: true)
          .limit(25)
          .get();

      return snap.docs
          .map((d) => RecreationChallenge.fromMap(d.data(), docId: d.id))
          .toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to fetch active challenges',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<void> createChallenge(RecreationChallenge challenge) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('challenges') ?? _challengesCol;
    if (col == null) return;
    try {
      final docRef = challenge.id.isNotEmpty
          ? col.doc(challenge.id)
          : col.doc();

      final data = challenge.toMap()..['id'] = docRef.id;
      await docRef.set(data, SetOptions(merge: true));
      AppLogger.i('Created challenge ${docRef.id} in Cloud Firestore');
    } catch (e, st) {
      AppLogger.e('Failed to create challenge', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<List<ChallengeEntry>> getChallengeEntries(String challengeId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('challenges') ?? _challengesCol;
    if (col == null) return [];
    try {
      final snap = await col
          .doc(challengeId)
          .collection('entries')
          .orderBy('submitted_at', descending: true)
          .limit(50)
          .get();

      return snap.docs
          .map((d) => ChallengeEntry.fromMap(d.data(), docId: d.id))
          .toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to get entries for challenge $challengeId',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<void> submitChallengeEntry(ChallengeEntry entry) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('challenges') ?? _challengesCol;
    if (col == null) return;
    try {
      final docRef = col
          .doc(entry.challengeId)
          .collection('entries')
          .doc(entry.id.isNotEmpty ? entry.id : null);

      final data = entry.toMap()..['id'] = docRef.id;
      await docRef.set(data, SetOptions(merge: true));
      AppLogger.i(
        'Submitted entry ${docRef.id} for challenge ${entry.challengeId}',
      );
    } catch (e, st) {
      AppLogger.e('Failed to submit challenge entry', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<RecreationStreak?> getUserStreak(String userId) async {
    if (userId.isEmpty) return null;
    final fs = await _ensureFirestore();
    final col = fs?.collection('streaks') ?? _streaksCol;
    if (col == null) return null;
    try {
      final doc = await col.doc(userId).get();
      if (!doc.exists || doc.data() == null) return null;
      return RecreationStreak.fromMap(doc.data()!, docId: doc.id);
    } catch (e) {
      AppLogger.w('Failed to get user streak: $e');
      return null;
    }
  }

  @override
  Future<void> recordStreakActivity(String userId) async {
    if (userId.isEmpty) return;
    final fs = await _ensureFirestore();
    final col = fs?.collection('streaks') ?? _streaksCol;
    if (col == null) return;
    try {
      final docRef = col.doc(userId);
      final doc = await docRef.get();
      final now = DateTime.now();

      if (!doc.exists) {
        final streak = RecreationStreak(
          userId: userId,
          currentStreak: 1,
          longestStreak: 1,
          lastActiveDate: now,
        );
        await docRef.set(streak.toMap());
        return;
      }

      final existing = RecreationStreak.fromMap(doc.data()!, docId: doc.id);
      final daysDiff = now.difference(existing.lastActiveDate).inDays;

      int newStreak = existing.currentStreak;
      if (daysDiff == 1) {
        newStreak += 1;
      } else if (daysDiff > 2) {
        // Forgiving rule: breaks only if missed more than 48 hours
        newStreak = 1;
      }

      final longest = newStreak > existing.longestStreak
          ? newStreak
          : existing.longestStreak;
      await docRef.update({
        'current_streak': newStreak,
        'longest_streak': longest,
        'last_active_date': now.toIso8601String(),
      });
      AppLogger.i('Updated streak for $userId: $newStreak days');
    } catch (e, st) {
      AppLogger.e('Failed to record streak activity', error: e, stackTrace: st);
    }
  }
}
