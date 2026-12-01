import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';

void main() {
  group('First-Run Interactive Onboarding Flow Tests', () {
    testWidgets(
      'First launch routes to interactive onboarding and completes cleanly to Home',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        await tester.pumpAndSettle();

        // Step 1: Style picker
        expect(find.text('Pick your creative focus'), findsOneWidget);
        expect(find.text('Portraits & Poses'), findsOneWidget);
        await tester.tap(find.text('Coffee & Flat-Lays'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2: Live interactive Ghost Fader lesson
        expect(find.text('Blend your guide live'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_opacity_slider')),
          findsOneWidget,
        );
        await tester.tap(find.text('Outline'));
        await tester.pumpAndSettle();
        expect(find.text('Outline • 45%'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3: Horizon level & local privacy check
        expect(find.text('Level shots, clean saves'), findsOneWidget);
        await tester.tap(find.text('Snap level'));
        await tester.pumpAndSettle();
        expect(find.text('LEVEL 0.0°'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 4: Ready screen -> explore home
        expect(find.text('Your first guide is ready'), findsOneWidget);
        expect(find.text('Coffee & Journal Flat-Lay'), findsOneWidget);

        await tester.tap(find.text('Explore studio home instead'));
        await tester.pumpAndSettle();

        expect(find.text('Start Shooting'), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(prefs.getString('preferred_shot_style'), 'flatlay');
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

        expect(find.text('Pick your creative focus'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Blend your guide live'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Level shots, clean saves'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Your first guide is ready'), findsOneWidget);
      },
    );
  });
}
