import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';

/// Stable storage scope for unauthenticated or anonymous guest sessions.
const String kGuestAccountScope = 'guest';

/// Ownership tag applied to pre-isolation SQLite rows during v3 migration.
const String kLegacyUnscopedOwner = 'legacy_unscoped';

/// Derives the active storage namespace from [authNotifierProvider].
///
/// Signed-in non-anonymous accounts are isolated by Firebase `uid`; guest and
/// unauthenticated sessions share the dedicated `guest` namespace.
final activeAccountScopeProvider = Provider<String>((ref) {
  final user = ref.watch(authNotifierProvider).value;
  if (user != null && !user.isAnonymous && user.uid.trim().isNotEmpty) {
    return user.uid.trim();
  }
  return kGuestAccountScope;
});
