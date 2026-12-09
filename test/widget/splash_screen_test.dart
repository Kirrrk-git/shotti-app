import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/home/presentation/home_screen.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  group('SplashScreen Widget Tests', () {
    testWidgets(
      'Renders mandatory video-backed brand splash without skip prompt',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: SplashScreen())),
        );

        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.bySemanticsLabel('Shotti'), findsAtLeastNWidgets(1));
        expect(find.text('Tap anywhere to skip'), findsNothing);

        // Drain the fallback navigation timer cleanly so zero timers leak.
        await tester.pump(const Duration(milliseconds: 3300));
      },
    );

    testWidgets(
      'Respects reduceMotion by holding static brand poster without skip prompt',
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
        expect(find.bySemanticsLabel('Shotti'), findsAtLeastNWidgets(1));
        expect(find.text('Tap anywhere to skip'), findsNothing);

        // Drain the 650ms reduced-motion hold timer cleanly.
        await tester.pump(const Duration(milliseconds: 700));
      },
    );

    testWidgets(
      'ShottiApp hosts SplashScreen overlay and reveals pre-mounted HomeScreen cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const ProviderScope(child: ShottiApp()));
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pumpAndSettle();

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );
  });
}
