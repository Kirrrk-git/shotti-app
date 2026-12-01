import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/domain/post_comment.dart';
import 'package:shotti_app/features/social/domain/user_report.dart';

/// Contract for Cloud Firestore social feed, reactions, comments, and moderation.
abstract class SocialRepository {
  /// Fetches recent public recreation posts.
  Future<List<CloudPost>> getRecentPosts({int limit = 20});

  /// Fetches recent posts shared by friends.
  Future<List<CloudPost>> getFriendsFeed(
    List<String> friendIds, {
    int limit = 20,
  });

  /// Publishes a new recreation pair post to Cloud Firestore.
  Future<void> createPost(CloudPost post);

  /// Deletes an owned post.
  Future<void> deletePost(String postId);

  /// Retrieves a user's cloud profile by UID.
  Future<UserProfile?> fetchUserProfile(String uid);

  /// Saves or updates a user profile document in Firestore.
  Future<void> saveUserProfile(UserProfile profile);

  /// Toggles like status on a post (increments/decrements like_count server-side).
  Future<bool> toggleLike({required String postId, required String userId});

  /// Checks if a user has already liked a post.
  Future<bool> hasUserLiked({required String postId, required String userId});

  /// Retrieves comments for a specific post.
  Future<List<PostComment>> getComments(String postId);

  /// Adds a commentary or recreation tip to a post.
  Future<void> addComment(PostComment comment);

  /// Submits a user or post moderation report.
  Future<void> reportContent(UserReport report);
}
