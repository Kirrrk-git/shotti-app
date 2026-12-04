import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/app_error_view.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/section_header.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('Reusable UI Components Tests', () {
    testWidgets(
      'AppButton renders label, handles tap, and meets touch target',
      (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          buildTestableWidget(
            AppButton(
              label: 'Start recreating',
              onPressed: () => tapped = true,
            ),
          ),
        );

        expect(find.text('Start recreating'), findsOneWidget);

        final buttonFinder = find.byType(FilledButton);
        final size = tester.getSize(buttonFinder);
        expect(size.height, greaterThanOrEqualTo(48.0));

        await tester.tap(buttonFinder);
        await tester.pump();
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'AppButton shows progress indicator and ignores taps when loading',
      (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          buildTestableWidget(
            AppButton(
              label: 'Saving',
              isLoading: true,
              onPressed: () => tapped = true,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Saving'), findsNothing);

        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        expect(tapped, isFalse);
      },
    );

    testWidgets(
      'AppIconButton enforces semantic label and minimum 48px hit target',
      (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          buildTestableWidget(
            AppIconButton(
              icon: Icons.camera_alt,
              semanticLabel: 'Capture photo',
              tooltip: 'Capture button',
              onPressed: () => tapped = true,
            ),
          ),
        );

        final iconFinder = find.byType(AppIconButton);
        final size = tester.getSize(iconFinder);
        expect(size.width, greaterThanOrEqualTo(48.0));
        expect(size.height, greaterThanOrEqualTo(48.0));

        await tester.tap(iconFinder);
        await tester.pump();
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'AppEmptyState displays icon, title, description, and optional action',
      (tester) async {
        var actionTapped = false;

        await tester.pumpWidget(
          buildTestableWidget(
            AppEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'No recreations yet',
              description: 'Your photos will live here.',
              actionLabel: 'Create first',
              onActionPressed: () => actionTapped = true,
            ),
          ),
        );

        expect(find.text('No recreations yet'), findsOneWidget);
        expect(find.text('Your photos will live here.'), findsOneWidget);
        expect(find.text('Create first'), findsOneWidget);

        await tester.tap(find.text('Create first'));
        await tester.pump();
        expect(actionTapped, isTrue);
      },
    );

    testWidgets('SectionHeader renders title, subtitle, and trailing widget', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const SectionHeader(
            title: 'Categories',
            subtitle: 'Choose inspiration category',
            trailing: Text('See all'),
          ),
        ),
      );

      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Choose inspiration category'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
    });

    testWidgets('AppErrorView renders plain-language error and handles retry', (
      tester,
    ) async {
      var retryTapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          AppErrorView(
            title: 'Something went wrong',
            message: 'Unable to connect.',
            actionHint: 'Check your connection.',
            retryLabel: 'Try again',
            onRetry: () => retryTapped = true,
          ),
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Unable to connect.'), findsOneWidget);
      expect(find.text('Check your connection.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(retryTapped, isTrue);
    });

    testWidgets(
      'AppButton scales cleanly on pointer down while firing onPressed',
      (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          buildTestableWidget(
            AppButton(label: 'Press feedback', onPressed: () => tapped = true),
          ),
        );

        final animatedScaleFinder = find.descendant(
          of: find.byType(AppButton),
          matching: find.byType(AnimatedScale),
        );
        expect(tester.widget<AnimatedScale>(animatedScaleFinder).scale, 1.0);

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(FilledButton)),
        );
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.widget<AnimatedScale>(animatedScaleFinder).scale, 0.97);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.widget<AnimatedScale>(animatedScaleFinder).scale, 1.0);
        expect(tapped, isTrue);
      },
    );

    testWidgets('StudioContentFrame caps wide viewports at 840px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestableWidget(
          const StudioContentFrame(
            child: SizedBox(width: double.infinity, height: 100),
          ),
        ),
      );

      final boxSize = tester.getSize(find.byType(SizedBox).last);
      expect(boxSize.width, StudioLayoutMetrics.maxContentWidth);
      expect(StudioLayoutMetrics.columnsForWidth(375), 2);
      expect(StudioLayoutMetrics.columnsForWidth(720), 3);
    });
  });
}
