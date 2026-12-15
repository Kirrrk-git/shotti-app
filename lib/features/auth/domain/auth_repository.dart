import 'package:shotti_app/features/auth/domain/user_profile.dart';

/// Contract for Authentication service in Shotti.
///
/// Ensures presentation code is decoupled from Firebase Auth SDK types.
abstract class AuthRepository {
  /// Stream emitting user profile updates on sign-in, sign-out, or token refresh.
  Stream<UserProfile?> get authStateChanges;

  /// Returns the current active user profile, or null if unauthenticated.
  UserProfile? get currentUser;

  /// Waits for Firebase initialization and initial auth persistence hydration
  /// on cold start, returning the restored user profile if signed in.
  Future<UserProfile?> restoreCurrentUser();

  /// Signs in anonymously for zero-friction guest cloud capabilities.
  Future<UserProfile> signInAnonymously();

  /// Signs in with existing email and password credentials.
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  });

  /// Registers a new user account with email, password, and display name.
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  });

  /// Signs in with a Google account via Firebase OAuth provider flow.
  Future<UserProfile> signInWithGoogle();

  /// Signs out of the active session.
  Future<void> signOut();
}
