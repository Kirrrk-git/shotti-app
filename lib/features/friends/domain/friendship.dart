/// Status representing the state of a friendship relationship.
enum FriendshipStatus {
  pending,
  accepted,
  declined,
  blocked;

  static FriendshipStatus fromString(String val) {
    return FriendshipStatus.values.firstWhere(
      (e) => e.name == val.toLowerCase(),
      orElse: () => FriendshipStatus.pending,
    );
  }
}

/// Domain model representing a friendship or friend invitation in Shotti.
class Friendship {
  const Friendship({
    required this.id,
    required this.senderId,
    required this.senderDisplayName,
    required this.receiverId,
    required this.receiverDisplayName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String senderId;
  final String senderDisplayName;
  final String receiverId;
  final String receiverDisplayName;
  final FriendshipStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAccepted => status == FriendshipStatus.accepted;
  bool get isPending => status == FriendshipStatus.pending;
  bool get isBlocked => status == FriendshipStatus.blocked;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender_id': senderId,
      'sender_display_name': senderDisplayName,
      'receiver_id': receiverId,
      'receiver_display_name': receiverDisplayName,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Friendship.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Friendship(
      id: docId ?? (map['id'] as String? ?? ''),
      senderId: map['sender_id'] as String? ?? '',
      senderDisplayName:
          map['sender_display_name'] as String? ?? 'Photographer',
      receiverId: map['receiver_id'] as String? ?? '',
      receiverDisplayName:
          map['receiver_display_name'] as String? ?? 'Photographer',
      status: FriendshipStatus.fromString(
        map['status'] as String? ?? 'pending',
      ),
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        map['updated_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Friendship copyWith({
    String? id,
    String? senderId,
    String? senderDisplayName,
    String? receiverId,
    String? receiverDisplayName,
    FriendshipStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Friendship(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderDisplayName: senderDisplayName ?? this.senderDisplayName,
      receiverId: receiverId ?? this.receiverId,
      receiverDisplayName: receiverDisplayName ?? this.receiverDisplayName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Friendship &&
        other.id == id &&
        other.senderId == senderId &&
        other.receiverId == receiverId &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(id, senderId, receiverId, status);
}
