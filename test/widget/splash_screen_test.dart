import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

import '../support/in_memory_inbox.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';
import 'package:shotti_app/features/studio/presentation/studio_screen.dart';

class _SplashEmptyRecreationRepository implements RecreationRepository {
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

class _SplashFakeCameraService implements BaseCameraService {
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

void main() {
  setUp(() {
    AppBootstrap.resetSessionForTesting();
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  group('SplashScreen Widget Tests', () {
    testWidgets(
      'First launch shows SplashScreen with tap-to-skip gesture revealing OnboardingScreen immediately',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              referenceInboxRepositoryProvider.overrideWithValue(
                InMemoryReferenceInboxRepository(),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _SplashEmptyRecreationRepository(),
              ),
            ],
            child: const ShottiApp(),
          ),
        );
        await tester.pump();

        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.byKey(const Key('splash_tap_to_skip')), findsOneWidget);

        await tester.tap(find.byKey(const Key('splash_tap_to_skip')));
        await tester.pumpAndSettle();

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(OnboardingScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Respects reduceMotion by holding static brand poster cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const ProviderScope(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: MaterialApp(home: SplashScreen()),
            ),
          ),
        );

        expect(find.byType(ShottiMascot), findsNothing);
        expect(find.bySemanticsLabel('Shotti'), findsAtLeastNWidgets(1));

        await tester.pump(const Duration(milliseconds: 700));
      },
    );

    testWidgets(
      'Returning launch plays splash intro on cold start and reveals StudioScreen',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              referenceInboxRepositoryProvider.overrideWithValue(
                InMemoryReferenceInboxRepository(),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _SplashEmptyRecreationRepository(),
              ),
            ],
            child: const ShottiApp(),
          ),
        );
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 2450));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(StudioScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Routes returning users with launch_directly_to_camera=true to CameraScreen after splash',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_completed_onboarding': true,
          'launch_directly_to_camera': true,
        });
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cameraServiceProvider.overrideWithValue(
                _SplashFakeCameraService(),
              ),
              referenceInboxRepositoryProvider.overrideWithValue(
                InMemoryReferenceInboxRepository(),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _SplashEmptyRecreationRepository(),
              ),
            ],
            child: const ShottiApp(),
          ),
        );

        expect(find.byType(SplashScreen), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 2450));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(CameraScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Never replays SplashScreen on app pause/resume or widget tree rebuild in same session',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Widget buildApp() => ProviderScope(
          overrides: [
            referenceInboxRepositoryProvider.overrideWithValue(
              InMemoryReferenceInboxRepository(),
            ),
            recreationRepositoryProvider.overrideWithValue(
              _SplashEmptyRecreationRepository(),
            ),
          ],
          child: const ShottiApp(),
        );

        await tester.pumpWidget(buildApp());
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 2450));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(StudioScreen), findsOneWidget);

        // Simulate app switching to background and returning
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(StudioScreen), findsOneWidget);

        // Simulate Activity / widget rebuild in the same process session
        await tester.pumpWidget(buildApp());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(StudioScreen), findsOneWidget);
      },
    );
  });
}
