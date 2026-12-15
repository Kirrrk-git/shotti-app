import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/domain/post_comment.dart';
import 'package:shotti_app/features/social/domain/social_repository.dart';
import 'package:shotti_app/features/social/domain/user_report.dart';

/// Cloud Firestore implementation of [SocialRepository].
///
/// Encapsulates all Firestore queries, document references, and serialization
/// to shield domain and presentation layers from Firebase SDK dependencies.
class FirestoreSocialRepository implements SocialRepository {
  FirestoreSocialRepository({FirebaseFirestore? firestore})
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

  CollectionReference<Map<String, dynamic>>? get _postsCol =>
      _firestore?.collection('posts');

  CollectionReference<Map<String, dynamic>>? get _usersCol =>
      _firestore?.collection('users');

  CollectionReference<Map<String, dynamic>>? get _reportsCol =>
      _firestore?.collection('reports');

  @override
  Future<List<CloudPost>> getRecentPosts({int limit = 20}) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return [];
    try {
      final query = await col
          .where('visibility', isEqualTo: 'public')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return query.docs.map(_mapDocToPost).toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to fetch recent public posts from Firestore',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<List<CloudPost>> getFriendsFeed(
    List<String> friendIds, {
    int limit = 20,
  }) async {
    if (friendIds.isEmpty) return [];
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return [];

    try {
      // Firestore whereIn supports up to 30 items
      final chunk = friendIds.take(30).toList();
      final query = await col
          .where('owner_id', whereIn: chunk)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return query.docs.map(_mapDocToPost).toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to fetch friends feed from Firestore',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<void> createPost(CloudPost post) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) {
      throw StateError('Cloud Firestore is offline or not configured.');
    }
    try {
      final docRef = post.id.isNotEmpty ? col.doc(post.id) : col.doc();
      final data = {
        'id': docRef.id,
        'owner_id': post.ownerId,
        'owner_display_name': post.ownerDisplayName,
        'reference_image_url': post.referenceImageUrl,
        'recreation_image_url': post.recreationImageUrl,
        'created_at': post.createdAt.toIso8601String(),
        'caption': post.caption,
        'like_count': post.likeCount,
        'visibility': post.visibility,
      };

      await docRef.set(data, SetOptions(merge: true));
      AppLogger.i('Created post ${docRef.id} in Cloud Firestore');
    } catch (e, st) {
      AppLogger.e(
        'Failed to create post in Firestore',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<void> deletePost(String postId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return;
    try {
      await col.doc(postId).delete();
      AppLogger.i('Deleted post $postId from Cloud Firestore');
    } catch (e, st) {
      AppLogger.e('Failed to delete post $postId', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<UserProfile?> fetchUserProfile(String uid) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('users') ?? _usersCol;
    if (col == null) return null;
    try {
      final doc = await col.doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return UserProfile.fromMap(doc.data()!);
    } catch (e, st) {
      AppLogger.e(
        'Failed to fetch user profile for $uid',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('users') ?? _usersCol;
    if (col == null) return;
    try {
      await col.doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
      AppLogger.i('Saved user profile for ${profile.uid} in Cloud Firestore');
    } catch (e, st) {
      AppLogger.e(
        'Failed to save user profile for ${profile.uid}',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<bool> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return false;
    try {
      final likeRef = col.doc(postId).collection('likes').doc(userId);
      final postRef = col.doc(postId);

      final likeDoc = await likeRef.get();
      if (likeDoc.exists) {
        // Unlike
        await likeRef.delete();
        await postRef.update({'like_count': FieldValue.increment(-1)});
        return false;
      } else {
        // Like
        await likeRef.set({
          'user_id': userId,
          'created_at': DateTime.now().toIso8601String(),
        });
        await postRef.update({'like_count': FieldValue.increment(1)});
        return true;
      }
    } catch (e, st) {
      AppLogger.e('Failed to toggle like on $postId', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<bool> hasUserLiked({
    required String postId,
    required String userId,
  }) async {
    if (userId.isEmpty) return false;
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return false;
    try {
      final doc = await col.doc(postId).collection('likes').doc(userId).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<PostComment>> getComments(String postId) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return [];
    try {
      final snap = await col
          .doc(postId)
          .collection('comments')
          .orderBy('created_at', descending: false)
          .limit(50)
          .get();

      return snap.docs
          .map((d) => PostComment.fromMap(d.data(), docId: d.id))
          .toList();
    } catch (e, st) {
      AppLogger.e(
        'Failed to get comments for $postId',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  @override
  Future<void> addComment(PostComment comment) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('posts') ?? _postsCol;
    if (col == null) return;
    try {
      final docRef = col
          .doc(comment.postId)
          .collection('comments')
          .doc(comment.id.isNotEmpty ? comment.id : null);

      await docRef.set(comment.toMap());
      AppLogger.i('Added comment ${docRef.id} to post ${comment.postId}');
    } catch (e, st) {
      AppLogger.e('Failed to add comment', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<void> reportContent(UserReport report) async {
    final fs = await _ensureFirestore();
    final col = fs?.collection('reports') ?? _reportsCol;
    if (col == null) return;
    try {
      final docRef = col.doc(report.id.isNotEmpty ? report.id : null);
      await docRef.set(report.toMap());
      AppLogger.i('Submitted moderation report ${docRef.id}');
    } catch (e, st) {
      AppLogger.e('Failed to submit report', error: e, stackTrace: st);
      rethrow;
    }
  }

  CloudPost _mapDocToPost(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    DateTime createdAt;
    final rawCreatedAt = data['created_at'];
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    return CloudPost(
      id: doc.id,
      ownerId: data['owner_id'] as String? ?? '',
      ownerDisplayName: data['owner_display_name'] as String? ?? 'Photographer',
      referenceImageUrl: data['reference_image_url'] as String? ?? '',
      recreationImageUrl: data['recreation_image_url'] as String? ?? '',
      createdAt: createdAt,
      caption: data['caption'] as String?,
      likeCount: (data['like_count'] as num?)?.toInt() ?? 0,
      visibility: data['visibility'] as String? ?? 'public',
    );
  }
}
