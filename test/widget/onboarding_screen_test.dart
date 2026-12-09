import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_motion_stages.dart';

void main() {
  group('Kinetic Borderless 4-Page Onboarding Flow Tests', () {
    testWidgets(
      'Walks all 4 pages with top Back/Skip, morphing breadcrumb->Start Shooting + Explore Home CTA, interactive deck, and HomeScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        // Page 0: Kinetic floating deck
        expect(find.text('Turn inspiration into'), findsOneWidget);
        expect(find.text('your own shot.'), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.byType(OnboardingBreadcrumbDots), findsOneWidget);

        final ctaFinder = find.byKey(const Key('onboarding_primary_cta'));
        final skipFinder = find.byKey(const Key('onboarding_skip_link'));
        final backFinder = find.byKey(const Key('onboarding_back_button'));

        expect(ctaFinder, findsOneWidget);
        expect(skipFinder, findsOneWidget);
        expect(tester.getTopLeft(skipFinder).dy, lessThan(120));
        expect(tester.getSize(skipFinder).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(ctaFinder).width, closeTo(54.0, 2.0));
        expect(tester.getSize(ctaFinder).height, greaterThanOrEqualTo(48));

        // Tap deck photo card & brand emblem
        await tester.tap(find.byKey(const Key('intro_photo_card_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_brand_emblem')));
        await tester.pump(const Duration(milliseconds: 260));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        // Page 1: Reference -> Recreation drag curtain
        expect(find.text('Match any frame'), findsOneWidget);
        expect(find.text('in real time.'), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);
        expect(tester.getTopLeft(backFinder).dy, lessThan(120));
        expect(tester.getTopLeft(skipFinder).dy, lessThan(120));

        await tester.drag(
          find.byKey(const Key('onboarding_recreate_curtain')),
          const Offset(-70, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_swatch_portrait')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        // Page 2: Kinetic social photo duet
        expect(find.text('Post, save, and'), findsOneWidget);
        expect(find.text('inspire friends.'), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);

        expect(find.text('Saved to your board'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_social_like')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_social_save')));
        await tester.pumpAndSettle();
        expect(find.text('Maya, Kenji & 12 friends matched'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_social_share')));
        await tester.pumpAndSettle();

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        // Page 3: Opposing photo ribbons + Start Shooting + Explore Home pill
        expect(find.text('Join weekly prompts,'), findsOneWidget);
        expect(find.text('create your streak.'), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);

        expect(find.text('Start Shooting'), findsOneWidget);
        expect(tester.getSize(ctaFinder).width, greaterThan(220.0));

        final exploreFinder = find.byKey(const Key('onboarding_explore_home'));
        final signInFinder = find.byKey(const Key('onboarding_sign_in_link'));
        expect(exploreFinder, findsOneWidget);
        expect(signInFinder, findsOneWidget);
        expect(tester.getTopLeft(signInFinder).dy, lessThan(120));
        expect(tester.getSize(exploreFinder).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(signInFinder).height, greaterThanOrEqualTo(48));

        await tester.tap(exploreFinder);
        await tester.pumpAndSettle();

        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.byKey(const Key('home_search_button')), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Top-right Sign in modal launches on Page 3 without Replay onboarding link and preserves state',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final ctaFinder = find.byKey(const Key('onboarding_primary_cta'));
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expect(find.text('Join weekly prompts,'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_sign_in_link')));
        await tester.pumpAndSettle();
        expect(find.text('Sign in to Shotti'), findsOneWidget);
        expect(
          find.byKey(const Key('auth_replay_onboarding_button')),
          findsNothing,
        );

        Navigator.of(tester.element(find.text('Sign in to Shotti'))).pop();
        await tester.pumpAndSettle();
        expect(find.text('Join weekly prompts,'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Top-right Skip completes onboarding and lands cleanly on HomeScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_skip_link')));
        await tester.pumpAndSettle();

        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.byKey(const Key('home_search_button')), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Top-left Back button, breadcrumb dots, and PopScope system back navigate cleanly 3 -> 2 -> 1 -> 0',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final ctaFinder = find.byKey(const Key('onboarding_primary_cta'));
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        expect(find.text('Join weekly prompts,'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Post, save, and'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Match any frame'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Turn inspiration into'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_breadcrumb_2')));
        await tester.pumpAndSettle();
        expect(find.text('Post, save, and'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'All 4 pages render without overflow at compact 360x640 and 1.3x text scale',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final ctaFinder = find.byKey(const Key('onboarding_primary_cta'));

        expect(find.text('Turn inspiration into'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        expect(find.text('Match any frame'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        expect(find.text('Post, save, and'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();
        expect(find.text('Join weekly prompts,'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Reduced-motion mode navigates cleanly across all 4 pages', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      });

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      final ctaFinder = find.byKey(const Key('onboarding_primary_cta'));
      expect(find.text('Turn inspiration into'), findsOneWidget);

      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();
      expect(find.text('Match any frame'), findsOneWidget);

      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();
      expect(find.text('Post, save, and'), findsOneWidget);

      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();
      expect(find.text('Join weekly prompts,'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Settings modal exposes Replay onboarding link below Continue as Guest',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_completed_onboarding': true,
        });
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_profile')));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();

        final guestFinder = find.text('Continue as Guest');
        final replayFinder = find.byKey(
          const Key('auth_replay_onboarding_button'),
        );
        expect(guestFinder, findsOneWidget);
        expect(replayFinder, findsOneWidget);
        expect(find.text('Replay onboarding'), findsOneWidget);
        expect(
          tester.getTopLeft(replayFinder).dy,
          greaterThan(tester.getTopLeft(guestFinder).dy),
        );

        await tester.ensureVisible(replayFinder);
        await tester.pumpAndSettle();
        await tester.tap(replayFinder);
        await tester.pumpAndSettle();

        expect(find.text('Turn inspiration into'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
