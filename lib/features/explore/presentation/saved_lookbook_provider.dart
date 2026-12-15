import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared bookmark set for To-Shoot Queue references across References,
/// Studio Ready to Shoot strip, and In-Camera Reference Tray.
///
/// Persisted locally via [SharedPreferences] so user bookmarks survive restarts.
class SavedLookbookNotifier extends Notifier<Set<String>> {
  static const String _storageKey = 'shotti_saved_lookbook_v1';

  bool _hydrated = false;
  final Set<String> _localAdded = <String>{};
  final Set<String> _localRemoved = <String>{};

  @override
  Set<String> build() {
    _hydrated = false;
    _localAdded.clear();
    _localRemoved.clear();
    unawaited(_hydrate());
    return const <String>{};
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_storageKey) ?? const <String>[];
      if (!ref.mounted) return;
      final merged = <String>{...stored, ..._localAdded}
        ..removeAll(_localRemoved);
      _hydrated = true;
      state = Set<String>.unmodifiable(merged);
      if (_localAdded.isNotEmpty || _localRemoved.isNotEmpty) {
        await prefs.setStringList(_storageKey, merged.toList(growable: false));
      }
    } catch (_) {
      _hydrated = true;
    }
  }

  void toggle(String id) {
    final next = Set<String>.from(state);
    final bool added;
    if (next.contains(id)) {
      next.remove(id);
      added = false;
    } else {
      next.add(id);
      added = true;
    }
    if (!_hydrated) {
      if (added) {
        _localAdded.add(id);
        _localRemoved.remove(id);
      } else {
        _localRemoved.add(id);
        _localAdded.remove(id);
      }
    }
    state = Set<String>.unmodifiable(next);
    unawaited(_persist(next));
  }

  Future<void> _persist(Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, ids.toList(growable: false));
    } catch (_) {}
  }

  bool isSaved(String id) => state.contains(id);
}

final savedLookbookProvider =
    NotifierProvider<SavedLookbookNotifier, Set<String>>(
      SavedLookbookNotifier.new,
    );

/// Persisted hidden items when user picks "See less" in References.
class HiddenExploreNotifier extends Notifier<Set<String>> {
  static const String _storageKey = 'shotti_hidden_explore_v1';

  bool _hydrated = false;
  final Set<String> _localAdded = <String>{};
  final Set<String> _localRemoved = <String>{};

  @override
  Set<String> build() {
    _hydrated = false;
    _localAdded.clear();
    _localRemoved.clear();
    unawaited(_hydrate());
    return const <String>{};
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_storageKey) ?? const <String>[];
      if (!ref.mounted) return;
      final merged = <String>{...stored, ..._localAdded}
        ..removeAll(_localRemoved);
      _hydrated = true;
      state = Set<String>.unmodifiable(merged);
      if (_localAdded.isNotEmpty || _localRemoved.isNotEmpty) {
        await prefs.setStringList(_storageKey, merged.toList(growable: false));
      }
    } catch (_) {
      _hydrated = true;
    }
  }

  void hide(String id) {
    if (!_hydrated) {
      _localAdded.add(id);
      _localRemoved.remove(id);
    }
    final next = <String>{...state, id};
    state = Set<String>.unmodifiable(next);
    unawaited(_persist(next));
  }

  void restore(String id) {
    if (!_hydrated) {
      _localRemoved.add(id);
      _localAdded.remove(id);
    }
    final next = Set<String>.from(state)..remove(id);
    state = Set<String>.unmodifiable(next);
    unawaited(_persist(next));
  }

  Future<void> _persist(Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, ids.toList(growable: false));
    } catch (_) {}
  }
}

final hiddenExploreProvider =
    NotifierProvider<HiddenExploreNotifier, Set<String>>(
      HiddenExploreNotifier.new,
    );
