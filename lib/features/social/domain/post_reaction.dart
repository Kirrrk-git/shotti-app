/// Domain model representing a reaction (like/heart) on a shared recreation post.
class PostReaction {
  const PostReaction({
    required this.id,
    required this.postId,
    required this.userId,
    required this.reactionType,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String userId;
  final String reactionType;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'post_id': postId,
      'user_id': userId,
      'reaction_type': reactionType,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PostReaction.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PostReaction(
      id: docId ?? (map['id'] as String? ?? ''),
      postId: map['post_id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      reactionType: map['reaction_type'] as String? ?? 'like',
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostReaction &&
        other.id == id &&
        other.postId == postId &&
        other.userId == userId;
  }

  @override
  int get hashCode => Object.hash(id, postId, userId);
}
