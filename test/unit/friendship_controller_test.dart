import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/domain/friendship_repository.dart';
import 'package:shotti_app/features/friends/presentation/friendship_controller.dart';

class FakeFriendshipRepository implements FriendshipRepository {
  final List<Friendship> _friendships = [];
  final _controller = StreamController<List<Friendship>>.broadcast();

  @override
  Stream<List<Friendship>> watchFriendships(String userId) =>
      _controller.stream;

  @override
  Future<List<Friendship>> getAcceptedFriends(String userId) async {
    return _friendships
        .where(
          (f) =>
              (f.senderId == userId || f.receiverId == userId) && f.isAccepted,
        )
        .toList();
  }

  @override
  Future<List<Friendship>> getPendingRequests(String userId) async {
    return _friendships
        .where((f) => f.receiverId == userId && f.isPending)
        .toList();
  }

  @override
  Future<void> sendFriendRequest({
    required String senderId,
    required String senderDisplayName,
    required String receiverId,
    required String receiverDisplayName,
  }) async {
    final now = DateTime.now();
    final f = Friendship(
      id: 'rel_${senderId}_$receiverId',
      senderId: senderId,
      senderDisplayName: senderDisplayName,
      receiverId: receiverId,
      receiverDisplayName: receiverDisplayName,
      status: FriendshipStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
    _friendships.add(f);
    _controller.add(List.unmodifiable(_friendships));
  }

  @override
  Future<void> acceptFriendRequest(String friendshipId) async {
    final index = _friendships.indexWhere((f) => f.id == friendshipId);
    if (index != -1) {
      _friendships[index] = _friendships[index].copyWith(
        status: FriendshipStatus.accepted,
        updatedAt: DateTime.now(),
      );
      _controller.add(List.unmodifiable(_friendships));
    }
  }

  @override
  Future<void> declineFriendRequest(String friendshipId) async {
    final index = _friendships.indexWhere((f) => f.id == friendshipId);
    if (index != -1) {
      _friendships[index] = _friendships[index].copyWith(
        status: FriendshipStatus.declined,
        updatedAt: DateTime.now(),
      );
      _controller.add(List.unmodifiable(_friendships));
    }
  }

  @override
  Future<void> blockUser({
    required String userId,
    required String targetUserId,
  }) async {
    final now = DateTime.now();
    _friendships.removeWhere(
      (f) =>
          (f.senderId == userId && f.receiverId == targetUserId) ||
          (f.senderId == targetUserId && f.receiverId == userId),
    );
    _friendships.add(
      Friendship(
        id: 'rel_${userId}_$targetUserId',
        senderId: userId,
        senderDisplayName: 'User',
        receiverId: targetUserId,
        receiverDisplayName: 'Target',
        status: FriendshipStatus.blocked,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _controller.add(List.unmodifiable(_friendships));
  }

  @override
  Future<bool> areFriends(String userA, String userB) async {
    return _friendships.any(
      (f) =>
          ((f.senderId == userA && f.receiverId == userB) ||
              (f.senderId == userB && f.receiverId == userA)) &&
          f.isAccepted,
    );
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('FriendshipController Unit Tests', () {
    late FakeFriendshipRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeFriendshipRepository();
      container = ProviderContainer(
        overrides: [friendshipRepositoryProvider.overrideWithValue(fakeRepo)],
      );
    });

    tearDown(() {
      fakeRepo.dispose();
      container.dispose();
    });

    test('sendRequest dispatches friend request to target', () async {
      final controller = container.read(friendshipControllerProvider.notifier);

      await controller.sendRequest(
        senderId: 'user1',
        senderDisplayName: 'Sender',
        receiverId: 'user2',
        receiverDisplayName: 'Receiver',
      );

      final pending = await fakeRepo.getPendingRequests('user2');
      expect(pending.length, 1);
      expect(pending.first.senderDisplayName, 'Sender');
    });

    test('acceptRequest updates friendship state to accepted', () async {
      final controller = container.read(friendshipControllerProvider.notifier);

      await controller.sendRequest(
        senderId: 'user1',
        senderDisplayName: 'Sender',
        receiverId: 'user2',
        receiverDisplayName: 'Receiver',
      );

      await controller.acceptRequest('rel_user1_user2');

      final accepted = await fakeRepo.getAcceptedFriends('user1');
      expect(accepted.length, 1);
      expect(accepted.first.isAccepted, isTrue);
    });

    test('blockUser marks relationship as blocked', () async {
      final controller = container.read(friendshipControllerProvider.notifier);

      await controller.blockUser(userId: 'u1', targetUserId: 'u2');

      final areFriends = await fakeRepo.areFriends('u1', 'u2');
      expect(areFriends, isFalse);
    });
  });
}
