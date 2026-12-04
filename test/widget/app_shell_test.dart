import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/camera/presentation/widgets/bottom_mode_carousel.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  group('AppShell & Navigation Flow Tests', () {
    testWidgets(
      'App renders Home studio with 4 floating dock tabs + camera orb',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        expect(find.text('shotti'), findsOneWidget);
        expect(find.text('Morning Espresso Flatlay'), findsOneWidget);
        expect(find.text('Open Camera Guide'), findsOneWidget);
        expect(find.text('Frame next'), findsOneWidget);

        expect(find.byKey(const Key('nav_home')), findsOneWidget);
        expect(find.byKey(const Key('nav_explore')), findsOneWidget);
        expect(find.byKey(const Key('nav_challenges')), findsNothing);
        expect(find.byKey(const Key('nav_friends')), findsOneWidget);
        expect(find.byKey(const Key('nav_profile')), findsOneWidget);
        expect(find.byKey(const Key('home_challenges_button')), findsOneWidget);
        expect(find.byKey(const Key('home_profile_button')), findsOneWidget);
        expect(find.byKey(const Key('nav_capture')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('nav_capture')),
            matching: find.byIcon(Icons.camera_alt_rounded),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('All demo gallery and sample images decode cleanly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final item in DemoShowcaseCatalog.exploreItems) {
          final data = await rootBundle.load(item.sample.assetPath);
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          expect(frame.image.width, greaterThan(0));
          expect(frame.image.height, greaterThan(0));
          frame.image.dispose();
          codec.dispose();
        }
      });
    });

    testWidgets('Navigates across 4 dock tabs and dedicated Challenges route', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_explore')));
      await tester.pumpAndSettle();
      expect(find.text('Portrait'), findsOneWidget);
      expect(find.textContaining('Saved ('), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_friends')));
      await tester.pumpAndSettle();
      expect(find.text('Add Story'), findsOneWidget);
      expect(find.byKey(const Key('friends_add_button')), findsOneWidget);

      // Dedicated Challenges screen reachable from Friends header
      await tester.tap(find.byKey(const Key('friends_challenges_shortcut')));
      await tester.pumpAndSettle();
      expect(find.text('Challenges'), findsWidgets);
      expect(find.text('Shoot Entry'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
      expect(find.text('Local Guest'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.textContaining('Creations ·'), findsOneWidget);
      expect(find.textContaining('Saved Refs ·'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_home')));
      await tester.pumpAndSettle();
      expect(find.text('Morning Espresso Flatlay'), findsOneWidget);
    });

    testWidgets(
      'Requires a big intentional horizontal swipe to change top-level pages',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final pagerFinder = find.byKey(const Key('app_shell_pager'));
        expect(pagerFinder, findsOneWidget);

        // Small horizontal drag (~90px < 38% viewport width) must stay on Home
        await tester.drag(pagerFinder, const Offset(-90, 0));
        await tester.pumpAndSettle();
        final PageView pageViewAfterSmall = tester.widget(pagerFinder);
        expect(pageViewAfterSmall.controller?.page?.round(), 0);

        // Large intentional swipe (> 50% viewport width) advances Home -> Explore
        await tester.drag(pagerFinder, const Offset(-230, 0));
        await tester.pumpAndSettle();
        final PageView pageViewAfterBig = tester.widget(pagerFinder);
        expect(pageViewAfterBig.controller?.page?.round(), 1);
      },
    );

    testWidgets('Home profile avatar navigates to Profile tab', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets(
      'Prominent Capture button navigates to camera viewfinder route',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final captureFinder = find.byKey(const Key('nav_capture'));
        expect(captureFinder, findsOneWidget);

        await tester.tap(captureFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CameraScreen), findsOneWidget);
        expect(find.byType(BottomModeCarousel), findsOneWidget);

        await tester.tap(find.byIcon(Icons.chevron_left_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Open Camera Guide'), findsOneWidget);
      },
    );

    testWidgets(
      'Hero Open Camera Guide button on Home screen opens camera route',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('home_start_shooting_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CameraScreen), findsOneWidget);
        expect(find.byType(BottomModeCarousel), findsOneWidget);
      },
    );

    testWidgets('Adapts to wide screens using 4-tab NavigationRail', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.byTooltip('Start Recreating'), findsOneWidget);
    });

    testWidgets(
      'Renders without overflow at compact 360px width and 1.3x text scale and PopScope returns to Home',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        expect(find.text('Open Camera Guide'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_explore')));
        await tester.pumpAndSettle();
        expect(find.text('Portrait'), findsWidgets);

        await tester.tap(find.byKey(const Key('nav_friends')));
        await tester.pumpAndSettle();
        expect(find.text('Add Story'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_profile')));
        await tester.pumpAndSettle();
        expect(find.text('Edit Profile'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Open Camera Guide'), findsOneWidget);
      },
    );

    testWidgets(
      'Notched bottom nav bar spans full width, centers 58dp FAB, and meets 48dp touch targets',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final fabRect = tester.getRect(find.byKey(const Key('nav_capture')));
        expect(fabRect.width, 58.0);
        expect(fabRect.height, 58.0);
        expect(fabRect.center.dx, closeTo(195.0, 0.5));
        expect(fabRect.bottom, lessThan(844.0));

        for (final keyName in const [
          'nav_home',
          'nav_explore',
          'nav_friends',
          'nav_profile',
        ]) {
          final rect = tester.getRect(find.byKey(Key(keyName)));
          expect(
            rect.height,
            greaterThanOrEqualTo(48.0),
            reason: '$keyName must meet 48dp min touch target height',
          );
          expect(
            rect.width,
            greaterThanOrEqualTo(48.0),
            reason: '$keyName must meet 48dp min touch target width',
          );
          // FAB crown must protrude higher than the tab row
          expect(fabRect.top, lessThan(rect.top));
        }

        // Tabs symmetrically flank the center FAB
        final homeCenter = tester
            .getCenter(find.byKey(const Key('nav_home')))
            .dx;
        final exploreCenter = tester
            .getCenter(find.byKey(const Key('nav_explore')))
            .dx;
        final friendsCenter = tester
            .getCenter(find.byKey(const Key('nav_friends')))
            .dx;
        final profileCenter = tester
            .getCenter(find.byKey(const Key('nav_profile')))
            .dx;
        expect(exploreCenter, lessThan(fabRect.left));
        expect(friendsCenter, greaterThan(fabRect.right));
        expect(homeCenter + profileCenter, closeTo(390.0, 1.0));
        expect(exploreCenter + friendsCenter, closeTo(390.0, 1.0));
      },
    );

    testWidgets(
      'Notched bottom nav bar extends cleanly for bottom viewPadding safe area',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: 34.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetViewPadding();
        });

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        final fabRect = tester.getRect(find.byKey(const Key('nav_capture')));
        final homeRect = tester.getRect(find.byKey(const Key('nav_home')));
        // Labels/tabs must sit cleanly above the 34dp bottom safe-area inset
        expect(homeRect.bottom, lessThanOrEqualTo(844.0 - 34.0));
        expect(fabRect.top, lessThan(homeRect.top));
      },
    );
  });
}
