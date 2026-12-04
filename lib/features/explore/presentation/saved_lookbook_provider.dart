import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared bookmark set for lookbook references across Discover, Search, and Profile.
class SavedLookbookNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void toggle(String id) {
    final next = Set<String>.from(state);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
  }

  bool isSaved(String id) => state.contains(id);
}

final savedLookbookProvider =
    NotifierProvider<SavedLookbookNotifier, Set<String>>(
      SavedLookbookNotifier.new,
    );

/// Shared heart-react state for Discover and Search cards.
class LikedExploreNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void toggle(String id) {
    final next = Set<String>.from(state);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
  }

  bool isLiked(String id) => state.contains(id);
}

final likedExploreProvider =
    NotifierProvider<LikedExploreNotifier, Set<String>>(
      LikedExploreNotifier.new,
    );

/// Session-scoped hidden items when user picks "See less like this" in Explore.
class HiddenExploreNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void hide(String id) {
    state = {...state, id};
  }

  void restore(String id) {
    final next = Set<String>.from(state);
    next.remove(id);
    state = next;
  }
}

final hiddenExploreProvider =
    NotifierProvider<HiddenExploreNotifier, Set<String>>(
      HiddenExploreNotifier.new,
    );
