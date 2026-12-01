/// Domain model representing a recreation photo submitted by a participant for a challenge.
class ChallengeEntry {
  const ChallengeEntry({
    required this.id,
    required this.challengeId,
    required this.participantId,
    required this.participantDisplayName,
    required this.recreationImageUrl,
    required this.submittedAt,
    this.notes,
    this.likeCount = 0,
  });

  final String id;
  final String challengeId;
  final String participantId;
  final String participantDisplayName;
  final String recreationImageUrl;
  final DateTime submittedAt;
  final String? notes;
  final int likeCount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'challenge_id': challengeId,
      'participant_id': participantId,
      'participant_display_name': participantDisplayName,
      'recreation_image_url': recreationImageUrl,
      'submitted_at': submittedAt.toIso8601String(),
      'notes': notes,
      'like_count': likeCount,
    };
  }

  factory ChallengeEntry.fromMap(Map<String, dynamic> map, {String? docId}) {
    return ChallengeEntry(
      id: docId ?? (map['id'] as String? ?? ''),
      challengeId: map['challenge_id'] as String? ?? '',
      participantId: map['participant_id'] as String? ?? '',
      participantDisplayName:
          map['participant_display_name'] as String? ?? 'Photographer',
      recreationImageUrl: map['recreation_image_url'] as String? ?? '',
      submittedAt: DateTime.parse(
        map['submitted_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      notes: map['notes'] as String?,
      likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChallengeEntry &&
        other.id == id &&
        other.challengeId == challengeId &&
        other.participantId == participantId;
  }

  @override
  int get hashCode => Object.hash(id, challengeId, participantId);
}
