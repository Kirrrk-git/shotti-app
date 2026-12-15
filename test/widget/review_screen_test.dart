import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/framed_reference_view.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/features/camera/data/media_saver_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/review_screen.dart';
import 'package:shotti_app/features/review/presentation/widgets/photo_filter_strip.dart';

class TestFakeMediaSaverService implements BaseMediaSaverService {
  bool saveCalled = false;
  bool shareCalled = false;
  bool comparisonCalled = false;
  bool renderFilteredCalled = false;
  String? lastSavedPath;
  PhotoFilterPreset? lastRenderedFilter;
  double? lastRenderedIntensity;
  ReferenceFramingSpec? lastComparisonFraming;

  @override
  Future<bool> saveToGallery(String filePath) async {
    saveCalled = true;
    lastSavedPath = filePath;
    return true;
  }

  @override
  Future<void> shareImage(String filePath, {String? text}) async {
    shareCalled = true;
  }

  @override
  Future<String> renderFilteredCopy({
    required String sourcePath,
    required PhotoFilterPreset preset,
    required double intensity,
  }) async {
    renderFilteredCalled = true;
    lastRenderedFilter = preset;
    lastRenderedIntensity = intensity;
    return '/tmp/filtered_${preset.id}.png';
  }

  @override
  Future<String> createComparisonImage({
    required String referencePath,
    required String capturedPath,
    required ReferenceFramingSpec referenceFraming,
  }) async {
    comparisonCalled = true;
    lastComparisonFraming = referenceFraming;
    return '/tmp/comparison_export.png';
  }
}

class TestFakeRecreationRepository implements RecreationRepository {
  final List<RecreationPair> items = [];

  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 20}) async {
    return List.from(items);
  }

  @override
  Future<RecreationPair?> getRecreationById(String id) async {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<void> saveRecreation(RecreationPair pair) async {
    items.insert(0, pair);
  }

  @override
  Future<void> deleteRecreation(String id) async {
    items.removeWhere((item) => item.id == id);
  }

  @override
  Future<int> getRecreationCount() async => items.length;
}

void main() {
  group('ReviewScreen Widget Tests', () {
    testWidgets(
      'Defaults to Split Wipe with compact switcher, collapsed Tone drawer, Retake, and Save Pair',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
            recreationRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(cameraControllerProvider.notifier)
            .updateStateForTesting(
              CameraState(
                referenceImage: ReferenceImage(
                  id: 'ref_1',
                  filePath: '/tmp/ref.jpg',
                  width: 1080,
                  height: 1920,
                  importedAt: DateTime.now(),
                ),
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/test_capture.jpg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('review_mode_split')), findsOneWidget);
        expect(
          find.byKey(const Key('review_mode_side_by_side')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('review_mode_photo')), findsOneWidget);
        expect(find.text('Drag slider to compare framing'), findsNothing);

        // Tone drawer starts collapsed and bottom dock shows calm Retake / Save / Tone
        expect(find.byType(PhotoFilterStrip), findsNothing);
        expect(
          find.byKey(const Key('review_tone_toggle_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('review_retake_button')), findsOneWidget);
        expect(find.byKey(const Key('review_save_button')), findsOneWidget);
        expect(
          find.byKey(const Key('review_more_actions_button')),
          findsOneWidget,
        );
        expect(find.text('Save Pair'), findsOneWidget);

        // More actions sheet exposes Export Diptych & Share Photo without cluttering canvas
        await tester.tap(find.byKey(const Key('review_more_actions_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('review_export_diptych_button')),
          findsOneWidget,
        );
        expect(find.text('Export Diptych'), findsOneWidget);
        expect(find.text('Share Photo'), findsOneWidget);

        Navigator.of(
          tester.element(find.byKey(const Key('review_export_diptych_button'))),
        ).pop();
        await tester.pumpAndSettle();

        // Switch between Side and Photo modes
        await tester.tap(find.byKey(const Key('review_mode_side_by_side')));
        await tester.pumpAndSettle();
        expect(find.text('Reference'), findsOneWidget);
        expect(find.text('Recreation'), findsOneWidget);

        await tester.tap(find.byKey(const Key('review_mode_photo')));
        await tester.pumpAndSettle();
        expect(find.text('VIEW REF'), findsOneWidget);
      },
    );

    testWidgets(
      'Save Pair saves raw image directly and reveals post-save continuation strip',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
            recreationRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(cameraControllerProvider.notifier)
            .updateStateForTesting(
              CameraState(
                referenceImage: ReferenceImage(
                  id: 'ref_save',
                  filePath: '/tmp/ref.jpg',
                  width: 1080,
                  height: 1920,
                  importedAt: DateTime.now(),
                ),
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/test_capture.jpg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('review_save_button')));
        await tester.pumpAndSettle();

        expect(fakeMediaSaver.renderFilteredCalled, isFalse);
        expect(fakeMediaSaver.saveCalled, isTrue);
        expect(fakeMediaSaver.lastSavedPath, '/tmp/test_capture.jpg');

        expect(
          find.byKey(const Key('review_post_save_actions')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('review_shoot_another_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('review_done_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('review_more_actions_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('review_post_save_export_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('review_share_to_circle_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Expanding Tone drawer reveals filter strip and renders filtered copy on save',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
              recreationRepositoryProvider.overrideWithValue(
                TestFakeRecreationRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/test_capture.jpg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PhotoFilterStrip), findsNothing);
        await tester.tap(find.byKey(const Key('review_tone_toggle_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PhotoFilterStrip), findsOneWidget);

        await tester.tap(find.byKey(const Key('filter_swatch_warm_film')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('review_filter_intensity_slider')),
          findsOneWidget,
        );
        expect(find.text('100%'), findsOneWidget);

        await tester.drag(
          find.byKey(const Key('review_filter_intensity_slider')),
          const Offset(30, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('100%'), findsNothing);

        await tester.tap(find.byKey(const Key('review_save_button')));
        await tester.pumpAndSettle();

        expect(fakeMediaSaver.renderFilteredCalled, isTrue);
        expect(fakeMediaSaver.lastRenderedFilter, PhotoFilterPreset.warmFilm);
        expect(fakeMediaSaver.lastRenderedIntensity, greaterThan(0.4));
        expect(fakeMediaSaver.lastRenderedIntensity, lessThan(0.9));
        expect(fakeMediaSaver.saveCalled, isTrue);
        expect(fakeMediaSaver.lastSavedPath, '/tmp/filtered_warm_film.png');
      },
    );

    testWidgets(
      'Renders ReviewScreen with Tone drawer open and post-save strip at 360x640 and 1.3x text scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
            recreationRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(cameraControllerProvider.notifier)
            .updateStateForTesting(
              CameraState(
                referenceImage: ReferenceImage(
                  id: 'ref_compact',
                  filePath: '/tmp/ref.jpg',
                  width: 1080,
                  height: 1920,
                  importedAt: DateTime.now(),
                ),
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/test_capture.jpg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('review_tone_toggle_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('filter_swatch_kindred_glow')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('review_filter_intensity_slider')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('review_save_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('review_post_save_actions')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Retake with isUnsavedCapture=false preserves saved file and darkroom Save button resolves white fill',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final tmpDir = Directory.systemTemp.createTempSync(
          'shotti_review_test_',
        );
        addTearDown(() => tmpDir.deleteSync(recursive: true));
        final savedFile = File('${tmpDir.path}/saved_pair.jpg')
          ..writeAsBytesSync(const [1, 2, 3, 4]);

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
              recreationRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: ReviewScreen(
                capturedImagePath: savedFile.path,
                isUnsavedCapture: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final saveFilled = tester.widget<FilledButton>(
          find.descendant(
            of: find.byKey(const Key('review_save_button')),
            matching: find.byType(FilledButton),
          ),
        );
        expect(saveFilled.style?.backgroundColor?.resolve({}), Colors.white);

        await tester.tap(find.byKey(const Key('review_retake_button')));
        await tester.pumpAndSettle();
        expect(savedFile.existsSync(), isTrue);
      },
    );

    testWidgets(
      'Solo photo review hides comparison switcher and removes solo attach clutter',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
              recreationRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/solo_capture.jpg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('review_mode_split')), findsNothing);
        expect(find.byKey(const Key('review_mode_side_by_side')), findsNothing);
        expect(find.byKey(const Key('review_mode_photo')), findsNothing);
        expect(
          find.byKey(const Key('review_attach_reference_button')),
          findsNothing,
        );
        expect(find.text('Save Photo'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Shot stage keeps shot aspect ratio and frames reference from viewfinder transform',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
            recreationRepositoryProvider.overrideWithValue(
              TestFakeRecreationRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        const transform = OverlayTransform(
          opacity: 0.3,
          scale: 1.4,
          normalizedOffset: Offset(0.2, -0.15),
          isFlippedHorizontally: true,
          displayMode: OverlayDisplayMode.split,
        );
        container
            .read(cameraControllerProvider.notifier)
            .updateStateForTesting(
              CameraState(
                referenceImage: ReferenceImage(
                  id: 'ref_framed',
                  filePath: '/tmp/ref_framed.jpg',
                  width: 1080,
                  height: 1920,
                  importedAt: DateTime.now(),
                ),
                aspectRatio: CameraAspectRatio.full,
                overlayTransform: transform,
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/missing_capture.jpg',
                capturedFrameAspectRatio: 0.8,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('review_mode_photo')));
        await tester.pumpAndSettle();

        final stageFinder = find.byKey(const Key('review_shot_stage'));
        final stageSize = tester.getSize(stageFinder);
        expect(stageSize.aspectRatio, closeTo(0.8, 0.01));

        await tester.tap(find.byType(StackedPrintSwapThumb));
        await tester.pumpAndSettle();

        final refFinder = find.byKey(const Key('review_shot_reference'));
        expect(refFinder, findsOneWidget);
        final framed = tester.widget<FramedReferenceView>(refFinder);
        expect(framed.imagePath, '/tmp/ref_framed.jpg');
        expect(framed.referenceAspectRatio, closeTo(1080 / 1920, 0.001));
        expect(
          framed.framing,
          const ReferenceFramingSpec(
            scale: 1.4,
            normalizedOffset: Offset(0.2, -0.15),
            isFlippedHorizontally: true,
            coverFill: false,
          ),
        );

        final refSize = tester.getSize(refFinder);
        expect(refSize.aspectRatio, closeTo(0.8, 0.01));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Side preview and comparison export use shot-framed reference and persist framing',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final fakeRepo = TestFakeRecreationRepository();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
            recreationRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        const transform = OverlayTransform(
          opacity: 0.45,
          scale: 1.25,
          normalizedOffset: Offset(-0.1, 0.08),
          isFlippedHorizontally: true,
          displayMode: OverlayDisplayMode.outline,
        );
        container
            .read(cameraControllerProvider.notifier)
            .updateStateForTesting(
              CameraState(
                referenceImage: ReferenceImage(
                  id: 'ref_side',
                  filePath: '/tmp/ref_side.jpg',
                  width: 1080,
                  height: 1920,
                  importedAt: DateTime.now(),
                ),
                aspectRatio: CameraAspectRatio.matchRef,
                overlayTransform: transform,
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const ReviewScreen(
                capturedImagePath: '/tmp/missing_capture.jpg',
                capturedFrameAspectRatio: 0.75,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('review_mode_side_by_side')));
        await tester.pumpAndSettle();

        final sideRefFinder = find.byKey(const Key('review_side_reference'));
        expect(sideRefFinder, findsOneWidget);
        final sideRef = tester.widget<FramedReferenceView>(sideRefFinder);
        expect(
          sideRef.framing,
          const ReferenceFramingSpec(
            scale: 1.25,
            normalizedOffset: Offset(-0.1, 0.08),
            isFlippedHorizontally: true,
            coverFill: true,
          ),
        );
        expect(tester.getSize(sideRefFinder).aspectRatio, closeTo(0.75, 0.02));

        await tester.tap(find.byKey(const Key('review_save_button')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('review_save_side_by_side_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('review_confirm_save_button')));
        await tester.pumpAndSettle();

        expect(fakeMediaSaver.comparisonCalled, isTrue);
        expect(
          fakeMediaSaver.lastComparisonFraming,
          const ReferenceFramingSpec(
            scale: 1.25,
            normalizedOffset: Offset(-0.1, 0.08),
            isFlippedHorizontally: true,
            coverFill: true,
          ),
        );
        expect(fakeRepo.items, hasLength(1));
        expect(
          fakeRepo.items.first.overlayDisplayMode,
          OverlayDisplayMode.outline,
        );
        expect(fakeRepo.items.first.referenceCoverFill, isTrue);
        expect(fakeRepo.items.first.overlayOpacity, 0.45);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
