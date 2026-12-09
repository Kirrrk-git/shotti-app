import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';

void main() {
  group('First-Run Interactive Onboarding Flow Tests', () {
    testWidgets(
      'First launch walks through showcase slides, versatility slider, camera coach, and finale cleanly',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        // Beat 1: Showcase mini video reel (Recreate, Share, Challenges)
        expect(find.text('Frame. Share. Match.'), findsOneWidget);
        expect(find.byType(ShottiMascot), findsOneWidget);

        // Verify Slide 2 ('Share') renders matched cards cleanly without error
        await tester.tap(find.text('Share'));
        await tester.pumpAndSettle();
        expect(find.text('Maya matched yours'), findsOneWidget);
        expect(find.text('Maya'), findsOneWidget);
        expect(find.text('You'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Challenges'));
        await tester.pumpAndSettle();
        expect(find.text('Garden Pose Challenge'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Beat 2: Interactive slider preview versatility showcase
        expect(find.text('Match any style'), findsOneWidget);
        expect(
          find.byKey(const Key('versatility_compare_slider')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('versatility_scrub_slider')),
          findsOneWidget,
        );

        await tester.drag(
          find.byKey(const Key('versatility_compare_slider')),
          const Offset(-80, 0),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Flat-Lays'));
        await tester.pumpAndSettle();
        expect(
          find.text('Tabletop angle and object spacing match'),
          findsOneWidget,
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Beat 3: Full-screen real Camera UI coach with floating dashed callouts
        expect(find.text('Step 2 of 3 · Interactive preview'), findsOneWidget);
        expect(find.text('Tap Outline to trace edges'), findsOneWidget);
        await tester.tap(find.byKey(const Key('camera_mode_outline')));
        await tester.pumpAndSettle();

        expect(find.text('Slide fade to see behind'), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('camera_opacity_slider')),
          const Offset(-40, 0),
        );
        await tester.pumpAndSettle();

        expect(find.text('Drag guide onto the cup'), findsOneWidget);
        await tester.tap(find.byKey(const Key('coach_draggable_guide')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Shutter to capture'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // Beat 4: Celebration finale with interactive comparison & Home completion
        expect(find.text('Ready to shoot'), findsOneWidget);
        expect(find.byKey(const Key('finale_compare_slider')), findsOneWidget);

        await tester.tap(find.text('Explore studio home instead'));
        await tester.pumpAndSettle();

        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.byKey(const Key('home_search_button')), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
      },
    );

    testWidgets(
      'Onboarding renders without overflow at compact 360px width and 1.3x text scale',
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

        expect(find.text('Frame. Share. Match.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Share'));
        await tester.pumpAndSettle();
        expect(find.text('Maya matched yours'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Match any style'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 3 · Interactive preview'), findsOneWidget);
        expect(tester.takeException(), isNull);

        while (find.text('Next').evaluate().isNotEmpty) {
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('Ready to shoot'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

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

        expect(find.text('Frame. Share. Match.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
