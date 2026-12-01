/// Domain model representing a shared reference/recreation pair post.
class CloudPost {
  const CloudPost({
    required this.id,
    required this.ownerId,
    required this.ownerDisplayName,
    required this.referenceImageUrl,
    required this.recreationImageUrl,
    required this.createdAt,
    this.caption,
    this.likeCount = 0,
    this.visibility = 'friends',
  });

  final String id;
  final String ownerId;
  final String ownerDisplayName;
  final String referenceImageUrl;
  final String recreationImageUrl;
  final DateTime createdAt;
  final String? caption;
  final int likeCount;
  final String visibility;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'owner_id': ownerId,
      'owner_display_name': ownerDisplayName,
      'reference_image_url': referenceImageUrl,
      'recreation_image_url': recreationImageUrl,
      'created_at': createdAt.toIso8601String(),
      'caption': caption,
      'like_count': likeCount,
      'visibility': visibility,
    };
  }

  factory CloudPost.fromMap(Map<String, dynamic> map, {String? docId}) {
    return CloudPost(
      id: docId ?? (map['id'] as String? ?? ''),
      ownerId: map['owner_id'] as String? ?? '',
      ownerDisplayName: map['owner_display_name'] as String? ?? 'Anonymous',
      referenceImageUrl: map['reference_image_url'] as String? ?? '',
      recreationImageUrl: map['recreation_image_url'] as String? ?? '',
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      caption: map['caption'] as String?,
      likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
      visibility: map['visibility'] as String? ?? 'friends',
    );
  }

  CloudPost copyWith({
    String? id,
    String? ownerId,
    String? ownerDisplayName,
    String? referenceImageUrl,
    String? recreationImageUrl,
    DateTime? createdAt,
    String? caption,
    int? likeCount,
    String? visibility,
  }) {
    return CloudPost(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ownerDisplayName: ownerDisplayName ?? this.ownerDisplayName,
      referenceImageUrl: referenceImageUrl ?? this.referenceImageUrl,
      recreationImageUrl: recreationImageUrl ?? this.recreationImageUrl,
      createdAt: createdAt ?? this.createdAt,
      caption: caption ?? this.caption,
      likeCount: likeCount ?? this.likeCount,
      visibility: visibility ?? this.visibility,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CloudPost &&
        other.id == id &&
        other.ownerId == ownerId &&
        other.ownerDisplayName == ownerDisplayName &&
        other.referenceImageUrl == referenceImageUrl &&
        other.recreationImageUrl == recreationImageUrl &&
        other.createdAt == createdAt &&
        other.caption == caption &&
        other.likeCount == likeCount &&
        other.visibility == visibility;
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ownerDisplayName,
    referenceImageUrl,
    recreationImageUrl,
    createdAt,
    caption,
    likeCount,
    visibility,
  );
}
