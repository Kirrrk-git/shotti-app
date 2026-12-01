import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared bookmark set for lookbook references across Explore and Profile.
class SavedLookbookNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {
    'demo_floral_portrait',
    'demo_headphones_portrait',
    'demo_botanical_shadow',
    'demo_pastel_clouds',
    'sample_flatlay',
  };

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
