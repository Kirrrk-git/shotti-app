import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/social/data/firestore_social_repository.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/domain/post_comment.dart';
import 'package:shotti_app/features/social/domain/social_repository.dart';
import 'package:shotti_app/features/social/domain/user_report.dart';

/// Provider exposing the [SocialRepository] implementation.
final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return FirestoreSocialRepository();
});

/// Future provider fetching comments for a specific post.
final postCommentsProvider = FutureProvider.family<List<PostComment>, String>((
  ref,
  postId,
) {
  final repo = ref.watch(socialRepositoryProvider);
  return repo.getComments(postId);
});

/// Future provider checking if the active user liked a specific post.
final hasUserLikedProvider =
    FutureProvider.family<bool, ({String postId, String userId})>((ref, arg) {
      final repo = ref.watch(socialRepositoryProvider);
      return repo.hasUserLiked(postId: arg.postId, userId: arg.userId);
    });

/// Async notifier managing the cloud social feed of recreated pairs.
class SocialFeedNotifier extends AsyncNotifier<List<CloudPost>> {
  @override
  FutureOr<List<CloudPost>> build() async {
    final repo = ref.watch(socialRepositoryProvider);
    return repo.getRecentPosts();
  }

  /// Manually reloads recent recreation posts from Firestore.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(socialRepositoryProvider);
      return repo.getRecentPosts();
    });
  }

  /// Publishes a new recreation pair to the social feed.
  Future<void> publishPost({
    required String ownerId,
    required String ownerDisplayName,
    required String referenceImageUrl,
    required String recreationImageUrl,
    String? caption,
    String visibility = 'public',
  }) async {
    final repo = ref.read(socialRepositoryProvider);
    final post = CloudPost(
      id: 'post_${DateTime.now().millisecondsSinceEpoch}',
      ownerId: ownerId,
      ownerDisplayName: ownerDisplayName,
      referenceImageUrl: referenceImageUrl,
      recreationImageUrl: recreationImageUrl,
      createdAt: DateTime.now(),
      caption: caption,
      visibility: visibility,
    );

    await repo.createPost(post);
    AppLogger.i('Published post ${post.id}');
    await refresh();
  }

  /// Removes an owned post from the feed.
  Future<void> deletePost(String postId) async {
    final repo = ref.read(socialRepositoryProvider);
    await repo.deletePost(postId);
    await refresh();
  }

  /// Toggles like with optimistic UI update.
  Future<bool> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final repo = ref.read(socialRepositoryProvider);
    final isLikedNow = await repo.toggleLike(postId: postId, userId: userId);

    // Optimistically update the like count in the loaded posts list
    final currentPosts = state.value;
    if (currentPosts != null) {
      final updated = currentPosts.map((p) {
        if (p.id == postId) {
          final newCount = isLikedNow
              ? p.likeCount + 1
              : (p.likeCount > 0 ? p.likeCount - 1 : 0);
          return p.copyWith(likeCount: newCount);
        }
        return p;
      }).toList();
      state = AsyncData(updated);
    }

    return isLikedNow;
  }

  /// Adds a comment to a recreation post.
  Future<void> addComment({
    required String postId,
    required String authorId,
    required String authorDisplayName,
    required String content,
  }) async {
    final repo = ref.read(socialRepositoryProvider);
    final comment = PostComment(
      id: 'cmt_${DateTime.now().millisecondsSinceEpoch}',
      postId: postId,
      authorId: authorId,
      authorDisplayName: authorDisplayName,
      content: content.trim(),
      createdAt: DateTime.now(),
    );
    await repo.addComment(comment);
    ref.invalidate(postCommentsProvider(postId));
  }

  /// Submits a moderation report against a post or creator.
  Future<void> reportPost({
    required String postId,
    required String reporterId,
    required String reason,
  }) async {
    final repo = ref.read(socialRepositoryProvider);
    final report = UserReport(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
      reporterId: reporterId,
      targetType: 'post',
      targetId: postId,
      reason: reason,
      createdAt: DateTime.now(),
    );
    await repo.reportContent(report);
  }
}

/// Provider for [SocialFeedNotifier].
final socialFeedNotifierProvider =
    AsyncNotifierProvider<SocialFeedNotifier, List<CloudPost>>(
      SocialFeedNotifier.new,
    );
