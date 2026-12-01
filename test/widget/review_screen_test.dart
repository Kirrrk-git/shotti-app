import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/camera/data/media_saver_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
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
  }) async {
    comparisonCalled = true;
    return '/tmp/comparison_export.png';
  }
}

void main() {
  group('ReviewScreen Widget Tests', () {
    testWidgets(
      'Renders Split Wipe, Side by Side, filter strip, Retake button, and Save button',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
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

        expect(find.text('Review Capture'), findsOneWidget);
        expect(find.widgetWithText(Tab, 'Split Wipe'), findsOneWidget);
        expect(find.text('Side by Side'), findsOneWidget);
        expect(find.widgetWithText(Tab, 'Recreation'), findsOneWidget);
        expect(find.widgetWithText(Tab, 'Reference'), findsOneWidget);

        expect(find.byType(PhotoFilterStrip), findsOneWidget);
        expect(find.text('Original'), findsOneWidget);
        expect(find.text('Warm Film'), findsOneWidget);

        expect(find.text('Retake'), findsOneWidget);
        expect(find.text('Save to photos'), findsOneWidget);
      },
    );

    testWidgets(
      'Save button saves raw image directly when Original filter is active',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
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

        await tester.tap(find.text('Save to photos'));
        await tester.pumpAndSettle();

        expect(fakeMediaSaver.renderFilteredCalled, isFalse);
        expect(fakeMediaSaver.saveCalled, isTrue);
        expect(fakeMediaSaver.lastSavedPath, '/tmp/test_capture.jpg');
        expect(find.text('Saved to photos'), findsOneWidget);
      },
    );

    testWidgets(
      'Selecting a filter reveals strength slider and renders filtered copy on save',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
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

        expect(
          find.byKey(const Key('review_filter_intensity_slider')),
          findsNothing,
        );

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

        await tester.tap(find.text('Save to photos'));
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
      'Displays Export comparison and Split Wipe slider when reference was present',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeMediaSaver = TestFakeMediaSaverService();
        final container = ProviderContainer(
          overrides: [
            mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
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

        expect(find.text('Export side-by-side comparison'), findsOneWidget);

        await tester.tap(find.widgetWithText(Tab, 'Split Wipe'));
        await tester.pumpAndSettle();
        expect(find.text('Drag slider to compare framing'), findsOneWidget);
      },
    );

    testWidgets(
      'Renders ReviewScreen with active filter at compact 360px width and 1.3x text scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final fakeMediaSaver = TestFakeMediaSaverService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaSaverServiceProvider.overrideWithValue(fakeMediaSaver),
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

        await tester.tap(find.byKey(const Key('filter_swatch_kindred_glow')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('review_filter_intensity_slider')),
          findsOneWidget,
        );
      },
    );
  });
}
