import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';

class FakeAuthRepository implements AuthRepository {
  UserProfile? _current;
  final _controller = StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  UserProfile? get currentUser => _current;

  @override
  Future<UserProfile> signInAnonymously() async {
    final profile = UserProfile(
      uid: 'guest_123',
      isAnonymous: true,
      createdAt: DateTime.now(),
    );
    _current = profile;
    _controller.add(profile);
    return profile;
  }

  @override
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final profile = UserProfile(
      uid: 'member_456',
      isAnonymous: false,
      createdAt: DateTime.now(),
      email: email,
      displayName: 'Member One',
    );
    _current = profile;
    _controller.add(profile);
    return profile;
  }

  @override
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final profile = UserProfile(
      uid: 'registered_789',
      isAnonymous: false,
      createdAt: DateTime.now(),
      email: email,
      displayName: displayName,
    );
    _current = profile;
    _controller.add(profile);
    return profile;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('AuthNotifier Unit Tests', () {
    late FakeAuthRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeAuthRepository();
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
    });

    tearDown(() {
      fakeRepo.dispose();
      container.dispose();
    });

    test('Initial state is null when no user is signed in', () async {
      final user = await container.read(authNotifierProvider.future);
      expect(user, isNull);
    });

    test('signInAnonymously sets anonymous user in state', () async {
      final notifier = container.read(authNotifierProvider.notifier);
      final user = await notifier.signInAnonymously();

      expect(user.isAnonymous, isTrue);
      expect(user.uid, 'guest_123');

      final state = container.read(authNotifierProvider).value;
      expect(state?.uid, 'guest_123');
    });

    test('registerWithEmailPassword creates member with displayName', () async {
      final notifier = container.read(authNotifierProvider.notifier);
      final user = await notifier.registerWithEmailPassword(
        email: 'lens@shotti.app',
        password: 'password123',
        displayName: 'Lens Artist',
      );

      expect(user.email, 'lens@shotti.app');
      expect(user.displayName, 'Lens Artist');
      expect(user.isAnonymous, isFalse);
    });

    test('signOut clears authenticated user state', () async {
      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInAnonymously();
      expect(container.read(authNotifierProvider).value, isNotNull);

      await notifier.signOut();
      expect(container.read(authNotifierProvider).value, isNull);
    });
  });
}
