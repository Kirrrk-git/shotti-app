import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_arrow_squircle_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_pill_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/fanned_photo_stack.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_intro_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_recreation_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/split_compare_preview.dart';

Widget _wrapScreen(
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(
        body: SizedBox(width: size.width, height: size.height, child: child),
      ),
    ),
  );
}

void main() {
  group('OnboardingIntroBeat', () {
    testWidgets(
      'renders hero stack, badge, step indicator, copy, and triggers callbacks',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        var started = 0;
        var signIns = 0;
        var skips = 0;

        await tester.pumpWidget(
          _wrapScreen(
            OnboardingIntroBeat(
              onGetStarted: () => started++,
              onSignIn: () => signIns++,
              onSkip: () => skips++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('shotti'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);
        expect(find.byType(FannedPhotoStack), findsOneWidget);
        expect(find.byType(SeamLogoBadge), findsOneWidget);

        final SeamLogoBadge badge = tester.widget(find.byType(SeamLogoBadge));
        expect(badge.size, 64.0);

        final ClayStepIndicator indicator = tester.widget(
          find.byType(ClayStepIndicator),
        );
        expect(indicator.currentIndex, 0);
        expect(indicator.totalCount, 5);

        expect(find.text('Capture the shot you pictured.'), findsOneWidget);
        expect(
          find.text(
            'Align any reference photo right on your camera, capture clean shots, and share recreations with friends.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_intro_get_started')),
          findsOneWidget,
        );
        expect(find.byType(ClayPillButton), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_intro_sign_in_button')),
          findsOneWidget,
        );
        expect(find.text('Already have an account? Sign in'), findsOneWidget);

        final Size skipSize = tester.getSize(find.text('Skip'));
        expect(skipSize.height, greaterThanOrEqualTo(0));
        final Size skipButtonSize = tester.getSize(
          find.widgetWithText(TextButton, 'Skip'),
        );
        expect(skipButtonSize.width, greaterThanOrEqualTo(48.0));
        expect(skipButtonSize.height, greaterThanOrEqualTo(48.0));

        final Size signInSize = tester.getSize(
          find.byKey(const Key('onboarding_intro_sign_in_button')),
        );
        expect(signInSize.height, greaterThanOrEqualTo(48.0));

        await tester.tap(find.byKey(const Key('onboarding_intro_get_started')));
        await tester.pumpAndSettle();
        expect(started, 1);

        await tester.tap(
          find.byKey(const Key('onboarding_intro_sign_in_button')),
        );
        await tester.pumpAndSettle();
        expect(signIns, 1);

        await tester.tap(find.widgetWithText(TextButton, 'Skip'));
        await tester.pumpAndSettle();
        expect(skips, 1);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly without overflow at 360x640 and 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          _wrapScreen(
            size: const Size(360, 640),
            textScale: 1.3,
            OnboardingIntroBeat(
              onGetStarted: () {},
              onSignIn: () {},
              onSkip: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Capture the shot you pictured.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_intro_get_started')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('OnboardingRecreationBeat', () {
    testWidgets(
      'renders split compare preview, style pills, coral arch, and triggers interactions',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        var backs = 0;
        var skips = 0;
        var nexts = 0;

        await tester.pumpWidget(
          _wrapScreen(
            OnboardingRecreationBeat(
              onBack: () => backs++,
              onSkip: () => skips++,
              onNext: () => nexts++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('Back'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Skip'), findsOneWidget);
        expect(find.byType(SplitComparePreview), findsOneWidget);
        expect(
          find.byKey(const Key('versatility_compare_slider')),
          findsOneWidget,
        );
        expect(find.text('Reference'), findsOneWidget);
        expect(find.text('Recreated'), findsOneWidget);

        for (final label in [
          'Portraits',
          'Flat-Lays',
          'Street',
          'Challenges',
        ]) {
          expect(find.text(label), findsOneWidget);
        }

        expect(find.byType(ClayArchSplit), findsOneWidget);
        expect(find.byType(SeamLogoBadge), findsOneWidget);
        expect(find.text('Step 01 · Recreate'), findsOneWidget);
        expect(find.text('Match any angle & pose'), findsOneWidget);
        expect(
          find.text(
            'Slide to compare before and after, then pick any vibe as your live camera guide.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_recreation_next')),
          findsOneWidget,
        );
        expect(find.byType(ClayArrowSquircleButton), findsOneWidget);

        final ClayStepIndicator indicator = tester.widget(
          find.byType(ClayStepIndicator),
        );
        expect(indicator.currentIndex, 1);
        expect(indicator.totalCount, 5);

        // Verify touch targets >= 48dp
        final Size backSize = tester.getSize(find.bySemanticsLabel('Back'));
        expect(backSize.width, greaterThanOrEqualTo(48.0));
        expect(backSize.height, greaterThanOrEqualTo(48.0));

        final Size skipSize = tester.getSize(
          find.widgetWithText(TextButton, 'Skip'),
        );
        expect(skipSize.width, greaterThanOrEqualTo(48.0));
        expect(skipSize.height, greaterThanOrEqualTo(48.0));

        final Size pillSize = tester.getSize(
          find.ancestor(
            of: find.text('Portraits'),
            matching: find.byType(InkWell),
          ),
        );
        expect(pillSize.height, greaterThanOrEqualTo(48.0));

        // Drag split slider and switch style pills
        await tester.drag(
          find.byKey(const Key('versatility_compare_slider')),
          const Offset(-75, 0),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Flat-Lays'));
        await tester.pumpAndSettle();
        expect(
          find.text(OnboardingShowcaseData.pairs[1].caption),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(backs, 1);

        await tester.tap(find.widgetWithText(TextButton, 'Skip'));
        await tester.pumpAndSettle();
        expect(skips, 1);

        await tester.tap(find.byKey(const Key('onboarding_recreation_next')));
        await tester.pumpAndSettle();
        expect(nexts, 1);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly without overflow at 360x640 and 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          _wrapScreen(
            size: const Size(360, 640),
            textScale: 1.3,
            disableAnimations: true,
            OnboardingRecreationBeat(
              onBack: () {},
              onSkip: () {},
              onNext: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Match any angle & pose'), findsOneWidget);
        expect(
          find.byKey(const Key('versatility_compare_slider')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_recreation_next')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
