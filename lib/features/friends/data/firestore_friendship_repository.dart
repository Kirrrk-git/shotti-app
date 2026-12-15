import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/domain/friendship_repository.dart';

/// Cloud Firestore implementation of [FriendshipRepository].
class FirestoreFriendshipRepository implements FriendshipRepository {
  FirestoreFriendshipRepository({FirebaseFirestore? firestore})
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

  CollectionReference<Map<String, dynamic>>? get _col =>
      _firestore?.collection('friendships');

  @override
  Stream<List<Friendship>> watchFriendships(String userId) async* {
    if (userId.isEmpty) {
      yield [];
      return;
    }
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) {
      yield [];
      return;
    }
    yield* _watchCombinedFriendships(col, userId);
  }

  Stream<List<Friendship>> _watchCombinedFriendships(
    CollectionReference<Map<String, dynamic>> col,
    String userId,
  ) {
    // Stream both as sender and as receiver, combining latest lists
    final senderStream = col
        .where('sender_id', isEqualTo: userId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => Friendship.fromMap(d.data(), docId: d.id))
              .toList(),
        );

    final receiverStream = col
        .where('receiver_id', isEqualTo: userId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => Friendship.fromMap(d.data(), docId: d.id))
              .toList(),
        );

    final controller = StreamController<List<Friendship>>();
    List<Friendship> lastSender = [];
    List<Friendship> lastReceiver = [];

    void emitCombined() {
      final map = <String, Friendship>{};
      for (final f in lastSender) {
        map[f.id] = f;
      }
      for (final f in lastReceiver) {
        map[f.id] = f;
      }
      if (!controller.isClosed) {
        controller.add(map.values.toList());
      }
    }

    final sub1 = senderStream.listen(
      (list) {
        lastSender = list;
        emitCombined();
      },
      onError: (e) {
        AppLogger.w('Sender stream error: $e');
      },
    );

    final sub2 = receiverStream.listen(
      (list) {
        lastReceiver = list;
        emitCombined();
      },
      onError: (e) {
        AppLogger.w('Receiver stream error: $e');
      },
    );

    controller.onCancel = () {
      sub1.cancel();
      sub2.cancel();
    };

    return controller.stream;
  }

  @override
  Future<List<Friendship>> getAcceptedFriends(String userId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return [];
    try {
      final asSender = await col
          .where('sender_id', isEqualTo: userId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final asReceiver = await col
          .where('receiver_id', isEqualTo: userId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final list = <Friendship>[];
      for (final d in asSender.docs) {
        list.add(Friendship.fromMap(d.data(), docId: d.id));
      }
      for (final d in asReceiver.docs) {
        list.add(Friendship.fromMap(d.data(), docId: d.id));
      }
      return list;
    } catch (e, st) {
      AppLogger.e('Failed to get accepted friends', error: e, stackTrace: st);
      return [];
    }
  }

  @override
  Future<List<Friendship>> getPendingRequests(String userId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return [];
    try {
      final snap = await col
          .where('receiver_id', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      return snap.docs
          .map((d) => Friendship.fromMap(d.data(), docId: d.id))
          .toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to get pending friend requests',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<void> sendFriendRequest({
    required String senderId,
    required String senderDisplayName,
    required String receiverId,
    required String receiverDisplayName,
  }) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return;
    try {
      final docId = _generateDocId(senderId, receiverId);
      final now = DateTime.now();

      final friendship = Friendship(
        id: docId,
        senderId: senderId,
        senderDisplayName: senderDisplayName,
        receiverId: receiverId,
        receiverDisplayName: receiverDisplayName,
        status: FriendshipStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      await col.doc(docId).set(friendship.toMap(), SetOptions(merge: true));
      AppLogger.i('Sent friend request to $receiverId');
    } catch (e, st) {
      AppLogger.e('Failed to send friend request', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<void> acceptFriendRequest(String friendshipId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return;
    try {
      await col.doc(friendshipId).update({
        'status': 'accepted',
        'updated_at': DateTime.now().toIso8601String(),
      });
      AppLogger.i('Accepted friend request $friendshipId');
    } catch (e, st) {
      AppLogger.e('Failed to accept friend request', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<void> declineFriendRequest(String friendshipId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return;
    try {
      await col.doc(friendshipId).update({
        'status': 'declined',
        'updated_at': DateTime.now().toIso8601String(),
      });
      AppLogger.i('Declined friend request $friendshipId');
    } catch (e, st) {
      AppLogger.e('Failed to decline friend request', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<void> blockUser({
    required String userId,
    required String targetUserId,
  }) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return;
    try {
      final docId = _generateDocId(userId, targetUserId);
      final now = DateTime.now();

      await col.doc(docId).set({
        'id': docId,
        'sender_id': userId,
        'receiver_id': targetUserId,
        'status': 'blocked',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      }, SetOptions(merge: true));

      AppLogger.i('Blocked user $targetUserId');
    } catch (e, st) {
      AppLogger.e('Failed to block user', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<bool> areFriends(String userA, String userB) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('friendships') ?? _col;
    if (col == null) return false;
    try {
      final docId1 = _generateDocId(userA, userB);
      final docId2 = _generateDocId(userB, userA);

      final snap1 = await col.doc(docId1).get();
      if (snap1.exists && snap1.data()?['status'] == 'accepted') return true;

      final snap2 = await col.doc(docId2).get();
      return snap2.exists && snap2.data()?['status'] == 'accepted';
    } catch (e) {
      AppLogger.w('Failed to check friendship status: $e');
      return false;
    }
  }

  String _generateDocId(String a, String b) {
    final sorted = [a, b]..sort();
    return 'rel_${sorted[0]}_${sorted[1]}';
  }
}
