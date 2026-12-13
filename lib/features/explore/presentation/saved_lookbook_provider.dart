import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared bookmark set for To-Shoot Queue references across References,
/// Studio Ready to Shoot strip, and In-Camera Reference Tray.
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

/// Session-scoped hidden items when user picks "See less" in References.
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
