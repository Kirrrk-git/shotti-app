/// Domain model representing a user's forgiving recreation streak and weekly challenge cadence.
class RecreationStreak {
  const RecreationStreak({
    required this.userId,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastActiveDate,
    this.isWeeklyPromptEnabled = true,
  });

  final String userId;
  final int currentStreak;
  final int longestStreak;
  final DateTime lastActiveDate;
  final bool isWeeklyPromptEnabled;

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'last_active_date': lastActiveDate.toIso8601String(),
      'is_weekly_prompt_enabled': isWeeklyPromptEnabled,
    };
  }

  factory RecreationStreak.fromMap(Map<String, dynamic> map, {String? docId}) {
    return RecreationStreak(
      userId: docId ?? (map['user_id'] as String? ?? ''),
      currentStreak: (map['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (map['longest_streak'] as num?)?.toInt() ?? 0,
      lastActiveDate: DateTime.parse(
        map['last_active_date'] as String? ?? DateTime.now().toIso8601String(),
      ),
      isWeeklyPromptEnabled: map['is_weekly_prompt_enabled'] as bool? ?? true,
    );
  }

  RecreationStreak copyWith({
    String? userId,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastActiveDate,
    bool? isWeeklyPromptEnabled,
  }) {
    return RecreationStreak(
      userId: userId ?? this.userId,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      isWeeklyPromptEnabled:
          isWeeklyPromptEnabled ?? this.isWeeklyPromptEnabled,
    );
  }
}
