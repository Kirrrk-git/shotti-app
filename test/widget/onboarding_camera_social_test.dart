import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_arrow_squircle_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/clay_surface.dart';
import 'package:shotti_app/core/widgets/clay/tilted_avatar_cluster.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_camera_coach_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_social_beat.dart';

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
  group('OnboardingCameraCoachBeat', () {
    testWidgets(
      'preserves interactive coach steps, keys, >=48dp touch targets, and callbacks',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        OverlayDisplayMode? changedMode;
        double? changedOpacity;
        var backs = 0;
        var skips = 0;
        var completed = 0;

        await tester.pumpWidget(
          _wrapScreen(
            OnboardingCameraCoachBeat(
              initialMode: OverlayDisplayMode.ghost,
              initialOpacity: 0.55,
              onModeChanged: (mode) => changedMode = mode,
              onOpacityChanged: (val) => changedOpacity = val,
              onBack: () => backs++,
              onSkip: () => skips++,
              onCompleteCameraLesson: () => completed++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Shotti'), findsOneWidget);
        expect(find.text('Step 02 · Interactive preview'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);
        expect(find.bySemanticsLabel('Skip onboarding'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        // Verify >=48dp touch targets on top controls and bottom Next/Done pill
        final Size backSize = tester.getSize(find.bySemanticsLabel('Back'));
        expect(backSize.width, greaterThanOrEqualTo(48.0));
        expect(backSize.height, greaterThanOrEqualTo(48.0));

        final Size skipSize = tester.getSize(
          find.bySemanticsLabel('Skip onboarding'),
        );
        expect(skipSize.width, greaterThanOrEqualTo(48.0));
        expect(skipSize.height, greaterThanOrEqualTo(48.0));

        final Size nextSize = tester.getSize(
          find.bySemanticsLabel('Next camera tip'),
        );
        expect(nextSize.height, greaterThanOrEqualTo(48.0));

        // Step 0: Outline mode
        expect(find.text('Tap Outline to trace edges'), findsOneWidget);
        await tester.tap(find.byKey(const Key('camera_mode_outline')));
        await tester.pumpAndSettle();
        expect(changedMode, OverlayDisplayMode.outline);

        // Step 1: Opacity slider
        expect(find.text('Slide fade to see behind'), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('camera_opacity_slider')),
          const Offset(-40, 0),
        );
        await tester.pumpAndSettle();
        expect(changedOpacity, isNotNull);

        // Step 2: Drag/tap guide onto cup
        expect(find.text('Drag guide onto the cup'), findsOneWidget);
        await tester.tap(find.byKey(const Key('coach_draggable_guide')));
        await tester.pumpAndSettle();

        // Step 3: Shutter & Done
        expect(find.text('Tap Shutter to capture'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(completed, 1);

        // Back and Skip callbacks
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(backs, 1);

        await tester.tap(find.bySemanticsLabel('Skip onboarding'));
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

        var completed = 0;

        await tester.pumpWidget(
          _wrapScreen(
            size: const Size(360, 640),
            textScale: 1.3,
            disableAnimations: true,
            OnboardingCameraCoachBeat(
              initialMode: OverlayDisplayMode.ghost,
              initialOpacity: 0.55,
              onModeChanged: (_) {},
              onOpacityChanged: (_) {},
              onBack: () {},
              onSkip: () {},
              onCompleteCameraLesson: () => completed++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Step 02 · Interactive preview'), findsOneWidget);
        expect(tester.takeException(), isNull);

        while (find.text('Next').evaluate().isNotEmpty) {
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
        }
        expect(find.text('Done'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(completed, 1);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('OnboardingSocialBeat', () {
    testWidgets(
      'renders post card, reaction pills, avatar cluster, mascot, arch split, and triggers toggles/callbacks',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        var backs = 0;
        var skips = 0;
        var nexts = 0;

        await tester.pumpWidget(
          _wrapScreen(
            OnboardingSocialBeat(
              onBack: () => backs++,
              onSkip: () => skips++,
              onNext: () => nexts++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Top controls
        expect(find.bySemanticsLabel('Back'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Skip'), findsOneWidget);

        final Size backSize = tester.getSize(find.bySemanticsLabel('Back'));
        expect(backSize.width, greaterThanOrEqualTo(48.0));
        expect(backSize.height, greaterThanOrEqualTo(48.0));

        final Size skipSize = tester.getSize(
          find.widgetWithText(TextButton, 'Skip'),
        );
        expect(skipSize.width, greaterThanOrEqualTo(48.0));
        expect(skipSize.height, greaterThanOrEqualTo(48.0));

        // Post card & PiP reference
        expect(find.byType(ClaySurface), findsAtLeastNWidgets(1));
        expect(find.text('Reference'), findsOneWidget);
        expect(find.text('Recreated'), findsOneWidget);
        expect(find.text('@aira.light'), findsOneWidget);

        // Reaction buttons & >=48dp touch targets
        final likeFinder = find.byKey(const Key('social_beat_like_button'));
        final saveFinder = find.byKey(const Key('social_beat_save_button'));
        final shareFinder = find.byKey(const Key('social_beat_share_button'));
        expect(likeFinder, findsOneWidget);
        expect(saveFinder, findsOneWidget);
        expect(shareFinder, findsOneWidget);

        for (final finder in [likeFinder, saveFinder, shareFinder]) {
          final Size btnSize = tester.getSize(finder);
          expect(btnSize.width, greaterThanOrEqualTo(48.0));
          expect(btnSize.height, greaterThanOrEqualTo(48.0));
        }

        // Toggle reaction buttons locally
        expect(find.text('128'), findsOneWidget);
        await tester.tap(likeFinder);
        await tester.pumpAndSettle();
        expect(find.text('129'), findsOneWidget);

        await tester.tap(likeFinder);
        await tester.pumpAndSettle();
        expect(find.text('128'), findsOneWidget);

        expect(find.text('Save'), findsOneWidget);
        await tester.tap(saveFinder);
        await tester.pumpAndSettle();
        expect(find.text('Saved'), findsOneWidget);

        await tester.tap(shareFinder);
        await tester.pumpAndSettle();
        expect(find.text('Shared'), findsOneWidget);

        // Avatar cluster & at most 1 decorative mascot
        expect(find.byType(TiltedAvatarCluster), findsOneWidget);
        expect(
          find.text('Daily Challenges · Recreate with friends'),
          findsOneWidget,
        );
        expect(find.byType(ShottiMascot), findsOneWidget);
        final ShottiMascot mascot = tester.widget(find.byType(ShottiMascot));
        expect(mascot.semanticLabel, isNull);

        // Lower arch split, seam badge, copy, next button, and step indicator
        expect(find.byType(ClayArchSplit), findsOneWidget);
        expect(find.byType(SeamLogoBadge), findsOneWidget);
        expect(find.text('Step 03 · Share & Save'), findsOneWidget);
        expect(
          find.text('Post, like, save & spark challenges'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Share side-by-side stories, bookmark inspiration for later, and join weekly friend challenges.',
          ),
          findsOneWidget,
        );

        final nextFinder = find.byKey(const Key('onboarding_social_next'));
        expect(nextFinder, findsOneWidget);
        expect(find.byType(ClayArrowSquircleButton), findsOneWidget);

        final ClayStepIndicator indicator = tester.widget(
          find.byType(ClayStepIndicator),
        );
        expect(indicator.currentIndex, 3);
        expect(indicator.totalCount, 5);

        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(backs, 1);

        await tester.tap(find.widgetWithText(TextButton, 'Skip'));
        await tester.pumpAndSettle();
        expect(skips, 1);

        await tester.tap(nextFinder);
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
            OnboardingSocialBeat(onBack: () {}, onSkip: () {}, onNext: () {}),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Step 03 · Share & Save'), findsOneWidget);
        expect(
          find.text('Post, like, save & spark challenges'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('onboarding_social_next')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
