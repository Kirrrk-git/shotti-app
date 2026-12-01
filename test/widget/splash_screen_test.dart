import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  group('SplashScreen Widget Tests', () {
    testWidgets(
      'Plays pure kinetic-typography intro sequence without pre-splash image',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: SplashScreen())),
        );

        // No mascot image steals focus during the typographic splash
        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.text('Tap anywhere to skip'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1700));
        expect(find.byType(ShottiMascot), findsNothing);

        await tester.pump(const Duration(milliseconds: 1800));
        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.text('your pose, perfect shot.'), findsOneWidget);
        expect(find.text('Tap anywhere to skip'), findsOneWidget);
      },
    );

    testWidgets(
      'Shows complete typographic lockup immediately when reduceMotion is active',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const ProviderScope(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: MaterialApp(home: SplashScreen()),
            ),
          ),
        );

        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.text('your pose, perfect shot.'), findsOneWidget);
        expect(find.text('Tap anywhere to skip'), findsOneWidget);

        // Drain the 900ms reduced-motion navigation timer cleanly.
        await tester.pump(const Duration(milliseconds: 950));
      },
    );
  });
}
