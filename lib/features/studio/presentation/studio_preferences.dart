import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kLaunchDirectlyToCameraKey = 'launch_directly_to_camera';

/// Persistent Studio preferences backed by [SharedPreferences].
class StudioPreferences {
  const StudioPreferences();

  Future<bool> getLaunchDirectlyToCamera() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kLaunchDirectlyToCameraKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setLaunchDirectlyToCamera(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kLaunchDirectlyToCameraKey, enabled);
    } catch (_) {
      // Non-fatal in restricted/test environments
    }
  }
}

/// Provider exposing [StudioPreferences] so tests can override behavior cleanly.
final studioPreferencesProvider = Provider<StudioPreferences>((ref) {
  return const StudioPreferences();
});

/// Reactive toggle state for "Launch directly to Camera" on returning cold opens.
class LaunchToCameraNotifier extends Notifier<bool> {
  @override
  bool build() {
    _loadInitial();
    return false;
  }

  Future<void> _loadInitial() async {
    final enabled = await ref
        .read(studioPreferencesProvider)
        .getLaunchDirectlyToCamera();
    if (ref.mounted && state != enabled) {
      state = enabled;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    await ref
        .read(studioPreferencesProvider)
        .setLaunchDirectlyToCamera(enabled);
  }
}

final launchDirectlyToCameraProvider =
    NotifierProvider<LaunchToCameraNotifier, bool>(LaunchToCameraNotifier.new);
