import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

import '../support/in_memory_inbox.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_mode_bar.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/camera/presentation/widgets/in_camera_reference_tray.dart';
import 'package:shotti_app/features/camera/presentation/widgets/reference_shutter_deck.dart';
import 'package:shotti_app/features/camera/presentation/widgets/viewfinder_grid_overlay.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

class TestFakeCameraService implements BaseCameraService {
  @override
  CameraController? get controller => null;

  @override
  bool get isInitialized => true;

  @override
  Future<List<CameraDescription>> getAvailableCameras() async {
    return const [
      CameraDescription(
        name: 'back_cam',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      ),
      CameraDescription(
        name: 'front_cam',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 270,
      ),
    ];
  }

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

class _SeededCameraRecreationRepository implements RecreationRepository {
  @override
  Future<void> deleteRecreation(String id) async {}
  @override
  Future<RecreationPair?> getRecreationById(String id) async => null;
  @override
  Future<int> getRecreationCount() async => 1;
  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 20}) async => [
    RecreationPair(
      id: 'recent_pair_1',
      referenceId: 'sample_portrait',
      referenceImagePath: 'assets/sample_references/sample_portrait.jpg',
      recreationImagePath: 'assets/recreation_pairs/recreated_portrait.jpg',
      createdAt: DateTime(2026, 12, 10),
    ),
  ];
  @override
  Future<void> saveRecreation(RecreationPair pair) async {}
}

class TestFakeSampleReferenceService implements BaseSampleReferenceService {
  @override
  List<SampleReferenceItem> getSampleReferences() =>
      SampleReferenceService.samples;

  @override
  Future<ReferenceImage> loadSampleReference(SampleReferenceItem item) async {
    return ReferenceImage(
      id: item.id,
      filePath: '',
      assetPath: item.assetPath,
      width: item.width,
      height: item.height,
      importedAt: DateTime.now(),
      title: item.title,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CameraScreen Widget Tests', () {
    testWidgets(
      'Renders decluttered 5-button top bar, collapsible optical tools panel, and hides CameraModeBar without reference',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 5 decluttered top-bar controls
        expect(find.byKey(const Key('camera_back_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_ratio_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_flash_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_tools_button')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_switch_lens_button')),
          findsOneWidget,
        );

        // Tools panel starts collapsed
        expect(find.byKey(const Key('camera_tools_panel')), findsNothing);
        expect(find.byKey(const Key('camera_timer_button')), findsNothing);
        expect(find.byKey(const Key('camera_grid_button')), findsNothing);
        expect(find.byKey(const Key('camera_level_button')), findsNothing);

        // Single zoom pill inside viewfinder + shutter deck + no-ref prompt
        expect(
          find.byKey(const Key('camera_zoom_cycle_button')),
          findsOneWidget,
        );
        expect(find.byType(ReferenceShutterDeck), findsOneWidget);
        expect(
          find.byKey(const Key('camera_reference_slot_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_shutter_button')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_last_take_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('camera_add_reference_pill')),
          findsOneWidget,
        );

        // CameraModeBar is hidden when no reference is loaded
        expect(find.byType(CameraModeBar), findsNothing);

        // Open Tools panel and toggle Grid directly
        await tester.tap(find.byKey(const Key('camera_tools_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_tools_panel')), findsOneWidget);
        expect(find.byKey(const Key('camera_timer_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_grid_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_level_button')), findsNothing);

        await tester.tap(find.byKey(const Key('camera_grid_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ViewfinderGridOverlay), findsOneWidget);
      },
    );

    testWidgets(
      'In-Camera Reference Tray shows Photos, Saved Queue, and Samples and loads reference without leaving Camera',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return MaterialApp(
                  theme: AppTheme.cameraDarkTheme,
                  home: const CameraScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        capturedRef
            .read(savedLookbookProvider.notifier)
            .toggle('demo_floral_portrait');

        await tester.tap(find.byKey(const Key('camera_reference_slot_button')));
        await tester.pumpAndSettle();

        expect(find.byType(InCameraReferenceTray), findsOneWidget);
        expect(find.byKey(const Key('tray_tab_photos')), findsOneWidget);
        expect(find.byKey(const Key('tray_tab_saved')), findsOneWidget);
        expect(find.byKey(const Key('tray_tab_samples')), findsOneWidget);

        expect(
          find.byKey(const Key('tray_saved_demo_floral_portrait')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('tray_tab_photos')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('tray_pick_from_photos_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('tray_tab_samples')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tray_sample_sample_portrait')));
        await tester.pumpAndSettle();

        expect(find.byType(InCameraReferenceTray), findsNothing);
        expect(capturedRef.read(cameraControllerProvider).hasReference, isTrue);
        expect(
          capturedRef.read(cameraControllerProvider).referenceImage?.id,
          'sample_portrait',
        );
        expect(find.byType(CameraModeBar), findsOneWidget);
      },
    );

    testWidgets(
      'Compact Guide Strip shows Lock + More toggle and expands Mirror, Match, Reset, Clear cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return MaterialApp(
                  theme: AppTheme.cameraDarkTheme,
                  home: const CameraScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        capturedRef
            .read(cameraControllerProvider.notifier)
            .setReferenceImage(
              ReferenceImage(
                id: 'ref_guide',
                filePath: '/tmp/sample_ref.jpg',
                width: 900,
                height: 1200,
                importedAt: DateTime.now(),
                title: 'Guide Test',
              ),
            );
        await tester.pumpAndSettle();

        // Compact by default: Lock + More visible, secondary tools collapsed
        expect(find.byKey(const Key('camera_guide_strip')), findsOneWidget);
        expect(find.byKey(const Key('camera_lock_button')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_guide_more_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_flip_guide_button')), findsNothing);
        expect(
          find.byKey(const Key('camera_match_ratio_button')),
          findsNothing,
        );

        // Unlocked: camera gesture detector yields to guide transform
        expect(
          find.byKey(const Key('camera_viewfinder_gestures')),
          findsNothing,
        );

        // Lock guide -> camera focus/zoom gesture detector becomes active
        await tester.tap(find.byKey(const Key('camera_lock_button')));
        await tester.pumpAndSettle();
        expect(
          capturedRef.read(cameraControllerProvider).overlayTransform.isLocked,
          isTrue,
        );
        expect(
          find.byKey(const Key('camera_viewfinder_gestures')),
          findsOneWidget,
        );

        // Expand guide actions -> Mirror, Match, Reset, Clear become visible
        await tester.tap(find.byKey(const Key('camera_guide_more_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('camera_flip_guide_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('camera_match_ratio_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_reset_button')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_remove_guide_pill_button')),
          findsOneWidget,
        );

        // Match Ref sets CameraAspectRatio.matchRef
        await tester.tap(find.byKey(const Key('camera_match_ratio_button')));
        await tester.pumpAndSettle();
        expect(
          capturedRef.read(cameraControllerProvider).aspectRatio,
          CameraAspectRatio.matchRef,
        );
      },
    );

    testWidgets(
      'Hold-to-peek-live hides GhostOverlayLayer, GhostOpacityDock omits redundant left eye toggle, and ModeBar switches 4 modes',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return MaterialApp(
                  theme: AppTheme.cameraDarkTheme,
                  home: const CameraScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        capturedRef
            .read(cameraControllerProvider.notifier)
            .setReferenceImage(
              ReferenceImage(
                id: 'ref_peek',
                filePath: '/tmp/sample_ref.jpg',
                width: 1080,
                height: 1920,
                importedAt: DateTime.now(),
                title: 'Peek Test',
              ),
            );
        await tester.pumpAndSettle();

        expect(find.byType(GhostOpacityDock), findsOneWidget);
        expect(
          find.byKey(const Key('camera_opacity_eye_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('camera_opacity_slider')), findsOneWidget);

        // Floating % pill hidden at rest
        expect(find.text('60%'), findsNothing);

        // Press & hold Peek Live button -> GhostOverlayLayer.isPeekingLive == true
        final peekGesture = await tester.startGesture(
          tester.getCenter(find.byKey(const Key('camera_peek_live_button'))),
        );
        await tester.pump();
        expect(
          tester
              .widget<GhostOverlayLayer>(find.byType(GhostOverlayLayer))
              .isPeekingLive,
          isTrue,
        );

        await peekGesture.up();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<GhostOverlayLayer>(find.byType(GhostOverlayLayer))
              .isPeekingLive,
          isFalse,
        );

        // Switch through Outline -> Split -> Off -> Ghost
        await tester.tap(find.byKey(const Key('camera_mode_outline')));
        await tester.pumpAndSettle();
        expect(
          capturedRef
              .read(cameraControllerProvider)
              .overlayTransform
              .displayMode,
          OverlayDisplayMode.outline,
        );

        await tester.tap(find.byKey(const Key('camera_mode_split')));
        await tester.pumpAndSettle();
        expect(
          capturedRef
              .read(cameraControllerProvider)
              .overlayTransform
              .displayMode,
          OverlayDisplayMode.split,
        );
        expect(
          find.byKey(const Key('camera_split_divider_handle')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('camera_mode_off')));
        await tester.pumpAndSettle();
        expect(find.byType(GhostOverlayLayer), findsNothing);

        await tester.tap(find.byKey(const Key('camera_mode_ghost')));
        await tester.pumpAndSettle();
        expect(find.byType(GhostOverlayLayer), findsOneWidget);
      },
    );

    testWidgets(
      'Left shutter slot shows Guide label and right gallery button previews recent saved recreation photo',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        final repo = _SeededCameraRecreationRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              referenceInboxRepositoryProvider.overrideWithValue(
                InMemoryReferenceInboxRepository(),
              ),
              recreationRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('camera_reference_slot_button')),
            matching: find.text('Guide'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('camera_last_take_button')),
            matching: find.byType(Image),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Renders camera controls and guide dock on compact 360x640 at 1.3x scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final fakeCamera = TestFakeCameraService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return MaterialApp(
                  theme: AppTheme.cameraDarkTheme,
                  home: const CameraScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        capturedRef
            .read(cameraControllerProvider.notifier)
            .setReferenceImage(
              ReferenceImage(
                id: 'ref_compact',
                filePath: '/tmp/sample_ref.jpg',
                width: 1080,
                height: 1920,
                importedAt: DateTime.now(),
                title: 'Compact Scale Portrait',
              ),
            );
        await tester.pumpAndSettle();

        expect(find.byType(GhostOpacityDock), findsOneWidget);
        expect(
          find.byKey(const Key('camera_opacity_eye_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('camera_peek_live_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_guide_strip')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InCameraReferenceTray Saved Queue surfaces shootable inbox photos',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final inboxRepo = InMemoryReferenceInboxRepository();
        final added = await inboxRepo.addImage('/tmp/shared_ref.jpg');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(TestFakeCameraService()),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
              referenceInboxRepositoryProvider.overrideWithValue(inboxRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const Scaffold(body: InCameraReferenceTray()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tray_tab_saved')));
        await tester.pumpAndSettle();

        expect(find.byKey(Key('tray_inbox_${added.id}')), findsOneWidget);
        expect(find.text('Shared photo'), findsOneWidget);
      },
    );
  });
}
