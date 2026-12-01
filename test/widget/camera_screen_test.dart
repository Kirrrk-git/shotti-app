import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/level_sensor_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/horizon_level_overlay.dart';
import 'package:shotti_app/features/camera/presentation/widgets/orbital_mode_dial.dart';
import 'package:shotti_app/features/camera/presentation/widgets/shutter_button.dart';
import 'package:shotti_app/features/camera/presentation/widgets/viewfinder_grid_overlay.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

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

class TestFakeLevelSensorService implements BaseLevelSensorService {
  final StreamController<double> _controller =
      StreamController<double>.broadcast();

  @override
  Stream<double> get rollAngleStream => _controller.stream;

  @override
  void dispose() => _controller.close();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CameraScreen Widget Tests', () {
    testWidgets(
      'Renders left-side Filters & Tools icons, Ghost/Outline OrbitalModeDial, plain Shutter, and collapsed drawers by default',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        final fakeSensor = TestFakeLevelSensorService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              levelSensorServiceProvider.overrideWithValue(fakeSensor),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const CameraScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
        expect(find.byIcon(Icons.flash_off_rounded), findsOneWidget);
        expect(
          find.byKey(const Key('camera_filter_toggle_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('camera_tools_toggle_button')),
          findsOneWidget,
        );

        expect(find.byType(OrbitalModeDial), findsOneWidget);
        expect(find.byKey(const Key('camera_dial_ghost')), findsOneWidget);
        expect(find.byKey(const Key('camera_dial_outline')), findsOneWidget);

        expect(find.byKey(const Key('camera_filter_warm_film')), findsNothing);
        expect(find.byKey(const Key('camera_grid_button')), findsNothing);

        // Plain shutter contains no embedded icon
        expect(
          find.descendant(
            of: find.byType(ShutterButton),
            matching: find.byType(Icon),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Left Filters & Tools icons toggle compact horizontal drawers cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        final fakeSensor = TestFakeLevelSensorService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              levelSensorServiceProvider.overrideWithValue(fakeSensor),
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

        // Tap left Filters icon
        await tester.tap(find.byKey(const Key('camera_filter_toggle_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('camera_filter_warm_film')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('camera_filter_warm_film')));
        await tester.pumpAndSettle();
        expect(
          capturedRef.read(cameraControllerProvider).selectedFilter,
          PhotoFilterPreset.warmFilm,
        );

        // Tap left Tools icon -> swaps straight to Tools bar
        await tester.tap(find.byKey(const Key('camera_tools_toggle_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_filter_warm_film')), findsNothing);
        expect(find.byKey(const Key('camera_grid_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('camera_grid_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ViewfinderGridOverlay), findsOneWidget);

        // Tap Tools again -> closes drawer cleanly
        await tester.tap(find.byKey(const Key('camera_tools_toggle_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_grid_button')), findsNothing);
      },
    );

    testWidgets(
      'OrbitalModeDial drags and taps smoothly between Ghost and Outline modes',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeCamera = TestFakeCameraService();
        final fakeSensor = TestFakeLevelSensorService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              levelSensorServiceProvider.overrideWithValue(fakeSensor),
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

        expect(
          capturedRef
              .read(cameraControllerProvider)
              .overlayTransform
              .displayMode,
          OverlayDisplayMode.ghost,
        );

        // Drag dial left -> Outline
        await tester.drag(
          find.byKey(const Key('camera_mode_dial')),
          const Offset(-80, 0),
        );
        await tester.pumpAndSettle();
        expect(
          capturedRef
              .read(cameraControllerProvider)
              .overlayTransform
              .displayMode,
          OverlayDisplayMode.outline,
        );

        // Tap Ghost -> back to Ghost
        await tester.tap(find.byKey(const Key('camera_dial_ghost')));
        await tester.pumpAndSettle();
        expect(
          capturedRef
              .read(cameraControllerProvider)
              .overlayTransform
              .displayMode,
          OverlayDisplayMode.ghost,
        );
      },
    );

    testWidgets('Hides horizon level overlay while camera is still loading', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeCamera = TestFakeCameraService();
      final fakeSensor = TestFakeLevelSensorService();
      final container = ProviderContainer(
        overrides: [
          cameraServiceProvider.overrideWithValue(fakeCamera),
          levelSensorServiceProvider.overrideWithValue(fakeSensor),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.cameraDarkTheme,
            home: const CameraScreen(),
          ),
        ),
      );
      await tester.pump();

      container
          .read(cameraControllerProvider.notifier)
          .updateStateForTesting(
            container
                .read(cameraControllerProvider)
                .copyWith(
                  isLoading: true,
                  isInitialized: false,
                  isLevelerEnabled: true,
                ),
          );
      await tester.pump();

      expect(find.text('Starting camera...'), findsOneWidget);
      expect(find.byType(HorizonLevelOverlay), findsNothing);
    });

    testWidgets(
      'Renders horizontal opacity slider and guide tools on compact 360x640 at 1.3x scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final fakeCamera = TestFakeCameraService();
        final fakeSensor = TestFakeLevelSensorService();
        late WidgetRef capturedRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(fakeCamera),
              levelSensorServiceProvider.overrideWithValue(fakeSensor),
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
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('camera_remove_guide_pill_button')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('camera_tools_toggle_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_lock_button')), findsOneWidget);
        expect(find.byKey(const Key('camera_peek_button')), findsNothing);
      },
    );
  });
}
