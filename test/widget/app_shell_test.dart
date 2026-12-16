import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

import '../support/in_memory_inbox.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/camera/presentation/widgets/reference_shutter_deck.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

class _ShellFakeCameraService implements BaseCameraService {
  @override
  CameraController? get controller => null;
  @override
  bool get isInitialized => true;
  @override
  Future<List<CameraDescription>> getAvailableCameras() async => const [
    CameraDescription(
      name: 'back_cam',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];
  @override
  Future<void> initializeCamera(CameraDescription description) async {}
  @override
  Future<void> setFlashMode(FlashMode mode) async {}
  @override
  Future<double> getMinZoomLevel() async => 1.0;
  @override
  Future<double> getMaxZoomLevel() async => 4.0;
  @override
  Future<void> setZoomLevel(double zoom) async {}
  @override
  Future<double> getMinExposureOffset() async => -2.0;
  @override
  Future<double> getMaxExposureOffset() async => 2.0;
  @override
  Future<double> setExposureOffset(double offset) async => offset;
  @override
  Future<void> setExposureMode(ExposureMode mode) async {}
  @override
  Future<void> setExposurePoint(Offset? point) async {}
  @override
  Future<void> setFocusMode(FocusMode mode) async {}
  @override
  Future<void> setFocusPoint(Offset? point) async {}
  @override
  Future<XFile> takePicture() async => XFile('/tmp/test_captured.jpg');
  @override
  Future<void> dispose() async {}
}

class _ShellEmptyRecreationRepository implements RecreationRepository {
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

Widget _buildTestApp() {
  return ProviderScope(
    overrides: [
      cameraServiceProvider.overrideWithValue(_ShellFakeCameraService()),
      referenceInboxRepositoryProvider.overrideWithValue(
        InMemoryReferenceInboxRepository(),
      ),
      recreationRepositoryProvider.overrideWithValue(
        _ShellEmptyRecreationRepository(),
      ),
    ],
    child: const ShottiApp(),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  group('Option A AppShell & Navigation Flow Tests', () {
    setUp(() {
      TestWidgetsFlutterBinding
          .instance
          .platformDispatcher
          .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.platformDispatcher
          .clearAccessibilityFeaturesTestValue();
    });

    testWidgets(
      'App renders Vault workbench with 3 + Camera dock and horizontal pager',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Vault'), findsWidgets);
        expect(find.byKey(const Key('studio_account_button')), findsOneWidget);
        expect(find.text('Ready to Shoot'), findsOneWidget);
        expect(find.text('Your Recreations'), findsOneWidget);

        // Legacy social chrome stays excluded
        expect(find.text('Add story'), findsNothing);
        expect(find.text('Followers'), findsNothing);
        expect(find.text('Following'), findsNothing);
        expect(find.text('2.2K'), findsNothing);
        expect(find.text('3w streak'), findsNothing);
        expect(find.text('12.3k'), findsNothing);

        // Option A dock: Studio · References · [Camera] · Together
        expect(find.byKey(const Key('nav_studio')), findsOneWidget);
        expect(find.byKey(const Key('nav_references')), findsOneWidget);
        expect(find.byKey(const Key('nav_capture')), findsOneWidget);
        expect(find.byKey(const Key('nav_together')), findsOneWidget);
        expect(find.byKey(const Key('app_shell_pager')), findsOneWidget);
        expect(find.byKey(const Key('nav_home')), findsNothing);
        expect(find.byKey(const Key('nav_explore')), findsNothing);
        expect(find.byKey(const Key('nav_challenges')), findsNothing);
        expect(find.byKey(const Key('nav_profile')), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('nav_capture')),
            matching: find.byType(ShottiCameraIcon),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('All demo gallery and sample images decode cleanly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final item in DemoShowcaseCatalog.exploreItems) {
          final data = await rootBundle.load(item.sample.assetPath);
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
      'Navigates across Studio, References, Together, and Account & Settings sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_references')));
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_together')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('together_create_challenge_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_studio')));
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);

        // Account & Settings sheet exposes "Launch directly to Camera" & "Replay onboarding"
        await tester.tap(find.byKey(const Key('studio_account_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('studio_account_sheet')), findsOneWidget);
        expect(
          find.byKey(const Key('settings_launch_to_camera_switch')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_replay_onboarding_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('settings_launch_to_camera_switch')),
        );
        await tester.pumpAndSettle();
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('launch_directly_to_camera_guest'), isTrue);
      },
    );

    testWidgets(
      'Horizontal swipe moves across Vault, Discover, and Together in both directions',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);

        // Vault -> Discover.
        await tester.dragFrom(const Offset(340, 420), const Offset(-280, 0));
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);

        // Discover -> Together.
        await tester.dragFrom(const Offset(340, 420), const Offset(-280, 0));
        await tester.pumpAndSettle();
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);

        // Together -> Discover -> Vault.
        await tester.dragFrom(const Offset(50, 420), const Offset(280, 0));
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);
        await tester.dragFrom(const Offset(50, 420), const Offset(280, 0));
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Vault search highlights the full oval container with no pink inner field',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('vault_search_button')));
        await tester.pumpAndSettle();

        final containerFinder = find.byKey(const Key('vault_search_container'));
        expect(containerFinder, findsOneWidget);
        final container = tester.widget<AnimatedContainer>(containerFinder);
        final decoration = container.decoration! as BoxDecoration;
        final border = decoration.border! as Border;
        expect(border.top.color, AppColors.obsidian);

        final field = tester.widget<TextField>(
          find.descendant(
            of: containerFinder,
            matching: find.byType(TextField),
          ),
        );
        expect(field.decoration?.filled, isFalse);
        expect(field.decoration?.focusedBorder, InputBorder.none);
        expect(field.decoration?.enabledBorder, InputBorder.none);
        expect(field.focusNode?.hasFocus, isTrue);
      },
    );

    testWidgets(
      'Prominent Capture orb navigates to CameraScreen and Back returns to Studio',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final captureFinder = find.byKey(const Key('nav_capture'));
        expect(captureFinder, findsOneWidget);

        await tester.tap(captureFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CameraScreen), findsOneWidget);
        expect(find.byType(ReferenceShutterDeck), findsOneWidget);

        await tester.tap(find.byKey(const Key('camera_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);
      },
    );

    testWidgets(
      'Adapts to wide screens using 3-tab NavigationRail + Camera FAB',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.text('Vault'), findsWidgets);
        expect(find.text('Discover'), findsWidgets);
        expect(find.text('Together'), findsWidgets);
        expect(find.byTooltip('Start Recreating'), findsOneWidget);
      },
    );

    testWidgets(
      'Renders without overflow at compact 360px width and 1.3x text scale and PopScope returns to Studio',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Vault'), findsWidgets);
        expect(find.text('Your Recreations'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('nav_references')));
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('nav_together')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('together_create_challenge_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);

        // First system Back steps back in tab history: Together -> References.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);

        // Second system Back returns References -> Studio.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);
      },
    );

    testWidgets(
      'Option A Floating Blush Studio Pill places 3 symmetric tabs left of the 56dp Camera orb and meets 48dp touch targets',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final orbRect = tester.getRect(find.byKey(const Key('nav_capture')));
        expect(orbRect.width, 56.0);
        expect(orbRect.height, 56.0);
        expect(orbRect.bottom, lessThan(844.0));

        for (final keyName in const [
          'nav_studio',
          'nav_references',
          'nav_together',
        ]) {
          final rect = tester.getRect(find.byKey(Key(keyName)));
          expect(
            rect.height,
            greaterThanOrEqualTo(48.0),
            reason: '$keyName must meet 48dp min touch target height',
          );
          expect(
            rect.width,
            greaterThanOrEqualTo(48.0),
            reason: '$keyName must meet 48dp min touch target width',
          );
        }

        // Ordering left to right: Studio -> References -> Together -> [Detached Camera Orb]
        final studioDx = tester
            .getCenter(find.byKey(const Key('nav_studio')))
            .dx;
        final refsDx = tester
            .getCenter(find.byKey(const Key('nav_references')))
            .dx;
        final togetherDx = tester
            .getCenter(find.byKey(const Key('nav_together')))
            .dx;
        final orbDx = orbRect.center.dx;
        expect(studioDx, lessThan(refsDx));
        expect(refsDx, lessThan(togetherDx));
        expect(togetherDx, lessThan(orbDx));
      },
    );

    testWidgets(
      'Option A bottom dock extends cleanly above bottom viewPadding safe area',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: 34.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetViewPadding();
        });

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final orbRect = tester.getRect(find.byKey(const Key('nav_capture')));
        final studioRect = tester.getRect(find.byKey(const Key('nav_studio')));
        expect(studioRect.bottom, lessThanOrEqualTo(844.0 - 34.0));
        expect(orbRect.bottom, lessThanOrEqualTo(844.0 - 34.0));
      },
    );

    testWidgets(
      'System Back pops nested Studio Your References folder back step by step',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Enter nested Your References folders from Studio root.
        await tester.tap(find.text('Your References'));
        await tester.pumpAndSettle();
        expect(find.text('Discover'), findsWidgets);
        // Only Discover and Links remain as default folders.
        expect(find.byKey(const Key('folder_tile_photos')), findsNothing);
        expect(find.byKey(const Key('folder_tile_discover')), findsOneWidget);
        expect(find.byKey(const Key('folder_tile_links')), findsOneWidget);

        // Open individual Discover folder inside nested navigator.
        await tester.tap(find.text('Discover').last);
        await tester.pumpAndSettle();
        expect(find.text('All Time'), findsOneWidget);

        // First system Back returns from Discover folder -> Your References root.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('All Time'), findsNothing);
        expect(find.text('Links'), findsWidgets);

        // Second system Back returns Your References -> Studio root.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'System Back returns through main navigation history Together -> References -> Studio',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_references')));
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_together')));
        await tester.pumpAndSettle();
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);

        // First Back pops Together -> References (not fixed Studio).
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);

        // Second Back pops References -> Studio.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Your Recreations'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
