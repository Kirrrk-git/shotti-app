import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';

/// Firebase Authentication implementation of [AuthRepository].
///
/// Converts Firebase Auth SDK [fb_auth.User] instances into domain [UserProfile] models
/// to maintain a strict boundary between cloud SDK types and application logic.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb_auth.FirebaseAuth? firebaseAuth})
    : _overrideAuth = firebaseAuth;

  final fb_auth.FirebaseAuth? _overrideAuth;

  fb_auth.FirebaseAuth? get _authOrNull =>
      _overrideAuth ??
      (Firebase.apps.isNotEmpty ? fb_auth.FirebaseAuth.instance : null);

  Future<fb_auth.FirebaseAuth> _requireAuth() async {
    final existing = _authOrNull;
    if (existing != null) return existing;
    await AppBootstrap.ensureFirebaseReady(timeout: const Duration(seconds: 6));
    final resolved = _authOrNull;
    if (resolved == null) {
      throw StateError('Firebase Auth is offline or not configured.');
    }
    return resolved;
  }

  @override
  Stream<UserProfile?> get authStateChanges async* {
    var auth = _authOrNull;
    if (auth == null) {
      await AppBootstrap.ensureFirebaseReady(
        timeout: const Duration(seconds: 6),
      );
      auth = _authOrNull;
    }
    if (auth == null) {
      yield null;
      return;
    }
    yield* auth.userChanges().map(_mapFirebaseUser);
  }

  @override
  UserProfile? get currentUser {
    final auth = _authOrNull;
    if (auth == null) return null;
    return _mapFirebaseUser(auth.currentUser);
  }

  @override
  Future<UserProfile?> restoreCurrentUser() async {
    final auth = await _ensureAuthOrNull();
    if (auth == null) return null;

    final existing = auth.currentUser;
    if (existing != null) {
      return _mapFirebaseUser(existing);
    }

    try {
      final hydrated = await auth.authStateChanges().first.timeout(
        const Duration(seconds: 3),
        onTimeout: () => auth.currentUser,
      );
      return _mapFirebaseUser(hydrated);
    } catch (_) {
      return _mapFirebaseUser(auth.currentUser);
    }
  }

  Future<fb_auth.FirebaseAuth?> _ensureAuthOrNull() async {
    final existing = _authOrNull;
    if (existing != null) return existing;
    await AppBootstrap.ensureFirebaseReady(timeout: const Duration(seconds: 6));
    return _authOrNull;
  }

  @override
  Future<UserProfile> signInAnonymously() async {
    final auth = await _requireAuth();
    try {
      final credential = await auth.signInAnonymously();
      final user = credential.user;
      if (user == null) {
        throw Exception('Anonymous sign-in produced a null user.');
      }
      AppLogger.i('Signed in anonymously: ${user.uid}');
      return _mapFirebaseUser(user)!;
    } catch (e, st) {
      AppLogger.e('Failed to sign in anonymously', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final auth = await _requireAuth();
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Sign-in produced a null user.');
      }
      AppLogger.i('Signed in with email: ${user.email} (${user.uid})');
      return _mapFirebaseUser(user)!;
    } catch (e, st) {
      AppLogger.e(
        'Failed to sign in with email/password',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final auth = await _requireAuth();
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Registration produced a null user.');
      }
      if (displayName.trim().isNotEmpty) {
        await user.updateDisplayName(displayName.trim());
      }
      AppLogger.i('Registered user account: ${user.email} (${user.uid})');
      return _mapFirebaseUser(auth.currentUser ?? user)!;
    } catch (e, st) {
      AppLogger.e(
        'Failed to register with email/password',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    final auth = await _requireAuth();
    try {
      final provider = fb_auth.GoogleAuthProvider();
      provider.addScope('email');
      provider.addScope('profile');
      provider.setCustomParameters(const {'prompt': 'select_account'});
      final credential = kIsWeb
          ? await auth.signInWithPopup(provider)
          : await auth.signInWithProvider(provider);
      final user = credential.user;
      if (user == null) {
        throw Exception('Google sign-in produced a null user.');
      }
      AppLogger.i('Signed in with Google: ${user.email} (${user.uid})');
      return _mapFirebaseUser(user)!;
    } on fb_auth.FirebaseAuthException catch (e, st) {
      AppLogger.e(
        'Failed to sign in with Google [${e.code}]: ${e.message}',
        error: e,
        stackTrace: st,
      );
      throw Exception('[${e.code}] ${e.message ?? 'Google sign-in failed'}');
    } catch (e, st) {
      AppLogger.e('Failed to sign in with Google', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    final auth = _authOrNull;
    if (auth == null) return;
    try {
      await auth.signOut();
      AppLogger.i('User signed out.');
    } catch (e, st) {
      AppLogger.e('Failed to sign out', error: e, stackTrace: st);
      rethrow;
    }
  }

  UserProfile? _mapFirebaseUser(fb_auth.User? user) {
    if (user == null) return null;
    return UserProfile(
      uid: user.uid,
      isAnonymous: user.isAnonymous,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
      email: user.email,
      displayName: user.displayName,
      avatarUrl: user.photoURL,
    );
  }
}
