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
    testWidgets('App renders Home tab by default on mobile device', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      expect(find.text('Shotti'), findsOneWidget);
      expect(find.text('Start Shooting'), findsOneWidget);
      expect(find.text('Explore Popular'), findsOneWidget);
      expect(find.text('Join the community'), findsOneWidget);

      expect(find.byKey(const Key('nav_home')), findsOneWidget);
      expect(find.byKey(const Key('nav_explore')), findsOneWidget);
      expect(find.byKey(const Key('nav_friends')), findsOneWidget);
      expect(find.byKey(const Key('nav_profile')), findsOneWidget);
      expect(find.byKey(const Key('home_profile_button')), findsOneWidget);
      expect(find.byKey(const Key('nav_capture')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('nav_capture')),
          matching: find.byIcon(Icons.camera_alt_rounded),
        ),
        findsOneWidget,
      );
    });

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

    testWidgets('Navigates between all 4 bottom dock destinations on mobile', (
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
      expect(find.text('Aesthetic'), findsOneWidget);
      expect(find.text('Looks'), findsOneWidget);
      expect(find.text('12.4K'), findsOneWidget);
      expect(find.text('8.7K'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_friends')));
      await tester.pumpAndSettle();
      expect(find.text('Add Story'), findsOneWidget);
      expect(find.text('Mika'), findsWidgets);
      expect(find.text('Kenji'), findsWidgets);
      expect(find.text('Suggestions'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
      expect(find.text('Local Guest'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Creations'), findsOneWidget);
      await tester.tap(find.text('Saved').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Collections'));
      await tester.pumpAndSettle();
      expect(find.text('Portraits'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_home')));
      await tester.pumpAndSettle();
      expect(find.text('Start Shooting'), findsOneWidget);
    });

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

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Start Shooting'), findsOneWidget);
      },
    );

    testWidgets(
      'Hero Start Shooting button on Home screen opens camera route',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Shooting'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CameraScreen), findsOneWidget);
        expect(find.byType(BottomModeCarousel), findsOneWidget);
      },
    );

    testWidgets('Adapts to wide screens using NavigationRail', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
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

        expect(find.text('Start Shooting'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_explore')));
        await tester.pumpAndSettle();
        expect(find.text('Portrait'), findsWidgets);

        await tester.tap(find.byKey(const Key('nav_friends')));
        await tester.pumpAndSettle();
        expect(find.text('Add Story'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_profile')));
        await tester.pumpAndSettle();
        expect(find.text('Edit Profile'), findsOneWidget);

        // Trigger system back to verify PopScope switches back to Home tab
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Start Shooting'), findsOneWidget);
      },
    );
  });
}
