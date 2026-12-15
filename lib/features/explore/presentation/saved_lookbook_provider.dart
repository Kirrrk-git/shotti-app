import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';

/// Shared bookmark set for To-Shoot Queue references across References,
/// Studio Ready to Shoot strip, and In-Camera Reference Tray.
///
/// Persisted per account UID via [SharedPreferences].
class SavedLookbookNotifier extends Notifier<Set<String>> {
  static const String _storagePrefix = 'shotti_saved_lookbook_v2_';

  String _activeScope = kGuestAccountScope;
  bool _hydrated = false;
  final Set<String> _localAdded = <String>{};
  final Set<String> _localRemoved = <String>{};

  @override
  Set<String> build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    _hydrated = false;
    _localAdded.clear();
    _localRemoved.clear();
    unawaited(_hydrate(scope));
    return const <String>{};
  }

  String _keyFor(String scope) => '$_storagePrefix$scope';

  Future<void> _hydrate(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_keyFor(scope)) ?? const <String>[];
      if (!ref.mounted || _activeScope != scope) return;
      final merged = <String>{...stored, ..._localAdded}
        ..removeAll(_localRemoved);
      _hydrated = true;
      state = Set<String>.unmodifiable(merged);
      if (_localAdded.isNotEmpty || _localRemoved.isNotEmpty) {
        await prefs.setStringList(
          _keyFor(scope),
          merged.toList(growable: false),
        );
      }
    } catch (_) {
      if (_activeScope == scope) {
        _hydrated = true;
      }
    }
  }

  void toggle(String id) {
    final scope = _activeScope;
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
    unawaited(_persist(scope, next));
  }

  Future<void> _persist(String scope, Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _activeScope != scope) return;
      await prefs.setStringList(_keyFor(scope), ids.toList(growable: false));
    } catch (_) {}
  }

  bool isSaved(String id) => state.contains(id);
}

final savedLookbookProvider =
    NotifierProvider<SavedLookbookNotifier, Set<String>>(
      SavedLookbookNotifier.new,
    );

/// Persisted hidden items per account when user picks "See less" in References.
class HiddenExploreNotifier extends Notifier<Set<String>> {
  static const String _storagePrefix = 'shotti_hidden_explore_v2_';

  String _activeScope = kGuestAccountScope;
  bool _hydrated = false;
  final Set<String> _localAdded = <String>{};
  final Set<String> _localRemoved = <String>{};

  @override
  Set<String> build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    _hydrated = false;
    _localAdded.clear();
    _localRemoved.clear();
    unawaited(_hydrate(scope));
    return const <String>{};
  }

  String _keyFor(String scope) => '$_storagePrefix$scope';

  Future<void> _hydrate(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_keyFor(scope)) ?? const <String>[];
      if (!ref.mounted || _activeScope != scope) return;
      final merged = <String>{...stored, ..._localAdded}
        ..removeAll(_localRemoved);
      _hydrated = true;
      state = Set<String>.unmodifiable(merged);
      if (_localAdded.isNotEmpty || _localRemoved.isNotEmpty) {
        await prefs.setStringList(
          _keyFor(scope),
          merged.toList(growable: false),
        );
      }
    } catch (_) {
      if (_activeScope == scope) {
        _hydrated = true;
      }
    }
  }

  void hide(String id) {
    final scope = _activeScope;
    if (!_hydrated) {
      _localAdded.add(id);
      _localRemoved.remove(id);
    }
    final next = <String>{...state, id};
    state = Set<String>.unmodifiable(next);
    unawaited(_persist(scope, next));
  }

  void restore(String id) {
    final scope = _activeScope;
    if (!_hydrated) {
      _localRemoved.add(id);
      _localAdded.remove(id);
    }
    final next = Set<String>.from(state)..remove(id);
    state = Set<String>.unmodifiable(next);
    unawaited(_persist(scope, next));
  }

  Future<void> _persist(String scope, Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _activeScope != scope) return;
      await prefs.setStringList(_keyFor(scope), ids.toList(growable: false));
    } catch (_) {}
  }
}

final hiddenExploreProvider =
    NotifierProvider<HiddenExploreNotifier, Set<String>>(
      HiddenExploreNotifier.new,
    );
