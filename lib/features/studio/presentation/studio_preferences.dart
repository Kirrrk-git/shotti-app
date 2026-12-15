import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';

const String _kLaunchDirectlyToCameraKey = 'launch_directly_to_camera';

/// Persistent Studio preferences backed by [SharedPreferences], scoped per account.
class StudioPreferences {
  const StudioPreferences();

  String _keyFor(String scope) => '${_kLaunchDirectlyToCameraKey}_$scope';

  Future<bool> getLaunchDirectlyToCamera({
    String scope = kGuestAccountScope,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final scoped = prefs.getBool(_keyFor(scope));
      if (scoped != null) return scoped;
      if (scope == kGuestAccountScope) {
        return prefs.getBool(_kLaunchDirectlyToCameraKey) ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setLaunchDirectlyToCamera(
    bool enabled, {
    String scope = kGuestAccountScope,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyFor(scope), enabled);
    } catch (_) {
      // Non-fatal in restricted/test environments
    }
  }
}

/// Provider exposing [StudioPreferences] so tests can override behavior cleanly.
final studioPreferencesProvider = Provider<StudioPreferences>((ref) {
  return const StudioPreferences();
});

/// Reactive toggle state for "Launch directly to Camera" scoped per account.
class LaunchToCameraNotifier extends Notifier<bool> {
  String _activeScope = kGuestAccountScope;
  bool _hasLocalMutation = false;

  @override
  bool build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    _hasLocalMutation = false;
    unawaited(_loadInitial(scope));
    return false;
  }

  Future<void> _loadInitial(String scope) async {
    final enabled = await ref
        .read(studioPreferencesProvider)
        .getLaunchDirectlyToCamera(scope: scope);
    if (ref.mounted &&
        _activeScope == scope &&
        !_hasLocalMutation &&
        state != enabled) {
      state = enabled;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    final scope = _activeScope;
    _hasLocalMutation = true;
    state = enabled;
    await ref
        .read(studioPreferencesProvider)
        .setLaunchDirectlyToCamera(enabled, scope: scope);
  }
}

final launchDirectlyToCameraProvider =
    NotifierProvider<LaunchToCameraNotifier, bool>(LaunchToCameraNotifier.new);
