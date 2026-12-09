import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/challenges/presentation/challenges_screen.dart';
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

  group('Camera-Centered Studio Pages & Assets', () {
    testWidgets('All demo gallery, pair, and sample images decode cleanly', (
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
        for (final pair in DemoShowcaseCatalog.demoProfilePairs) {
          final data = await rootBundle.load(pair.recreationAsset);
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

    testWidgets(
      'HomeScreen shows editorial studio header, stories strip, and social recreation feed',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const HomeScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.text('Add story'), findsOneWidget);
        expect(find.byKey(const Key('home_search_button')), findsOneWidget);
        expect(
          find.byKey(const Key('home_notifications_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('home_profile_button')), findsOneWidget);
        expect(find.text('Aira Lin'), findsOneWidget);
        expect(find.text('Mika Tan'), findsOneWidget);

        // Unnecessary eyebrows and legacy telemetry badges stay excluded
        expect(find.text('ACTIVE SCENE · CAFE STUDY'), findsNothing);
        expect(find.text('REF · 4:5'), findsNothing);
        expect(find.textContaining('GHOST '), findsNothing);
        expect(find.text('W14'), findsNothing);
        expect(find.text('189K'), findsNothing);
        expect(find.text('Join the community'), findsNothing);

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

    testWidgets(
      'ExploreScreen shows Search studio header, burger menu, category pills, and heart reacts',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const ExploreScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Search'), findsOneWidget);
        expect(
          find.byKey(const Key('search_burger_menu_button')),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Portrait'), findsOneWidget);
        expect(find.text('Aesthetic'), findsOneWidget);
        expect(find.text('Looks'), findsOneWidget);
        expect(find.text('Rose Garden Sunlight'), findsOneWidget);

        // Aspect ratio badges removed from cards
        expect(find.text('4:5'), findsNothing);
        expect(find.text('3:4'), findsNothing);
        expect(find.text('1:1'), findsNothing);

        // Burger menu exposes Saved Lookbook & Reset actions cleanly
        await tester.tap(find.byKey(const Key('search_burger_menu_button')));
        await tester.pumpAndSettle();
        expect(find.text('Saved Lookbook'), findsOneWidget);
        await tester.tap(find.text('Reset Search & Filters'));
        await tester.pumpAndSettle();

        // Heart react counts remain responsive
        expect(find.text('12.4K'), findsOneWidget);
        expect(find.text('8.7K'), findsOneWidget);
        expect(find.byIcon(Icons.favorite_rounded), findsNothing);

        await tester.tap(find.byIcon(Icons.favorite_border_rounded).first);
        await tester.pump();
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

        // 3-dot Pinterest menu opens relevant actions without redundant "See more"
        expect(find.byIcon(Icons.more_horiz_rounded), findsWidgets);
        await tester.tap(
          find.byKey(const Key('explore_pin_more_demo_floral_portrait')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Open in Camera'), findsOneWidget);
        expect(find.text('Download image'), findsOneWidget);
        expect(find.text('See less'), findsOneWidget);
        expect(find.text('Report image'), findsOneWidget);
        expect(find.text('See more'), findsNothing);

        await tester.tap(find.text('See less'));
        await tester.pumpAndSettle();
        expect(find.text('Rose Garden Sunlight'), findsNothing);
      },
    );

    testWidgets(
      'ChallengesScreen highlights twilight hero, streak, and clean pair studies',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const ChallengesScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Challenges'), findsOneWidget);
        expect(find.text('3w streak'), findsOneWidget);
        expect(find.text('Week 14 · 2 days left'), findsOneWidget);
        expect(
          find.byKey(const Key('challenges_create_button')),
          findsOneWidget,
        );
        expect(find.text('Golden Backlight & Long Shadows'), findsOneWidget);
        expect(find.text('Shoot Entry'), findsOneWidget);
        expect(find.text('Pair Studies'), findsOneWidget);
        expect(find.text('Reference'), findsWidgets);
        expect(find.text('Shot'), findsWidgets);
        expect(find.text('Use this reference in Camera'), findsWidgets);

        // Micro telemetry and overlaid photo pills removed
        expect(find.text('WEEK 14 · 2D LEFT'), findsNothing);
        expect(find.text('428 pairs'), findsNothing);
        expect(find.text('REF'), findsNothing);
        expect(find.text('SHOT'), findsNothing);
        expect(find.textContaining('horizon match'), findsNothing);

        await tester.tap(find.text('Active Briefs'));
        await tester.pumpAndSettle();
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);
      },
    );

    testWidgets(
      'FriendsChallengesScreen exposes header actions and PiP pair feed cards',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const FriendsChallengesScreen()));
        await tester.pumpAndSettle();

        // Top-right hidden burger menu is gone; Challenges and Add are visible
        expect(find.byTooltip('Menu'), findsNothing);
        expect(
          find.byKey(const Key('friends_challenges_shortcut')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('friends_add_button')), findsOneWidget);

        expect(find.text('Add Story'), findsOneWidget);
        expect(find.text('Mika'), findsWidgets);
        expect(find.text('Kenji'), findsWidgets);
        expect(find.text('Try Ref'), findsWidgets);

        // Numeric reaction counts remain responsive
        expect(find.text('148'), findsOneWidget);
        await tester.tap(find.text('148'));
        await tester.pumpAndSettle();
        expect(find.text('149'), findsOneWidget);

        // Clean 2-tab switch ("Feed" | "People")
        await tester.tap(find.text('People'));
        await tester.pumpAndSettle();
        expect(find.text('Invite by User ID'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Suggested Photographers'),
          240,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Suggested Photographers'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileGalleryScreen renders horizontal handle header and 3-tab media grid',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const ProfileGalleryScreen()));
        await tester.pumpAndSettle();

        expect(find.text('FOLIO · @local_studio'), findsNothing);
        expect(find.text('@local_studio'), findsOneWidget);
        expect(find.text('Local Guest'), findsOneWidget);
        expect(find.text('Edit Profile'), findsOneWidget);
        expect(find.text('Creations'), findsOneWidget);
        expect(find.text('Collections'), findsOneWidget);
        expect(find.text('Saved'), findsOneWidget);

        await tester.tap(find.text('Saved'));
        await tester.pumpAndSettle();
        expect(find.text('No saved references yet'), findsOneWidget);
      },
    );

    testWidgets('StudioNavIcon supports all tabs cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                StudioNavIcon(tab: StudioNavTab.home, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.explore, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.challenges, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.challenges, isSelected: false),
                StudioNavIcon(tab: StudioNavTab.friends, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.profile, isSelected: false),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(StudioNavIcon), findsNWidgets(6));
      expect(
        find.descendant(
          of: find.byType(StudioNavIcon),
          matching: find.byType(CustomPaint),
        ),
        findsNWidgets(6),
      );
    });

    testWidgets(
      'Core screens meet 48dp touch targets and adapt cleanly on tablet & 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Widget wrapTabletScaled(Widget child) {
          return ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, inner) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: inner!,
              ),
              home: child,
            ),
          );
        }

        await tester.pumpWidget(wrapTabletScaled(const HomeScreen()));
        await tester.pumpAndSettle();
        final homeRenderWidth = tester
            .getSize(find.byType(ListView).first)
            .width;
        expect(homeRenderWidth, lessThanOrEqualTo(840.0));
        expect(
          tester.getSize(find.byKey(const Key('home_search_button'))).height,
          greaterThanOrEqualTo(48.0),
        );

        await tester.pumpWidget(wrapTabletScaled(const ExploreScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(ListView).first).width,
          lessThanOrEqualTo(840.0),
        );

        await tester.pumpWidget(wrapTabletScaled(const ProfileGalleryScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(ListView).first).width,
          lessThanOrEqualTo(840.0),
        );

        await tester.pumpWidget(wrapTabletScaled(const ChallengesScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(CustomScrollView)).width,
          lessThanOrEqualTo(840.0),
        );
      },
    );
  });
}
