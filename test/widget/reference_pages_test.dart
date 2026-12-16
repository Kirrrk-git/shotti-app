import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

import '../support/in_memory_inbox.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/references/presentation/references_screen.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';
import 'package:shotti_app/features/studio/presentation/studio_screen.dart';
import 'package:shotti_app/features/together/presentation/together_screen.dart';

class _FakeMultiImagePickerPlatform extends ImagePickerPlatform {
  _FakeMultiImagePickerPlatform(this.paths);

  final List<String> paths;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    return <XFile>[for (final String path in paths) XFile(path)];
  }
}

class _PageEmptyRecreationRepository implements RecreationRepository {
  @override
  Future<void> deleteRecreation(String id) async {}
  @override
  Future<RecreationPair?> getRecreationById(String id) async => null;
  @override
  Future<int> getRecreationCount() async => 0;
  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 20}) async =>
      const [];
  @override
  Future<void> saveRecreation(RecreationPair pair) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  Widget wrapScreen(
    Widget child, {
    InMemoryReferenceInboxRepository? inboxRepository,
    bool disableAnimations = false,
  }) {
    return ProviderScope(
      overrides: [
        referenceInboxRepositoryProvider.overrideWithValue(
          inboxRepository ?? InMemoryReferenceInboxRepository(),
        ),
        recreationRepositoryProvider.overrideWithValue(
          _PageEmptyRecreationRepository(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: disableAnimations
            ? (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              )
            : null,
        home: child,
      ),
    );
  }

  group('Option A Consolidated Pages & Assets', () {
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
      'StudioScreen shows Local Studio workbench, action strip, Ready to Shoot queue, and Starter Reference Pack',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const StudioScreen()));
        await tester.pumpAndSettle();

        expect(find.text('shotti'), findsOneWidget);
        expect(
          find.byKey(const Key('studio_pick_reference_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('studio_try_sample_button')),
          findsOneWidget,
        );
        expect(find.text('Ready to Shoot'), findsOneWidget);
        expect(find.text('Your Recreations'), findsOneWidget);
        expect(find.text('No recreations yet'), findsOneWidget);
        expect(find.byKey(const Key('studio_account_button')), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Starter Reference Pack'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Starter Reference Pack'), findsOneWidget);

        // Fake social chrome and vanity metrics stay excluded
        expect(find.text('Add story'), findsNothing);
        expect(find.text('Followers'), findsNothing);
        expect(find.text('Following'), findsNothing);
        expect(find.text('2.2K'), findsNothing);
        expect(find.text('12.3k'), findsNothing);
        expect(find.text('Local Guest'), findsNothing);
      },
    );

    testWidgets(
      'Studio imports every photo from the system multi-picker in one batch',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final ImagePickerPlatform previousPicker = ImagePickerPlatform.instance;
        ImagePickerPlatform.instance = _FakeMultiImagePickerPlatform(const [
          '/tmp/studio_photo_one.jpg',
          '/tmp/studio_photo_two.jpg',
          '/tmp/studio_photo_three.jpg',
        ]);
        addTearDown(() => ImagePickerPlatform.instance = previousPicker);

        final inboxRepository = InMemoryReferenceInboxRepository();
        await tester.pumpWidget(
          wrapScreen(
            const StudioScreen(),
            inboxRepository: inboxRepository,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('studio_pick_reference_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add Photos from Gallery'));
        await tester.pumpAndSettle();

        final saved = await inboxRepository.getAll();
        expect(saved, hasLength(3));
        expect(
          saved.map((item) => item.imagePath),
          containsAll(<String>[
            '/tmp/studio_photo_one.jpg',
            '/tmp/studio_photo_two.jpg',
            '/tmp/studio_photo_three.jpg',
          ]),
        );
      },
    );

    testWidgets(
      'ReferencesScreen shows category filters, bookmark toggle, long-press actions, and Hero preview',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const ReferencesScreen()));
        await tester.pumpAndSettle();

        expect(find.text('References'), findsOneWidget);
        expect(find.byKey(const Key('references_import_button')), findsNothing);
        expect(
          find.byKey(const Key('search_burger_menu_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('references_saved_filter_button')),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Portrait'), findsOneWidget);
        expect(find.text('Aesthetic'), findsOneWidget);
        expect(find.text('Looks'), findsOneWidget);
        expect(find.text('Rose Garden Sunlight'), findsOneWidget);

        // Tap card -> Edge-to-edge preview page with dominant Recreate & floating bookmark toggle
        await tester.tap(find.text('Rose Garden Sunlight'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('references_recipe_sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('recipe_shoot_in_camera_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('recipe_save_queue_button')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('recipe_save_queue_button')));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.bookmark_rounded), findsWidgets);
        Navigator.of(
          tester.element(find.byKey(const Key('references_recipe_sheet'))),
        ).pop();
        await tester.pumpAndSettle();

        // Long-press tile exposes working actions without 3-dot icon clutter
        await tester.longPress(
          find.byKey(const Key('references_pin_more_demo_floral_portrait')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Recreate'), findsOneWidget);
        expect(find.text('Unsave'), findsOneWidget);
        expect(find.text('Hide'), findsOneWidget);
        expect(find.text('Download image'), findsNothing);

        await tester.tap(find.text('Hide'));
        await tester.pumpAndSettle();
        expect(find.text('Rose Garden Sunlight'), findsNothing);
      },
    );

    testWidgets(
      'TogetherScreen streamlines Challenges & Friends without nested sub-tabs or hero banners',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapScreen(const TogetherScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Together'), findsOneWidget);
        expect(
          find.byKey(const Key('together_tab_challenges')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('together_tab_friends')), findsOneWidget);
        expect(
          find.byKey(const Key('together_create_challenge_button')),
          findsOneWidget,
        );
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);
        expect(find.text('Golden Backlight & Long Shadows'), findsNothing);
        expect(find.text('3w streak'), findsNothing);

        // Open challenge composer -> verify real reference picker & zero https:// URL input
        await tester.tap(
          find.byKey(const Key('together_create_challenge_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('create_challenge_sheet')), findsOneWidget);
        expect(
          find.byKey(const Key('create_challenge_title_field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('create_challenge_pick_photo_button')),
          findsOneWidget,
        );
        expect(find.text('https://...'), findsNothing);
        expect(find.text('Reference Image URL'), findsNothing);

        Navigator.of(
          tester.element(find.byKey(const Key('create_challenge_sheet'))),
        ).pop();
        await tester.pumpAndSettle();

        // Switch to Friends segment -> People opens cleanly from header without nested sub-tabs
        await tester.tap(find.byKey(const Key('together_tab_friends')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('together_add_friend_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('together_people_button')), findsOneWidget);
        expect(find.text('Private Friends Circle'), findsOneWidget);

        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();
        expect(find.text('Invite by User ID'), findsOneWidget);
        expect(find.text('No friends connected yet'), findsOneWidget);
      },
    );

    testWidgets(
      'RecreationReferenceStage displays crisp SHOT/REF badge synced with toggle',
      (tester) async {
        bool showRef = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 300,
                      height: 360,
                      child: RecreationReferenceStage(
                        referenceWidget: const ColoredBox(color: Colors.pink),
                        recreationWidget: const ColoredBox(color: Colors.teal),
                        showingReference: showRef,
                        onToggleReference: () =>
                            setState(() => showRef = !showRef),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('stage_state_badge')), findsOneWidget);
        expect(find.text('REF'), findsOneWidget);
        expect(find.text('SHOT'), findsNothing);

        await tester.tap(find.byKey(const Key('stage_state_badge')));
        await tester.pumpAndSettle();

        expect(find.text('SHOT'), findsOneWidget);
        expect(find.text('REF'), findsNothing);
      },
    );

    testWidgets('StudioNavIcon supports all Option A tabs cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                StudioNavIcon(tab: StudioNavTab.studio, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.references, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.together, isSelected: true),
                StudioNavIcon(tab: StudioNavTab.together, isSelected: false),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(StudioNavIcon), findsNWidgets(4));
      expect(
        find.descendant(
          of: find.byType(StudioNavIcon),
          matching: find.byType(CustomPaint),
        ),
        findsNWidgets(4),
      );
    });

    testWidgets(
      'Option A screens meet 48dp touch targets and adapt cleanly on tablet & 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Widget wrapTabletScaled(Widget child) {
          return ProviderScope(
            overrides: [
              referenceInboxRepositoryProvider.overrideWithValue(
                InMemoryReferenceInboxRepository(),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _PageEmptyRecreationRepository(),
              ),
            ],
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

        await tester.pumpWidget(wrapTabletScaled(const StudioScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(ListView).first).width,
          lessThanOrEqualTo(840.0),
        );
        expect(
          tester.getSize(find.byKey(const Key('studio_account_button'))).height,
          greaterThanOrEqualTo(48.0),
        );

        await tester.pumpWidget(wrapTabletScaled(const ReferencesScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(ListView).first).width,
          lessThanOrEqualTo(840.0),
        );

        await tester.pumpWidget(wrapTabletScaled(const TogetherScreen()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(CustomScrollView)).width,
          lessThanOrEqualTo(840.0),
        );
      },
    );
  });
}
