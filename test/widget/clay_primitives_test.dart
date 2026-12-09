import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arrow_squircle_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_pill_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_surface.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('ClaySurface', () {
    testWidgets('renders child and reserves space for lip and ghost layers', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClaySurface(
                key: ValueKey('flat'),
                padding: EdgeInsets.all(16),
                child: Text('Flat card'),
              ),
              SizedBox(height: 16),
              ClaySurface(
                key: ValueKey('stacked'),
                padding: EdgeInsets.all(16),
                stackedGhostLayers: 2,
                child: Text('Stacked card'),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Flat card'), findsOneWidget);
      expect(find.text('Stacked card'), findsOneWidget);

      final flatSize = tester.getSize(find.byKey(const ValueKey('flat')));
      final stackedSize = tester.getSize(find.byKey(const ValueKey('stacked')));

      // 2 ghost layers peek 7px and 14px above top -> +14px vertical reservation.
      expect(stackedSize.height - flatSize.height, closeTo(14.0, 0.5));
    });

    testWidgets(
      'handles tight width with stacked ghost layers without overflow',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 180,
              child: ClaySurface(
                stackedGhostLayers: 2,
                gradient: LinearGradient(
                  colors: [AppColors.clayHighlight, AppColors.clayLip],
                ),
                padding: EdgeInsets.all(12),
                child: Text('Compact clay surface'),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Compact clay surface'), findsOneWidget);
      },
    );
  });

  group('ClayPillButton', () {
    testWidgets('renders all tones, leading icon, and trailing arrow badge', (
      tester,
    ) async {
      for (final tone in ClayPillTone.values) {
        await tester.pumpWidget(
          _wrap(
            ClayPillButton(
              label: 'Start ${tone.name}',
              tone: tone,
              leadingIcon: Icons.camera_alt_rounded,
              showArrowBadge: true,
              fullWidth: false,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Start ${tone.name}'), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        final size = tester.getSize(find.byType(ClayPillButton));
        expect(size.height, greaterThanOrEqualTo(54.0));
        expect(size.height, greaterThanOrEqualTo(AppTheme.minTouchTarget));
      }
    });

    testWidgets('invokes onPressed when enabled and blocks tap when disabled', (
      tester,
    ) async {
      var taps = 0;

      await tester.pumpWidget(
        _wrap(ClayPillButton(label: 'Continue', onPressed: () => taps++)),
      );

      await tester.tap(find.byType(ClayPillButton));
      await tester.pumpAndSettle();
      expect(taps, 1);

      await tester.pumpWidget(
        _wrap(const ClayPillButton(label: 'Continue', onPressed: null)),
      );

      await tester.tap(find.byType(ClayPillButton));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('exposes button semantics for enabled and disabled states', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(ClayPillButton(label: 'Continue', onPressed: () {})),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Continue')),
        matchesSemantics(
          label: 'Continue',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );

      await tester.pumpWidget(
        _wrap(const ClayPillButton(label: 'Continue', onPressed: null)),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Continue')),
        matchesSemantics(
          label: 'Continue',
          isButton: true,
          isEnabled: false,
          hasEnabledState: true,
        ),
      );

      handle.dispose();
    });

    testWidgets('depresses on pointer down and honors reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(ClayPillButton(label: 'Press me', onPressed: () {})),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ClayPillButton)),
      );
      await tester.pump();

      final animatedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(ClayPillButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(animatedContainer.transform?.getTranslation().y, greaterThan(0.0));

      await gesture.up();
      await tester.pumpAndSettle();

      // Now verify reduced motion keeps translation at 0.0 during press.
      await tester.pumpWidget(
        _wrap(
          ClayPillButton(label: 'Press me', onPressed: () {}),
          disableAnimations: true,
        ),
      );

      final reducedGesture = await tester.startGesture(
        tester.getCenter(find.byType(ClayPillButton)),
      );
      await tester.pump();

      final reducedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(ClayPillButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(reducedContainer.transform?.getTranslation().y, 0.0);

      await reducedGesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('ClayArrowSquircleButton', () {
    testWidgets('renders 54px squircle for onCoral and onLight tones', (
      tester,
    ) async {
      for (final tone in ClaySquircleTone.values) {
        var taps = 0;
        await tester.pumpWidget(
          _wrap(ClayArrowSquircleButton(tone: tone, onPressed: () => taps++)),
        );

        final size = tester.getSize(find.byType(ClayArrowSquircleButton));
        expect(size.width, closeTo(54.0, 0.1));
        expect(size.height, greaterThanOrEqualTo(54.0));
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        await tester.tap(find.byType(ClayArrowSquircleButton));
        await tester.pumpAndSettle();
        expect(taps, 1);
      }
    });

    testWidgets('exposes custom semanticLabel and disabled state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          const ClayArrowSquircleButton(
            semanticLabel: 'Next step',
            onPressed: null,
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Next step')),
        matchesSemantics(
          label: 'Next step',
          isButton: true,
          isEnabled: false,
          hasEnabledState: true,
        ),
      );

      handle.dispose();
    });
  });
}
