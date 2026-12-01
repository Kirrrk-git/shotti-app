import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/domain/post_comment.dart';
import 'package:shotti_app/features/social/domain/social_repository.dart';
import 'package:shotti_app/features/social/domain/user_report.dart';
import 'package:shotti_app/features/social/presentation/social_controller.dart';

class FakeSocialRepository implements SocialRepository {
  final List<CloudPost> _posts = [];
  final Map<String, UserProfile> _profiles = {};
  final Map<String, Set<String>> _likes = {};
  final Map<String, List<PostComment>> _comments = {};
  final List<UserReport> _reports = [];

  @override
  Future<List<CloudPost>> getRecentPosts({int limit = 20}) async {
    return List.unmodifiable(_posts.take(limit));
  }

  @override
  Future<List<CloudPost>> getFriendsFeed(
    List<String> friendIds, {
    int limit = 20,
  }) async {
    return List.unmodifiable(
      _posts.where((p) => friendIds.contains(p.ownerId)).take(limit),
    );
  }

  @override
  Future<void> createPost(CloudPost post) async {
    _posts.insert(0, post);
  }

  @override
  Future<void> deletePost(String postId) async {
    _posts.removeWhere((p) => p.id == postId);
  }

  @override
  Future<UserProfile?> fetchUserProfile(String uid) async {
    return _profiles[uid];
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    _profiles[profile.uid] = profile;
  }

  @override
  Future<bool> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final userSet = _likes.putIfAbsent(postId, () => <String>{});
    final postIndex = _posts.indexWhere((p) => p.id == postId);

    if (userSet.contains(userId)) {
      userSet.remove(userId);
      if (postIndex != -1) {
        _posts[postIndex] = _posts[postIndex].copyWith(
          likeCount: _posts[postIndex].likeCount > 0
              ? _posts[postIndex].likeCount - 1
              : 0,
        );
      }
      return false;
    } else {
      userSet.add(userId);
      if (postIndex != -1) {
        _posts[postIndex] = _posts[postIndex].copyWith(
          likeCount: _posts[postIndex].likeCount + 1,
        );
      }
      return true;
    }
  }

  @override
  Future<bool> hasUserLiked({
    required String postId,
    required String userId,
  }) async {
    return _likes[postId]?.contains(userId) ?? false;
  }

  @override
  Future<List<PostComment>> getComments(String postId) async {
    return List.unmodifiable(_comments[postId] ?? []);
  }

  @override
  Future<void> addComment(PostComment comment) async {
    _comments.putIfAbsent(comment.postId, () => []).add(comment);
  }

  @override
  Future<void> reportContent(UserReport report) async {
    _reports.add(report);
  }
}

void main() {
  group('SocialFeedNotifier Unit Tests', () {
    late FakeSocialRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeSocialRepository();
      container = ProviderContainer(
        overrides: [socialRepositoryProvider.overrideWithValue(fakeRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial feed is empty when repository has no posts', () async {
      final posts = await container.read(socialFeedNotifierProvider.future);
      expect(posts, isEmpty);
    });

    test(
      'publishPost adds recreation post to feed and refreshes state',
      () async {
        final notifier = container.read(socialFeedNotifierProvider.notifier);

        await notifier.publishPost(
          ownerId: 'user_100',
          ownerDisplayName: 'Maria Shotti',
          referenceImageUrl: 'https://cloudinary.com/ref.jpg',
          recreationImageUrl: 'https://cloudinary.com/rec.jpg',
          caption: 'First recreation test!',
        );

        final feed = container.read(socialFeedNotifierProvider).value;
        expect(feed, isNotNull);
        expect(feed!.length, 1);
        expect(feed.first.ownerDisplayName, 'Maria Shotti');
        expect(feed.first.caption, 'First recreation test!');
      },
    );

    test('toggleLike optimistically updates post like count', () async {
      final notifier = container.read(socialFeedNotifierProvider.notifier);

      await notifier.publishPost(
        ownerId: 'user_100',
        ownerDisplayName: 'Maria',
        referenceImageUrl: 'ref',
        recreationImageUrl: 'rec',
      );

      final post = container.read(socialFeedNotifierProvider).value!.first;
      expect(post.likeCount, 0);

      final isLiked = await notifier.toggleLike(
        postId: post.id,
        userId: 'liker_1',
      );
      expect(isLiked, isTrue);

      final updatedPost = container
          .read(socialFeedNotifierProvider)
          .value!
          .first;
      expect(updatedPost.likeCount, 1);
    });

    test('addComment attaches comment to post', () async {
      final notifier = container.read(socialFeedNotifierProvider.notifier);

      await notifier.addComment(
        postId: 'post_123',
        authorId: 'author_1',
        authorDisplayName: 'Critic',
        content: 'Great lighting recreation!',
      );

      final comments = await fakeRepo.getComments('post_123');
      expect(comments.length, 1);
      expect(comments.first.content, 'Great lighting recreation!');
    });

    test('reportPost submits user moderation report', () async {
      final notifier = container.read(socialFeedNotifierProvider.notifier);

      await notifier.reportPost(
        postId: 'bad_post_1',
        reporterId: 'user_good',
        reason: 'Inappropriate content',
      );

      expect(fakeRepo._reports.length, 1);
      expect(fakeRepo._reports.first.targetId, 'bad_post_1');
    });

    test('deletePost removes owned recreation from feed', () async {
      final notifier = container.read(socialFeedNotifierProvider.notifier);

      await notifier.publishPost(
        ownerId: 'user_100',
        ownerDisplayName: 'Maria',
        referenceImageUrl: 'ref',
        recreationImageUrl: 'rec',
      );

      var feed = container.read(socialFeedNotifierProvider).value!;
      final postId = feed.first.id;

      await notifier.deletePost(postId);

      feed = container.read(socialFeedNotifierProvider).value!;
      expect(feed, isEmpty);
    });
  });
}
