/// Lifecycle status of a recreation challenge.
enum ChallengeStatus {
  draft,
  invited,
  active,
  completed,
  expired,
  cancelled;

  static ChallengeStatus fromString(String val) {
    return ChallengeStatus.values.firstWhere(
      (e) => e.name == val.toLowerCase(),
      orElse: () => ChallengeStatus.active,
    );
  }
}

/// Domain model representing a recreation challenge prompt sent to friends or community.
class RecreationChallenge {
  const RecreationChallenge({
    required this.id,
    required this.creatorId,
    required this.creatorDisplayName,
    required this.referenceImageUrl,
    required this.referenceTitle,
    required this.status,
    required this.participantIds,
    required this.createdAt,
    this.deadline,
    this.description,
  });

  final String id;
  final String creatorId;
  final String creatorDisplayName;
  final String referenceImageUrl;
  final String referenceTitle;
  final ChallengeStatus status;
  final List<String> participantIds;
  final DateTime createdAt;
  final DateTime? deadline;
  final String? description;

  bool get isActive => status == ChallengeStatus.active;
  bool get isCompleted => status == ChallengeStatus.completed;
  bool get isExpired => deadline != null && DateTime.now().isAfter(deadline!);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'creator_id': creatorId,
      'creator_display_name': creatorDisplayName,
      'reference_image_url': referenceImageUrl,
      'reference_title': referenceTitle,
      'status': status.name,
      'participant_ids': participantIds,
      'created_at': createdAt.toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'description': description,
    };
  }

  factory RecreationChallenge.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return RecreationChallenge(
      id: docId ?? (map['id'] as String? ?? ''),
      creatorId: map['creator_id'] as String? ?? '',
      creatorDisplayName:
          map['creator_display_name'] as String? ?? 'Photographer',
      referenceImageUrl: map['reference_image_url'] as String? ?? '',
      referenceTitle: map['reference_title'] as String? ?? 'Inspiration',
      status: ChallengeStatus.fromString(map['status'] as String? ?? 'active'),
      participantIds: List<String>.from(map['participant_ids'] ?? []),
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      deadline: map['deadline'] != null
          ? DateTime.tryParse(map['deadline'] as String)
          : null,
      description: map['description'] as String?,
    );
  }

  RecreationChallenge copyWith({
    String? id,
    String? creatorId,
    String? creatorDisplayName,
    String? referenceImageUrl,
    String? referenceTitle,
    ChallengeStatus? status,
    List<String>? participantIds,
    DateTime? createdAt,
    DateTime? deadline,
    String? description,
  }) {
    return RecreationChallenge(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      creatorDisplayName: creatorDisplayName ?? this.creatorDisplayName,
      referenceImageUrl: referenceImageUrl ?? this.referenceImageUrl,
      referenceTitle: referenceTitle ?? this.referenceTitle,
      status: status ?? this.status,
      participantIds: participantIds ?? this.participantIds,
      createdAt: createdAt ?? this.createdAt,
      deadline: deadline ?? this.deadline,
      description: description ?? this.description,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecreationChallenge &&
        other.id == id &&
        other.creatorId == creatorId &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(id, creatorId, status);
}
