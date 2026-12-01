import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kOnboardingCompletedKey = 'has_completed_onboarding';
const String _kPreferredShotStyleKey = 'preferred_shot_style';

/// Persistent onboarding preferences repository backed by SharedPreferences.
class OnboardingPreferences {
  const OnboardingPreferences();

  Future<bool> isOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kOnboardingCompletedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> markCompleted({String? shotStyleId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kOnboardingCompletedKey, true);
      if (shotStyleId != null && shotStyleId.isNotEmpty) {
        await prefs.setString(_kPreferredShotStyleKey, shotStyleId);
      }
    } catch (_) {
      // Non-fatal in restricted/test environments
    }
  }

  Future<String?> getPreferredShotStyle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kPreferredShotStyleKey);
    } catch (_) {
      return null;
    }
  }
}

/// Provider exposing [OnboardingPreferences] so tests can cleanly override first-run behavior.
final onboardingPreferencesProvider = Provider<OnboardingPreferences>((ref) {
  return const OnboardingPreferences();
});
