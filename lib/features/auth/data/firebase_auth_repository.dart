import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';

/// Firebase Authentication implementation of [AuthRepository].
///
/// Converts Firebase Auth SDK [fb_auth.User] instances into domain [UserProfile] models
/// to maintain a strict boundary between cloud SDK types and application logic.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb_auth.FirebaseAuth? firebaseAuth})
    : _firebaseAuth =
          firebaseAuth ??
          (Firebase.apps.isNotEmpty ? fb_auth.FirebaseAuth.instance : null);

  final fb_auth.FirebaseAuth? _firebaseAuth;

  @override
  Stream<UserProfile?> get authStateChanges {
    final auth = _firebaseAuth;
    if (auth == null) return Stream.value(null);
    return auth.authStateChanges().map(_mapFirebaseUser);
  }

  @override
  UserProfile? get currentUser {
    final auth = _firebaseAuth;
    if (auth == null) return null;
    return _mapFirebaseUser(auth.currentUser);
  }

  @override
  Future<UserProfile> signInAnonymously() async {
    final auth = _firebaseAuth;
    if (auth == null) {
      throw StateError('Firebase Auth is offline or not configured.');
    }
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
    final auth = _firebaseAuth;
    if (auth == null) {
      throw StateError('Firebase Auth is offline or not configured.');
    }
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
    final auth = _firebaseAuth;
    if (auth == null) {
      throw StateError('Firebase Auth is offline or not configured.');
    }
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
    final auth = _firebaseAuth;
    if (auth == null) {
      throw StateError('Firebase Auth is offline or not configured.');
    }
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
    final auth = _firebaseAuth;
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
