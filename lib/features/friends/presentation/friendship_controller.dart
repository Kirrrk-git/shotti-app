import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/friends/data/firestore_friendship_repository.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/domain/friendship_repository.dart';

/// Provider exposing the [FriendshipRepository] implementation.
final friendshipRepositoryProvider = Provider<FriendshipRepository>((ref) {
  return FirestoreFriendshipRepository();
});

/// Stream provider listening to all active friendships for a user.
final userFriendshipsStreamProvider =
    StreamProvider.family<List<Friendship>, String>((ref, userId) {
      if (userId.isEmpty) return Stream.value([]);
      final repo = ref.watch(friendshipRepositoryProvider);
      return repo.watchFriendships(userId);
    });

/// Filtered provider for accepted friends.
final acceptedFriendsProvider = Provider.family<List<Friendship>, String>((
  ref,
  userId,
) {
  final all = ref.watch(userFriendshipsStreamProvider(userId)).value ?? [];
  return all.where((f) => f.isAccepted).toList();
});

/// Filtered provider for pending incoming requests for the user.
final pendingRequestsProvider = Provider.family<List<Friendship>, String>((
  ref,
  userId,
) {
  final all = ref.watch(userFriendshipsStreamProvider(userId)).value ?? [];
  return all.where((f) => f.isPending && f.receiverId == userId).toList();
});

/// Async notifier managing friendship mutations (sending, accepting, declining, blocking).
class FriendshipController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Sends a friend request to another photographer.
  Future<void> sendRequest({
    required String senderId,
    required String senderDisplayName,
    required String receiverId,
    required String receiverDisplayName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(friendshipRepositoryProvider);
      await repo.sendFriendRequest(
        senderId: senderId,
        senderDisplayName: senderDisplayName,
        receiverId: receiverId,
        receiverDisplayName: receiverDisplayName,
      );
      AppLogger.i('Friend request successfully sent to $receiverDisplayName');
    });
  }

  /// Accepts an incoming friend request.
  Future<void> acceptRequest(String friendshipId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(friendshipRepositoryProvider);
      await repo.acceptFriendRequest(friendshipId);
    });
  }

  /// Declines an incoming friend request.
  Future<void> declineRequest(String friendshipId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(friendshipRepositoryProvider);
      await repo.declineFriendRequest(friendshipId);
    });
  }

  /// Blocks a user to stop future requests or interactions.
  Future<void> blockUser({
    required String userId,
    required String targetUserId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(friendshipRepositoryProvider);
      await repo.blockUser(userId: userId, targetUserId: targetUserId);
    });
  }
}

/// Provider for [FriendshipController].
final friendshipControllerProvider =
    AsyncNotifierProvider<FriendshipController, void>(FriendshipController.new);
