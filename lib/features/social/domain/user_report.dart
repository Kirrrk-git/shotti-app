/// Domain model representing a moderation report (for spam, inappropriate content, harassment).
class UserReport {
  const UserReport({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String reporterId;
  final String targetType; // 'post' or 'user'
  final String targetId;
  final String reason;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'target_type': targetType,
      'target_id': targetId,
      'reason': reason,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory UserReport.fromMap(Map<String, dynamic> map, {String? docId}) {
    return UserReport(
      id: docId ?? (map['id'] as String? ?? ''),
      reporterId: map['reporter_id'] as String? ?? '',
      targetType: map['target_type'] as String? ?? 'post',
      targetId: map['target_id'] as String? ?? '',
      reason: map['reason'] as String? ?? 'inappropriate',
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}
