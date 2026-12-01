/// Domain model representing a text commentary/tip on a shared recreation post.
class PostComment {
  const PostComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorDisplayName,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String authorId;
  final String authorDisplayName;
  final String content;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'post_id': postId,
      'author_id': authorId,
      'author_display_name': authorDisplayName,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PostComment.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PostComment(
      id: docId ?? (map['id'] as String? ?? ''),
      postId: map['post_id'] as String? ?? '',
      authorId: map['author_id'] as String? ?? '',
      authorDisplayName:
          map['author_display_name'] as String? ?? 'Photographer',
      content: map['content'] as String? ?? '',
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostComment &&
        other.id == id &&
        other.postId == postId &&
        other.authorId == authorId;
  }

  @override
  int get hashCode => Object.hash(id, postId, authorId);
}
