import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/device_gallery_service.dart';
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
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

import '../support/in_memory_inbox.dart';

// Valid 1x1 PNG bytes for gallery thumbnail widget testing.
final Uint8List _kTinyPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

class TestFakeDeviceGalleryService implements BaseDeviceGalleryService {
  TestFakeDeviceGalleryService({
    this.status = GalleryAccessStatus.granted,
    List<DeviceGalleryPhoto>? photos,
  }) : photos =
           photos ??
           <DeviceGalleryPhoto>[
             DeviceGalleryPhoto(
               id: 'gal_1',
               contentUri: 'content://media/external/images/media/1',
               thumbnailBytes: _kTinyPngBytes,
             ),
             DeviceGalleryPhoto(
               id: 'gal_2',
               contentUri: 'content://media/external/images/media/2',
               thumbnailBytes: _kTinyPngBytes,
             ),
           ];

  GalleryAccessStatus status;
  final List<DeviceGalleryPhoto> photos;

  @override
  Future<GalleryAccessStatus> checkPermission() async => status;

  @override
  Future<GalleryAccessStatus> requestPermission() async => status;

  @override
  Future<List<DeviceGalleryPhoto>> loadRecentPhotos({int limit = 48}) async {
    return status == GalleryAccessStatus.granted ||
            status == GalleryAccessStatus.limited
        ? photos.take(limit).toList()
        : const <DeviceGalleryPhoto>[];
  }

  @override
  Future<String?> resolvePhotoToFilePath(DeviceGalleryPhoto photo) async =>
      photo.filePath;
}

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

class _BlockingCaptureCameraService extends TestFakeCameraService {
  final Completer<XFile> _pendingCapture = Completer<XFile>();
  int captureCalls = 0;

  @override
  Future<XFile> takePicture() {
    captureCalls++;
    return _pendingCapture.future;
  }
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
      'Renders decluttered 4-button top bar, reorganized shutter deck (Gallery · Shutter · Flip), and hides CameraModeBar without reference',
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 4 decluttered top-bar controls
        expect(find.byKey(const Key('camera_back_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_ratio_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_flash_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_tools_button')), findsOneWidget);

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
          findsNothing,
        );
        expect(
          find.byKey(const Key('camera_last_take_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_shutter_button')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_switch_lens_button')),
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
      'Shows a processing hand-off between the shutter flash and review',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final captureService = _BlockingCaptureCameraService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(captureService),
              sampleReferenceServiceProvider.overrideWithValue(
                TestFakeSampleReferenceService(),
              ),
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('camera_shutter_button')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('camera_shutter_button')));
        await tester.pump(const Duration(milliseconds: 130));

        // A second shutter tap during the hand-off must not capture again.
        expect(captureService.captureCalls, 1);
        expect(
          find.byKey(const Key('camera_processing_overlay')),
          findsOneWidget,
        );
        expect(find.text('Processing shot…'), findsOneWidget);
      },
    );

    testWidgets(
      'In-Camera Reference Tray shows inline Photos gallery preview with equal sheet height across tabs and loads reference without leaving Camera',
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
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

        await tester.tap(find.byKey(const Key('camera_add_reference_pill')));
        await tester.pumpAndSettle();

        expect(find.byType(InCameraReferenceTray), findsOneWidget);
        expect(find.byKey(const Key('tray_tab_photos')), findsOneWidget);
        expect(find.byKey(const Key('tray_tab_saved')), findsOneWidget);

        // Photos tab opens directly to 3-column gallery preview
        expect(
          find.byKey(const Key('tray_pick_from_photos_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('tray_gallery_gal_1')), findsOneWidget);
        expect(find.byKey(const Key('tray_gallery_gal_2')), findsOneWidget);

        final photosHeight = tester
            .getSize(find.byType(InCameraReferenceTray))
            .height;

        await tester.tap(find.byKey(const Key('tray_tab_saved')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('tray_saved_demo_floral_portrait')),
          findsOneWidget,
        );

        final savedHeight = tester
            .getSize(find.byType(InCameraReferenceTray))
            .height;
        expect(savedHeight, photosHeight);

        await tester.tap(
          find.byKey(const Key('tray_saved_demo_floral_portrait')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(InCameraReferenceTray), findsNothing);
        expect(capturedRef.read(cameraControllerProvider).hasReference, isTrue);
        expect(
          capturedRef.read(cameraControllerProvider).referenceImage?.id,
          'demo_floral_portrait',
        );
        expect(find.byType(CameraModeBar), findsOneWidget);
        expect(
          find.byKey(const Key('camera_reference_slot_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Sleek top-left guide pill uses icon-only lock and expands Swap, Mirror, Match frame, Reset, Clear inside popover',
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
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

        // Compact by default: thumb + icon-only lock + more visible, zero text bloat
        expect(find.byKey(const Key('camera_guide_strip')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_reference_slot_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_lock_button')), findsOneWidget);
        expect(find.text('Lock'), findsNothing);
        expect(find.text('Locked'), findsNothing);
        expect(
          find.byKey(const Key('camera_guide_more_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('camera_guide_popover')), findsNothing);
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

        // Expand popover actions -> Swap guide, Mirror, Match frame, Reset, Clear
        await tester.tap(find.byKey(const Key('camera_guide_more_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_guide_popover')), findsOneWidget);
        expect(
          find.byKey(const Key('camera_swap_guide_button')),
          findsOneWidget,
        );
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

        // Match frame sets CameraAspectRatio.matchRef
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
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
      'Left shutter gallery button previews recent saved recreation photo and right flip button switches camera',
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final galleryCenter = tester.getCenter(
          find.byKey(const Key('camera_last_take_button')),
        );
        final shutterCenter = tester.getCenter(
          find.byKey(const Key('camera_shutter_button')),
        );
        final flipCenter = tester.getCenter(
          find.byKey(const Key('camera_switch_lens_button')),
        );

        expect(galleryCenter.dx, lessThan(shutterCenter.dx));
        expect(flipCenter.dx, greaterThan(shutterCenter.dx));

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
      'Renders camera controls, guide popover, and reference tray on compact 360x640 at 1.3x scale without overflow',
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(
                  status: GalleryAccessStatus.denied,
                ),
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

        await tester.tap(find.byKey(const Key('camera_guide_more_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_guide_popover')), findsOneWidget);

        await tester.tap(find.byKey(const Key('camera_swap_guide_button')));
        await tester.pumpAndSettle();
        expect(find.byType(InCameraReferenceTray), findsOneWidget);
        expect(
          find.byKey(const Key('tray_grant_gallery_access_button')),
          findsOneWidget,
        );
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
              deviceGalleryServiceProvider.overrideWithValue(
                TestFakeDeviceGalleryService(),
              ),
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
