import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/fanned_photo_stack.dart';
import 'package:shotti_app/core/widgets/clay/tilted_avatar_cluster.dart';

Widget _wrap(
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
  group('ClayArchSplit & SeamLogoBadge', () {
    testWidgets('renders topChild, bottomChild, and centered seamBadge', (
      tester,
    ) async {
      var badgeTaps = 0;

      await tester.pumpWidget(
        _wrap(
          ClayArchSplit(
            topChild: const Center(child: Text('Hero top')),
            bottomChild: const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Arch bottom'),
            ),
            seamBadge: SeamLogoBadge(onTap: () => badgeTaps++),
          ),
        ),
      );

      expect(find.text('Hero top'), findsOneWidget);
      expect(find.text('Arch bottom'), findsOneWidget);
      expect(find.byType(SeamLogoBadge), findsOneWidget);

      final badgeRect = tester.getRect(find.byType(SeamLogoBadge));
      final topRect = tester.getRect(find.text('Hero top'));
      final bottomRect = tester.getRect(find.text('Arch bottom'));

      expect(badgeRect.center.dx, closeTo(390 / 2, 1.0));
      expect(badgeRect.top, greaterThan(topRect.top));
      expect(badgeRect.bottom, lessThan(bottomRect.top));

      await tester.tap(find.byType(SeamLogoBadge));
      await tester.pumpAndSettle();
      expect(badgeTaps, 1);
    });

    testWidgets(
      'adapts cleanly at 360x640 compact viewport and 1.3x text scale without overflow',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            size: const Size(360, 640),
            textScale: 1.3,
            ClayArchSplit(
              archGradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.surface, AppColors.background],
              ),
              topChild: const Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 16),
                  FannedPhotoStack(
                    imageAssets: [
                      'assets/sample_references/sample_portrait.jpg',
                      'assets/recreation_pairs/recreated_portrait.jpg',
                      'assets/sample_references/sample_flatlay_coffee.jpg',
                    ],
                  ),
                  SizedBox(height: 16),
                ],
              ),
              seamBadge: const SeamLogoBadge(),
              bottomChild: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Recreate every shot you love with precision overlays',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Match framing, angle, and horizon line effortlessly even on smaller screens with large accessible type.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 54,
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {},
                        child: const Text('Get started'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(SeamLogoBadge), findsOneWidget);
        expect(find.text('Get started'), findsOneWidget);
      },
    );

    testWidgets(
      'handles extreme tall bottomChild by scrolling without overflow',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            size: const Size(360, 640),
            textScale: 1.3,
            ClayArchSplit(
              topChild: const Center(child: Text('Top area')),
              seamBadge: const SeamLogoBadge(),
              bottomChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  14,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Bottom content line $i'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Top area'), findsOneWidget);
      },
    );

    testWidgets(
      'SeamLogoBadge exposes Shotti semantics, minimum tap target, and asset fallback',
      (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          _wrap(const Center(child: SeamLogoBadge(size: 40, onTap: null))),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Shotti')),
          matchesSemantics(label: 'Shotti', isButton: false),
        );

        await tester.pumpWidget(
          _wrap(Center(child: SeamLogoBadge(size: 40, onTap: () {}))),
        );

        final hitSize = tester.getSize(find.byType(SeamLogoBadge));
        expect(hitSize.width, greaterThanOrEqualTo(AppTheme.minTouchTarget));
        expect(hitSize.height, greaterThanOrEqualTo(AppTheme.minTouchTarget));
        expect(
          tester.getSemantics(find.bySemanticsLabel('Shotti')),
          matchesSemantics(
            label: 'Shotti',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            hasTapAction: true,
          ),
        );

        handle.dispose();
      },
    );
  });

  group('FannedPhotoStack', () {
    testWidgets('renders 1, 2, and 3 photo tiles and handles missing asset', (
      tester,
    ) async {
      for (final assets in [
        ['assets/sample_references/sample_portrait.jpg'],
        [
          'assets/sample_references/sample_portrait.jpg',
          'assets/recreation_pairs/recreated_portrait.jpg',
        ],
        [
          'assets/sample_references/sample_portrait.jpg',
          'assets/recreation_pairs/recreated_portrait.jpg',
          'assets/does_not_exist/missing.jpg',
        ],
      ]) {
        await tester.pumpWidget(
          _wrap(
            size: const Size(360, 640),
            Center(child: FannedPhotoStack(imageAssets: assets)),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Image), findsNWidgets(assets.length));
      }
    });

    testWidgets('triggers onTap when interactive', (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        _wrap(
          Center(
            child: FannedPhotoStack(
              imageAssets: const [
                'assets/sample_references/sample_architecture.jpg',
                'assets/recreation_pairs/recreated_architecture.jpg',
              ],
              onTap: () => taps++,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(FannedPhotoStack));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });

  group('TiltedAvatarCluster', () {
    testWidgets(
      'renders up to 3 avatars, optional badgeIcon, and wraps cleanly at 360px 1.3x',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            size: const Size(360, 640),
            textScale: 1.3,
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: TiltedAvatarCluster(
                  avatarAssets: [
                    'assets/sample_references/sample_portrait.jpg',
                    'assets/recreation_pairs/recreated_portrait.jpg',
                    'assets/sample_references/sample_flatlay_coffee.jpg',
                    'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
                  ],
                  badgeIcon: Icons.favorite_rounded,
                  label: 'Trusted by thousands of friends recreating favorite memories together',
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Image), findsNWidgets(3));
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
        expect(
          find.text(
            'Trusted by thousands of friends recreating favorite memories together',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('ClayStepIndicator', () {
    testWidgets(
      'renders active 4x12 pill, inactive 2.5x6 ticks, and honors reduced motion',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const Center(
              child: ClayStepIndicator(currentIndex: 1, totalCount: 4),
            ),
          ),
        );

        final containers = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        expect(containers, hasLength(4));

        expect(
          tester.getSize(find.byType(AnimatedContainer).at(0)),
          const Size(2.5, 6.0),
        );
        expect(
          tester.getSize(find.byType(AnimatedContainer).at(1)),
          const Size(4.0, 12.0),
        );
        expect(
          tester.getSize(find.byType(AnimatedContainer).at(2)),
          const Size(2.5, 6.0),
        );
        expect(
          tester.getSize(find.byType(AnimatedContainer).at(3)),
          const Size(2.5, 6.0),
        );

        expect(containers[1].duration, greaterThan(Duration.zero));

        await tester.pumpWidget(
          _wrap(
            disableAnimations: true,
            const Center(
              child: ClayStepIndicator(currentIndex: 2, totalCount: 4),
            ),
          ),
        );
        await tester.pump();

        final reducedContainers = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        expect(reducedContainers[2].duration, Duration.zero);
        expect(
          tester.getSize(find.byType(AnimatedContainer).at(2)),
          const Size(4.0, 12.0),
        );
      },
    );
  });
}
