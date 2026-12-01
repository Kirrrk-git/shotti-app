import 'package:shotti_app/features/friends/domain/friendship.dart';

/// Contract for managing friendships, invitations, and blocks.
abstract class FriendshipRepository {
  /// Stream of all friendship relationships involving the given user.
  Stream<List<Friendship>> watchFriendships(String userId);

  /// Returns accepted friends for the user.
  Future<List<Friendship>> getAcceptedFriends(String userId);

  /// Returns pending incoming friend requests for the user.
  Future<List<Friendship>> getPendingRequests(String userId);

  /// Sends a new friend request.
  Future<void> sendFriendRequest({
    required String senderId,
    required String senderDisplayName,
    required String receiverId,
    required String receiverDisplayName,
  });

  /// Accepts a pending friend request.
  Future<void> acceptFriendRequest(String friendshipId);

  /// Declines or cancels a pending friend request.
  Future<void> declineFriendRequest(String friendshipId);

  /// Blocks a user, preventing them from interacting or sending requests.
  Future<void> blockUser({
    required String userId,
    required String targetUserId,
  });

  /// Checks whether two users have an accepted friendship.
  Future<bool> areFriends(String userA, String userB);
}
