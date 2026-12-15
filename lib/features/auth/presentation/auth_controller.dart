import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/data/firebase_auth_repository.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/social/presentation/social_controller.dart';

/// Provider exposing the [AuthRepository] implementation.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

/// Stream provider for listening to real-time auth state updates.
final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

/// Async notifier for user authentication actions and status.
class AuthNotifier extends AsyncNotifier<UserProfile?> {
  @override
  FutureOr<UserProfile?> build() async {
    final repo = ref.watch(authRepositoryProvider);
    final sub = repo.authStateChanges.listen((user) {
      if (!ref.mounted) return;
      if (state.isLoading || state.value != user) {
        state = AsyncData(user);
      }
    });
    ref.onDispose(sub.cancel);
    return repo.restoreCurrentUser();
  }

  void _syncUserProfileBestEffort(UserProfile user) {
    if (user.isAnonymous) return;
    final socialRepo = ref.read(socialRepositoryProvider);
    unawaited(
      socialRepo.saveUserProfile(user).catchError((Object e) {
        AppLogger.w('Deferred profile sync skipped: $e');
      }),
    );
  }

  /// Initiates anonymous sign-in for seamless guest experience.
  Future<UserProfile> signInAnonymously() async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.signInAnonymously();
      state = AsyncData(user);
      return user;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Signs in with existing email and password.
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.signInWithEmailPassword(
        email: email,
        password: password,
      );
      state = AsyncData(user);
      _syncUserProfileBestEffort(user);
      return user;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Registers a new account with email, password, and display name.
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.registerWithEmailPassword(
        email: email,
        password: password,
        displayName: displayName,
      );
      state = AsyncData(user);
      _syncUserProfileBestEffort(user);
      return user;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Signs in with a Google account via Firebase OAuth flow.
  Future<UserProfile> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.signInWithGoogle();
      state = AsyncData(user);
      _syncUserProfileBestEffort(user);
      return user;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Signs out of the current session.
  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signOut();
      state = const AsyncData(null);
    } catch (e, st) {
      AppLogger.e('Sign-out error', error: e, stackTrace: st);
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

/// Provider for [AuthNotifier].
final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, UserProfile?>(
  AuthNotifier.new,
);
