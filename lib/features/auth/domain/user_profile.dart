/// Domain representation of an authenticated or guest user profile in Shotti.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.isAnonymous,
    required this.createdAt,
    this.email,
    this.displayName,
    this.avatarUrl,
    this.bio,
  });

  final String uid;
  final bool isAnonymous;
  final DateTime createdAt;
  final String? email;
  final String? displayName;
  final String? avatarUrl;
  final String? bio;

  String get effectiveName {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    if (email != null && email!.isNotEmpty) {
      return email!.split('@').first;
    }
    return isAnonymous ? 'Guest Photographer' : 'Shotti Creator';
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'is_anonymous': isAnonymous,
      'created_at': createdAt.toIso8601String(),
      'email': email,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'bio': bio,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'] as String,
      isAnonymous: map['is_anonymous'] as bool? ?? true,
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      email: map['email'] as String?,
      displayName: map['display_name'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      bio: map['bio'] as String?,
    );
  }

  UserProfile copyWith({
    String? uid,
    bool? isAnonymous,
    DateTime? createdAt,
    String? email,
    String? displayName,
    String? avatarUrl,
    String? bio,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      createdAt: createdAt ?? this.createdAt,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.uid == uid &&
        other.isAnonymous == isAnonymous &&
        other.createdAt == createdAt &&
        other.email == email &&
        other.displayName == displayName &&
        other.avatarUrl == avatarUrl &&
        other.bio == bio;
  }

  @override
  int get hashCode => Object.hash(
    uid,
    isAnonymous,
    createdAt,
    email,
    displayName,
    avatarUrl,
    bio,
  );
}
