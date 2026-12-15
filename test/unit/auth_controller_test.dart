import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({UserProfile? initialUser}) : _current = initialUser;

  UserProfile? _current;
  final _controller = StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  UserProfile? get currentUser => _current;

  @override
  Future<UserProfile?> restoreCurrentUser() async => _current;

  void emitAuthState(UserProfile? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    final profile = UserProfile(
      uid: 'google_999',
      isAnonymous: false,
      createdAt: DateTime.now(),
      email: 'google@shotti.app',
      displayName: 'Google Photographer',
    );
    _current = profile;
    _controller.add(profile);
    return profile;
  }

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
  TestWidgetsFlutterBinding.ensureInitialized();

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

    test('Restores persisted user automatically on cold start', () async {
      final persistedUser = UserProfile(
        uid: 'persisted_uid_1',
        isAnonymous: false,
        createdAt: DateTime(2026, 1, 1),
        email: 'saved@shotti.app',
        displayName: 'Saved Creator',
      );
      final seededRepo = FakeAuthRepository(initialUser: persistedUser);
      final seededContainer = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(seededRepo)],
      );
      addTearDown(() {
        seededRepo.dispose();
        seededContainer.dispose();
      });

      final restored = await seededContainer.read(authNotifierProvider.future);
      expect(restored?.uid, 'persisted_uid_1');
      expect(restored?.email, 'saved@shotti.app');
      expect(seededContainer.read(authNotifierProvider).value, persistedUser);
    });

    test('Live authStateChanges emission updates AuthNotifier state', () async {
      await container.read(authNotifierProvider.future);
      expect(container.read(authNotifierProvider).value, isNull);

      final streamedUser = UserProfile(
        uid: 'streamed_uid_2',
        isAnonymous: false,
        createdAt: DateTime(2026, 2, 2),
        email: 'live@shotti.app',
        displayName: 'Live User',
      );
      fakeRepo.emitAuthState(streamedUser);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(authNotifierProvider).value?.uid, 'streamed_uid_2');
    });
  });
}
