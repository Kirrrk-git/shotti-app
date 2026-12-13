import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/inbox/data/link_preview_service.dart';
import 'package:shotti_app/features/inbox/data/share_intent_source.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

import '../support/in_memory_inbox.dart';

class _FakeCameraService implements BaseCameraService {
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

class _EmptyRecreationRepository implements RecreationRepository {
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

class _FakeShareSource implements ShareIntentSource {
  _FakeShareSource({this.initial});

  final SharedPayload? initial;
  final List<String> openedUrls = [];
  final StreamController<SharedPayload> controller =
      StreamController<SharedPayload>.broadcast();

  @override
  Future<SharedPayload?> getInitialShare() async => initial;

  @override
  Stream<SharedPayload> get shares => controller.stream;

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return true;
  }
}

class _StubLinkPreviewService implements LinkPreviewService {
  const _StubLinkPreviewService(this.result);

  final LinkPreviewResult result;

  @override
  Future<LinkPreviewResult> fetchPreview(Uri url) async => result;
}

Widget _buildApp(
  _FakeShareSource source, {
  LinkPreviewService previewService = const NoopLinkPreviewService(),
}) {
  return ProviderScope(
    overrides: [
      cameraServiceProvider.overrideWithValue(_FakeCameraService()),
      recreationRepositoryProvider.overrideWithValue(
        _EmptyRecreationRepository(),
      ),
      referenceInboxRepositoryProvider.overrideWithValue(
        InMemoryReferenceInboxRepository(),
      ),
      shareIntentSourceProvider.overrideWithValue(source),
      linkPreviewServiceProvider.overrideWithValue(previewService),
    ],
    child: const ShottiApp(),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  });

  testWidgets(
    'URL share stages import sheet without auto-saving, and Save as Link opens post on tap',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const sharedUrl = 'https://www.tiktok.com/@a/video/123';
      final source = _FakeShareSource(
        initial: const SharedPayload(text: 'wow $sharedUrl'),
      );
      addTearDown(source.controller.close);

      await tester.pumpWidget(_buildApp(source));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('added_to_shotti_title')), findsOneWidget);
      expect(find.text('Import from TikTok'), findsOneWidget);
      expect(find.byKey(const Key('intake_save_as_link')), findsOneWidget);

      await tester.tap(find.byKey(const Key('intake_save_as_link')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('added_to_shotti_title')), findsNothing);
      expect(find.byKey(const Key('studio_inbox_m0')), findsOneWidget);

      await tester.tap(find.byKey(const Key('studio_inbox_m0')));
      await tester.pumpAndSettle();

      expect(source.openedUrls, [sharedUrl]);
    },
  );

  testWidgets(
    'Save as Photo stores fetched public image as a real photo card',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final tempDir = Directory.systemTemp.createTempSync('shotti_w_test_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      // Valid 1x1 transparent PNG bytes so Image.file decodes cleanly.
      final previewFile = File('${tempDir.path}/preview.png');
      previewFile.writeAsBytesSync(const [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0A,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x00,
        0x01,
        0x00,
        0x00,
        0x05,
        0x00,
        0x01,
        0x0D,
        0x0A,
        0x2D,
        0xB4,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);

      const sharedUrl = 'https://www.tiktok.com/@creator/video/999';
      final source = _FakeShareSource(
        initial: const SharedPayload(text: sharedUrl),
      );
      addTearDown(source.controller.close);

      await tester.pumpWidget(
        _buildApp(
          source,
          previewService: _StubLinkPreviewService(
            LinkPreviewResult(
              state: InboxPreviewState.previewAvailable,
              imagePaths: [previewFile.path],
              title: 'Sunset rooftop pose',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('intake_save_as_photo')), findsOneWidget);
      await tester.tap(find.byKey(const Key('intake_save_as_photo')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('added_to_shotti_title')), findsNothing);
      expect(find.byKey(const Key('studio_inbox_m0')), findsOneWidget);
      // Saved as a real photo, so external link icon is not shown.
      expect(find.byIcon(Icons.link_rounded), findsNothing);
    },
  );

  testWidgets('long-pressing Ready to Shoot card selects and deletes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    const sharedUrl = 'https://www.tiktok.com/@creator/video/555';
    final source = _FakeShareSource(
      initial: const SharedPayload(text: sharedUrl),
    );
    addTearDown(source.controller.close);

    await tester.pumpWidget(_buildApp(source));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('intake_save_as_link')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('studio_inbox_m0')), findsOneWidget);

    await tester.longPress(find.byKey(const Key('studio_inbox_m0')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      find.byKey(const Key('studio_delete_selected_button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('studio_delete_selected_button')));
    await tester.pumpAndSettle();

    expect(find.text('Delete 1 item?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('studio_inbox_m0')), findsNothing);
  });

  testWidgets('share received while running shows the sheet once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final source = _FakeShareSource();
    addTearDown(source.controller.close);

    await tester.pumpWidget(_buildApp(source));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('added_to_shotti_title')), findsNothing);

    source.controller.add(
      const SharedPayload(text: 'https://example.com/inspo'),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('added_to_shotti_title')), findsOneWidget);
    expect(find.text('Import from Web'), findsOneWidget);
  });
}
