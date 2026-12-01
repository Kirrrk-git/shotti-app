import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/explore_screen.dart';
import 'package:shotti_app/features/friends_challenges/presentation/friends_challenges_screen.dart';
import 'package:shotti_app/features/home/presentation/home_screen.dart';
import 'package:shotti_app/features/profile_gallery/presentation/profile_gallery_screen.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';

void main() {
  Widget wrapScreen(Widget child) {
    return ProviderScope(
      child: MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  group('Recreated Reference Pages & Assets', () {
    testWidgets('All 9 demo gallery and sample images decode cleanly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final item in DemoShowcaseCatalog.exploreItems) {
          final data = await rootBundle.load(item.sample.assetPath);
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          expect(
            frame.image.width,
            greaterThan(0),
            reason: '${item.sample.assetPath} failed width check',
          );
          expect(
            frame.image.height,
            greaterThan(0),
            reason: '${item.sample.assetPath} failed height check',
          );
          frame.image.dispose();
          codec.dispose();
        }
      });
    });

    testWidgets(
      'HomeScreen renders without italic fonts and shows popular strip',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const HomeScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Shotti'), findsOneWidget);
        expect(find.text('Start Shooting'), findsOneWidget);
        expect(find.text('Explore Popular'), findsOneWidget);
        expect(find.text('Join the community'), findsOneWidget);
        expect(find.text('189K'), findsOneWidget);
        expect(
          find.byIcon(Icons.local_fire_department_rounded),
          findsAtLeastNWidgets(3),
        );
        expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);

        final textWidgets = tester.widgetList<Text>(find.byType(Text));
        for (final text in textWidgets) {
          expect(
            text.style?.fontStyle,
            isNot(FontStyle.italic),
            reason: 'Unexpected italic style on "${text.data}"',
          );
        }
      },
    );

    testWidgets('ExploreScreen renders Pinterest masonry grid with counts', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrapScreen(const ExploreScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Portrait'), findsOneWidget);
      expect(find.text('Aesthetic'), findsOneWidget);
      expect(find.text('Looks'), findsOneWidget);
      expect(find.text('12.4K'), findsOneWidget);
      expect(find.text('8.7K'), findsOneWidget);
    });

    testWidgets('FriendsChallengesScreen renders populated stories and tabs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrapScreen(const FriendsChallengesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Add Story'), findsOneWidget);
      expect(find.text('Mika'), findsWidgets);
      expect(find.text('Kenji'), findsWidgets);
      // Numbers follow each left action icon cleanly (no bookmark count)
      expect(find.text('148'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('23'), findsNothing);
      expect(find.textContaining('likes'), findsNothing);
      expect(find.textContaining('comments'), findsNothing);
      // Three-dot post icon replaced by double-line burger menu
      expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
      expect(find.byTooltip('Menu'), findsOneWidget);
      expect(find.byTooltip('Post options'), findsWidgets);

      // Tapping Like updates numeric counter cleanly
      await tester.tap(find.text('148'));
      await tester.pumpAndSettle();
      expect(find.text('149'), findsOneWidget);

      await tester.tap(find.text('Active'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Challenges'), findsOneWidget);

      await tester.tap(find.text('Suggestions'));
      await tester.pumpAndSettle();
      expect(find.text('Suggested Photographers'), findsOneWidget);
    });

    testWidgets(
      'ProfileGalleryScreen populates Creations, Saved, and Collections',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const ProfileGalleryScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.text('Edit Profile'), findsOneWidget);
        expect(find.text('Creations'), findsOneWidget);

        await tester.tap(find.text('Saved').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Collections'));
        await tester.pumpAndSettle();
        expect(find.text('Portraits'), findsOneWidget);
      },
    );

    testWidgets('StudioNavIcon uses consistent Home and Explore icons', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                StudioNavIcon(tab: StudioNavTab.home, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.home, isSelected: false),
                StudioNavIcon(tab: StudioNavTab.explore, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.explore, isSelected: false),
                StudioNavIcon(tab: StudioNavTab.friends, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.profile, isSelected: false),
              ],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byIcon(Icons.explore_rounded), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);
    });
  });
}
