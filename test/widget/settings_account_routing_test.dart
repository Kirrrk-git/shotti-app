import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/shotti_dialog.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/studio/presentation/widgets/studio_account_sheet.dart';

class _SettingsFakeAuthRepository implements AuthRepository {
  _SettingsFakeAuthRepository({this.initialUser});

  UserProfile? current;
  final UserProfile? initialUser;
  int signOutCalls = 0;

  UserProfile _guestProfile() => UserProfile(
    uid: 'guest_settings_1',
    displayName: 'Guest Photographer',
    isAnonymous: true,
    createdAt: DateTime(2026, 3, 1),
  );

  @override
  Stream<UserProfile?> get authStateChanges =>
      Stream<UserProfile?>.value(current ?? initialUser);

  @override
  UserProfile? get currentUser => current ?? initialUser;

  @override
  Future<UserProfile?> restoreCurrentUser() async => current ?? initialUser;

  @override
  Future<UserProfile> signInAnonymously() async {
    final profile = _guestProfile();
    current = profile;
    return profile;
  }

  @override
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final profile = UserProfile(
      uid: 'email_settings_1',
      displayName: 'Email User',
      email: email,
      isAnonymous: false,
      createdAt: DateTime(2026, 3, 1),
    );
    current = profile;
    return profile;
  }

  @override
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final profile = UserProfile(
      uid: 'email_settings_2',
      displayName: displayName,
      email: email,
      isAnonymous: false,
      createdAt: DateTime(2026, 3, 1),
    );
    current = profile;
    return profile;
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    final profile = UserProfile(
      uid: 'google_settings_1',
      displayName: 'Google User',
      email: 'google@example.com',
      isAnonymous: false,
      createdAt: DateTime(2026, 3, 1),
    );
    current = profile;
    return profile;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    current = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  Widget buildRouterApp({
    required _SettingsFakeAuthRepository repo,
    required GoRouter router,
  }) {
    return ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    );
  }

  GoRouter createRouter() {
    return GoRouter(
      initialLocation: '/references',
      routes: [
        GoRoute(
          path: '/references',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open_settings_button'),
                onPressed: () => StudioAccountSheet.show(context),
                child: const Text('Open Settings'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/studio',
          builder: (context, _) => const Scaffold(
            body: Center(
              child: Text('Vault destination', key: Key('vault_stub')),
            ),
          ),
        ),
      ],
    );
  }

  testWidgets('Signing in from Settings closes the sheet and lands on Vault', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final repo = _SettingsFakeAuthRepository();
    final router = createRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(buildRouterApp(repo: repo, router: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open_settings_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_account_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings_sign_in_button')));
    await tester.pumpAndSettle();
    expect(find.text('Continue as Guest'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('studio_account_sheet')), findsNothing);
    expect(find.byKey(const Key('vault_stub')), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/studio');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Sign Out button uses neutral styling without pink and returns to Vault',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final user = UserProfile(
        uid: 'signed_in_settings_user',
        displayName: 'Alex Shotti',
        email: 'alex@example.com',
        isAnonymous: false,
        createdAt: DateTime(2026, 3, 1),
      );
      final repo = _SettingsFakeAuthRepository(initialUser: user);
      final router = createRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(buildRouterApp(repo: repo, router: router));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_settings_button')));
      await tester.pumpAndSettle();

      final signOutFinder = find.byKey(const Key('settings_sign_out_button'));
      expect(signOutFinder, findsOneWidget);
      final signOutButton = tester.widget<AppButton>(signOutFinder);
      expect(signOutButton.variant, AppButtonVariant.neutral);

      final filledButton = tester.widget<FilledButton>(
        find.descendant(of: signOutFinder, matching: find.byType(FilledButton)),
      );
      expect(
        filledButton.style?.backgroundColor?.resolve({}),
        const Color(0xFFEFEFF2),
      );
      expect(
        filledButton.style?.backgroundColor?.resolve({}),
        isNot(anyOf(AppColors.primary, AppColors.clayBody)),
      );
      expect(
        filledButton.style?.foregroundColor?.resolve({}),
        AppColors.obsidian,
      );

      await tester.tap(signOutFinder);
      await tester.pumpAndSettle();
      expect(find.byType(ShottiDialogCard), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ShottiDialogCard),
          matching: find.text('Sign Out'),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.signOutCalls, 1);
      expect(find.byKey(const Key('studio_account_sheet')), findsNothing);
      expect(find.byKey(const Key('vault_stub')), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/studio');
      expect(tester.takeException(), isNull);
    },
  );
}
