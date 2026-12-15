import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

void main() {
  group('GhostOverlayLayer Outline & Edges Tests', () {
    final testReference = ReferenceImage(
      id: 'test_ref_1',
      filePath: '/tmp/test_ref.jpg',
      width: 1080,
      height: 1920,
      importedAt: DateTime.now(),
    );

    final testPose = PoseFrame(
      landmarks: {
        LandmarkType.nose: const PoseLandmark(
          type: LandmarkType.nose,
          x: 0.5,
          y: 0.2,
          likelihood: 0.9,
        ),
        LandmarkType.leftShoulder: const PoseLandmark(
          type: LandmarkType.leftShoulder,
          x: 0.4,
          y: 0.35,
          likelihood: 0.9,
        ),
        LandmarkType.rightShoulder: const PoseLandmark(
          type: LandmarkType.rightShoulder,
          x: 0.6,
          y: 0.35,
          likelihood: 0.9,
        ),
        LandmarkType.leftElbow: const PoseLandmark(
          type: LandmarkType.leftElbow,
          x: 0.35,
          y: 0.45,
          likelihood: 0.85,
        ),
        LandmarkType.rightElbow: const PoseLandmark(
          type: LandmarkType.rightElbow,
          x: 0.65,
          y: 0.45,
          likelihood: 0.85,
        ),
        LandmarkType.leftWrist: const PoseLandmark(
          type: LandmarkType.leftWrist,
          x: 0.3,
          y: 0.55,
          likelihood: 0.85,
        ),
        LandmarkType.rightWrist: const PoseLandmark(
          type: LandmarkType.rightWrist,
          x: 0.7,
          y: 0.55,
          likelihood: 0.85,
        ),
        LandmarkType.leftHip: const PoseLandmark(
          type: LandmarkType.leftHip,
          x: 0.45,
          y: 0.6,
          likelihood: 0.9,
        ),
        LandmarkType.rightHip: const PoseLandmark(
          type: LandmarkType.rightHip,
          x: 0.55,
          y: 0.6,
          likelihood: 0.9,
        ),
      },
      timestamp: DateTime.now(),
    );

    testWidgets('Outline mode renders line-art stencil without error', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 800,
              child: GhostOverlayLayer(
                reference: testReference,
                transform: const OverlayTransform(
                  displayMode: OverlayDisplayMode.outline,
                  opacity: 0.5,
                ),
                referencePose: testPose,
                onOffsetDelta: (dx, dy) {},
                onScaleChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(GhostOverlayLayer), findsOneWidget);
    });

    testWidgets(
      'Ghost mode renders translucent reference visual without error',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 800,
                child: GhostOverlayLayer(
                  reference: testReference,
                  transform: const OverlayTransform(
                    displayMode: OverlayDisplayMode.ghost,
                    opacity: 0.35,
                  ),
                  onOffsetDelta: (dx, dy) {},
                  onScaleChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(Opacity), findsWidgets);
      },
    );

    testWidgets(
      'Split mode renders draggable divider handle and REF/LIVE badges',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 800,
                child: GhostOverlayLayer(
                  reference: testReference,
                  transform: const OverlayTransform(
                    displayMode: OverlayDisplayMode.split,
                  ),
                  onOffsetDelta: (dx, dy) {},
                  onScaleChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const Key('camera_split_divider_handle')),
          findsOneWidget,
        );
        expect(find.text('REF'), findsOneWidget);
        expect(find.text('LIVE'), findsOneWidget);

        await tester.drag(
          find.byKey(const Key('camera_split_divider_handle')),
          const Offset(60, 0),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Enforces IgnorePointer when locked and hides opacity when peeking live',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 800,
                child: GhostOverlayLayer(
                  reference: testReference,
                  transform: const OverlayTransform(
                    displayMode: OverlayDisplayMode.ghost,
                    isLocked: true,
                  ),
                  isPeekingLive: true,
                  onOffsetDelta: (dx, dy) {},
                  onScaleChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final animatedOpacity = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(animatedOpacity.opacity, 0.0);
        expect(
          find.descendant(
            of: find.byType(GhostOverlayLayer),
            matching: find.byType(IgnorePointer),
          ),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'coverFill zooms narrow reference to container width and centers vertically inside OverflowBox',
      (tester) async {
        final narrowRef = ReferenceImage(
          id: 'narrow_ref',
          filePath: '/tmp/narrow_ref.jpg',
          width: 350,
          height: 1000,
          importedAt: DateTime.now(),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 600,
                child: GhostOverlayLayer(
                  reference: narrowRef,
                  transform: const OverlayTransform(
                    displayMode: OverlayDisplayMode.ghost,
                    opacity: 0.4,
                  ),
                  coverFill: true,
                  onOffsetDelta: (_, _) {},
                  onScaleChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final overflowFinder = find.descendant(
          of: find.byType(GhostOverlayLayer),
          matching: find.byType(OverflowBox),
        );
        expect(overflowFinder, findsOneWidget);
        final overflowBox = tester.widget<OverflowBox>(overflowFinder);
        expect(overflowBox.minWidth, closeTo(400.0, 0.01));
        expect(overflowBox.maxWidth, closeTo(400.0, 0.01));
        expect(overflowBox.minHeight, closeTo(400.0 / 0.35, 0.01));
        expect(overflowBox.maxHeight, closeTo(400.0 / 0.35, 0.01));
        expect(overflowBox.alignment, Alignment.center);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
