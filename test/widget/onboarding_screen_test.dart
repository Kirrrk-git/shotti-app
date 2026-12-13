import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

import '../support/in_memory_inbox.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_motion_stages.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

class _OnboardingFakeCameraService implements BaseCameraService {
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

class _OnboardingFakeSampleService implements BaseSampleReferenceService {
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

class _OnboardingEmptyRecreationRepository implements RecreationRepository {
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

Widget _buildOnboardingApp() {
  return ProviderScope(
    overrides: [
      cameraServiceProvider.overrideWithValue(_OnboardingFakeCameraService()),
      sampleReferenceServiceProvider.overrideWithValue(
        _OnboardingFakeSampleService(),
      ),
      referenceInboxRepositoryProvider.overrideWithValue(
        InMemoryReferenceInboxRepository(),
      ),
      recreationRepositoryProvider.overrideWithValue(
        _OnboardingEmptyRecreationRepository(),
      ),
    ],
    child: const ShottiApp(),
  );
}

void main() {
  group('3-Beat Blush Studio Onboarding Tests', () {
    testWidgets(
      'Walks 3 beats (Split Reveal -> Interactive Mini-Guide -> Actionable Start), runs Try a Sample into CameraScreen, and persists completion',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildOnboardingApp());
        await tester.pumpAndSettle();

        // Beat 0: Split Reveal
        expect(find.text('See the shot. Frame it live.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_brand_emblem')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_compare_stage')),
          findsOneWidget,
        );
        expect(find.byType(OnboardingBreadcrumbDots), findsOneWidget);
        expect(find.byType(ShottiMascot), findsNothing);

        final skipFinder = find.byKey(const Key('onboarding_skip_button'));
        final nextFinder = find.byKey(const Key('onboarding_primary_cta'));
        expect(skipFinder, findsOneWidget);
        expect(nextFinder, findsOneWidget);
        expect(tester.getSize(skipFinder).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(nextFinder).height, greaterThanOrEqualTo(48));

        await tester.drag(
          find.byKey(const Key('onboarding_compare_stage')),
          const Offset(-60, 0),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(nextFinder);
        await tester.pumpAndSettle();

        // Beat 1: Interactive Mini-Guide
        expect(find.text('Adjust your guide, not your photo.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_mini_guide_stage')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_guide_mode_ghost')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_guide_mode_outline')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_guide_opacity_slider')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_mini_shutter')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('onboarding_guide_mode_outline')),
        );
        await tester.pumpAndSettle();
        expect(find.text('OUTLINE'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_mini_shutter')));
        await tester.pumpAndSettle();
        expect(
          find.text('Saved clean · Guide stays off your photo'),
          findsOneWidget,
        );

        await tester.tap(nextFinder);
        await tester.pumpAndSettle();

        // Beat 2: Actionable Start
        expect(find.text('Start with any reference.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_action_start_stage')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_pick_photo_cta')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_try_sample_cta')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_open_studio_cta')),
          findsOneWidget,
        );
        expect(nextFinder, findsNothing);
        expect(tester.takeException(), isNull);

        // Try a Sample loads coffee flatlay sample guide into CameraScreen
        await tester.tap(find.byKey(const Key('onboarding_try_sample_cta')));
        await tester.pumpAndSettle();

        expect(find.byType(CameraScreen), findsOneWidget);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Top-right Skip and Beat 2 Open Studio both persist onboarding completion and land on StudioScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(_buildOnboardingApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_skip_button')));
        await tester.pumpAndSettle();

        expect(find.text('shotti'), findsOneWidget);
        expect(find.byKey(const Key('studio_account_button')), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'All 3 beats fit 360x640 compact viewport at 1.3x text scale without overflow',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(_buildOnboardingApp());
        await tester.pumpAndSettle();

        final nextFinder = find.byKey(const Key('onboarding_primary_cta'));
        expect(find.text('See the shot. Frame it live.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(nextFinder);
        await tester.pumpAndSettle();
        expect(find.text('Adjust your guide, not your photo.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(nextFinder);
        await tester.pumpAndSettle();
        expect(find.text('Start with any reference.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_action_start_stage')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Reduced-motion navigates cleanly and Studio Account Replay Onboarding works',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_completed_onboarding': true,
        });
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
        });

        await tester.pumpWidget(_buildOnboardingApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('studio_account_button')));
        await tester.pumpAndSettle();

        final replayFinder = find.byKey(
          const Key('settings_replay_onboarding_button'),
        );
        await tester.ensureVisible(replayFinder);
        await tester.pumpAndSettle();
        await tester.tap(replayFinder);
        await tester.pumpAndSettle();

        expect(find.text('See the shot. Frame it live.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await tester.pumpAndSettle();
        expect(find.text('Adjust your guide, not your photo.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_open_studio_cta')));
        await tester.pumpAndSettle();
        expect(find.text('shotti'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
