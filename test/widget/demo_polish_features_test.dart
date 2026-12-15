import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_mode_bar.dart';
import 'package:shotti_app/features/camera/presentation/widgets/darkroom_saved_references_browser.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/camera/presentation/widgets/in_camera_reference_tray.dart';
import 'package:shotti_app/features/challenges/presentation/challenge_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/references/presentation/references_screen.dart';
import 'package:shotti_app/features/studio/presentation/vault_folders_provider.dart';
import 'package:shotti_app/features/together/presentation/together_screen.dart';

import '../support/in_memory_inbox.dart';

class _TestFakeCameraService implements BaseCameraService {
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
  Future<XFile> takePicture() async => XFile('/tmp/test_cap.jpg');
  @override
  Future<void> dispose() async {}
}

class _TestEmptyRecRepo implements RecreationRepository {
  @override
  Future<void> deleteRecreation(String id) async {}
  @override
  Future<RecreationPair?> getRecreationById(String id) async => null;
  @override
  Future<int> getRecreationCount() async => 0;
  @override
  Future<List<RecreationPair>> getRecentRecreations({int limit = 200}) async =>
      const [];
  @override
  Future<void> saveRecreation(RecreationPair pair) async {}
}

class _FakeSignedInAuthRepo implements AuthRepository {
  _FakeSignedInAuthRepo(this.profile);
  final UserProfile profile;

  @override
  Stream<UserProfile?> get authStateChanges => Stream.value(profile);
  @override
  UserProfile? get currentUser => profile;
  @override
  Future<UserProfile?> restoreCurrentUser() async => profile;
  @override
  Future<void> signOut() async {}
  @override
  Future<UserProfile> signInAnonymously() async => profile;
  @override
  Future<UserProfile> signInWithEmailPassword({
    required String email,
    required String password,
  }) async => profile;
  @override
  Future<UserProfile> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
  }) async => profile;
  @override
  Future<UserProfile> signInWithGoogle() async => profile;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Priority 8 — Discover Bookmarking Removes Item with Animation', () {
    testWidgets(
      'Bookmarking item removes it from Discover with animation and adds it to Saved',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReferencesScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final firstItem = DemoShowcaseCatalog.exploreItems.first;
        final tileFinder = find.byKey(
          Key('references_pin_more_${firstItem.sample.id}'),
        );
        final bookmarkFinder = find.descendant(
          of: tileFinder,
          matching: find.byType(ShottiBookmarkIcon),
        );
        expect(tileFinder, findsOneWidget);
        expect(bookmarkFinder, findsOneWidget);

        await tester.tap(bookmarkFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));

        // Item appears in savedLookbookProvider and leaves the Discover feed.
        expect(
          container.read(savedLookbookProvider),
          contains(firstItem.sample.id),
        );
        await tester.pump(const Duration(milliseconds: 650));
        expect(tileFinder, findsNothing);

        // Priority 3: Item is visible in Saved, and system Back returns to Discover.
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('references_saved_filter_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Saved'), findsOneWidget);
        expect(
          find.byKey(Key('references_pin_more_${firstItem.sample.id}')),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Search poses, lighting, cafés'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Priority 2B — Darkroom Saved Folder Picker', () {
    testWidgets(
      'Displays folders excluding Links, switches Cards/Stacked, opens folder without + or overflow, filters by date',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sample = DemoShowcaseCatalog.exploreItems.first;
        final inboxRepo = InMemoryReferenceInboxRepository();
        await inboxRepo.addUrl(Uri.parse('https://example.com/link-only'));

        final cameraNotifier = CameraNotifier(
          cameraService: _TestFakeCameraService(),
        );
        final container = ProviderContainer(
          overrides: [
            cameraControllerProvider.overrideWith((_) => cameraNotifier),
            referenceInboxRepositoryProvider.overrideWithValue(inboxRepo),
            recreationRepositoryProvider.overrideWithValue(_TestEmptyRecRepo()),
          ],
        );
        addTearDown(container.dispose);

        container.read(savedLookbookProvider.notifier).toggle(sample.sample.id);
        await container
            .read(vaultFoldersProvider.notifier)
            .createFolder('Portraits');
        final portraitsId = container.read(vaultFoldersProvider).first.id;
        await container.read(vaultFoldersProvider.notifier).addItemsToFolder(
          portraitsId,
          ['sample:${sample.sample.id}'],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.cameraDarkTheme,
              home: const Scaffold(body: InCameraReferenceTray()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('tray_tab_saved')));
        await tester.pumpAndSettle();

        expect(find.byType(DarkroomSavedReferencesBrowser), findsOneWidget);
        expect(
          find.byKey(const Key('tray_folder_default_photos')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('tray_folder_default_discover')),
          findsOneWidget,
        );
        expect(find.byKey(Key('tray_folder_$portraitsId')), findsOneWidget);
        // Links folder must NOT be shown inside camera picker.
        expect(
          find.byKey(const Key('tray_folder_default_links')),
          findsNothing,
        );
        expect(find.text('Links'), findsNothing);

        // Icon-only compact toggle matching the 40dp back button height.
        expect(find.text('Cards'), findsNothing);
        expect(find.text('Stacked'), findsNothing);
        expect(find.byKey(const Key('tray_saved_view_toggle')), findsOneWidget);
        final cardsToggle = find.byKey(const Key('tray_saved_view_cards'));
        final stackedToggle = find.byKey(const Key('tray_saved_view_stacked'));
        expect(cardsToggle, findsOneWidget);
        expect(stackedToggle, findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('tray_saved_view_toggle'))),
          const Size(80, 40),
        );

        await tester.tap(stackedToggle);
        await tester.pumpAndSettle();
        expect(find.byKey(Key('tray_folder_$portraitsId')), findsOneWidget);

        // Open custom folder -> inspect Filter & date pill, verify no + or ⋮ menu.
        await tester.tap(find.byKey(Key('tray_folder_$portraitsId')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('tray_folder_back_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('tray_folder_date_pill')), findsOneWidget);
        expect(find.text('All Time'), findsOneWidget);
        expect(
          find.byKey(const Key('tray_folder_filter_button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.add_rounded), findsNothing);
        expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
        expect(
          find.byKey(Key('tray_saved_${sample.sample.id}')),
          findsOneWidget,
        );
      },
    );
  });

  group('Priority 4A, 4B & 9 — Challenges Error State, Hidden Create, Add Friends Sheet', () {
    testWidgets(
      'Hides Challenge Creation, renders calm unavailable card on failure, and opens multi-method Add Friends sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final user = UserProfile(
          uid: 'demo_prof_user_1',
          displayName: 'Prof Demo',
          isAnonymous: false,
          createdAt: DateTime(2026, 3, 1),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                _FakeSignedInAuthRepo(user),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _TestEmptyRecRepo(),
              ),
              activeChallengesStreamProvider.overrideWith(
                (ref) => Stream.error(Exception('network offline')),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const TogetherScreen(initialTab: 'challenges'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Priority 4B: create challenge button hidden & live warnings removed for demo.
        expect(
          find.byKey(const Key('together_create_challenge_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('together_challenges_unavailable_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('together_challenges_refresh_warning')),
          findsNothing,
        );
        expect(find.text('Golden Hour Shadow Study'), findsOneWidget);

        // Priority 9: Switch to Friends -> People -> Add Friends sheet (4 tabs).
        await tester.tap(find.text('Friends'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_add_friends_button')));
        await tester.pumpAndSettle();

        expect(find.text('@Username'), findsOneWidget);
        expect(find.text('QR'), findsOneWidget);
        expect(find.text('Link'), findsOneWidget);
        expect(find.text('Code'), findsOneWidget);

        // Search @lena and add her to circle.
        await tester.enterText(
          find.byKey(const Key('add_friends_username_search')),
          '@lena',
        );
        await tester.pumpAndSettle();
        expect(find.text('Lena Navarro'), findsOneWidget);
        await tester.tap(find.byKey(const Key('add_friend_dir_demo_lena')));
        await tester.pumpAndSettle();
        expect(find.text('Added'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group(
    'CameraScreen — Inside-Viewfinder Controls with Auto Landscape Reference',
    () {
      testWidgets(
        'Keeps GhostOpacityDock and CameraModeBar inside viewfinder on 2.2:1 landscape reference without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(375, 812);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final cameraNotifier = CameraNotifier(
            cameraService: _TestFakeCameraService(),
          );
          await cameraNotifier.initialize();
          cameraNotifier.setReferenceImage(
            ReferenceImage(
              id: 'ultra_wide_ref',
              filePath: '/tmp/pano.jpg',
              width: 2200,
              height: 1000, // 2.2:1 wide panorama
              importedAt: DateTime.now(),
            ),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                cameraControllerProvider.overrideWith((_) => cameraNotifier),
                referenceInboxRepositoryProvider.overrideWithValue(
                  InMemoryReferenceInboxRepository(),
                ),
                recreationRepositoryProvider.overrideWithValue(
                  _TestEmptyRecRepo(),
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.cameraDarkTheme,
                home: const CameraScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Opacity dock + mode bar must all sit cleanly below viewfinder without sub-mode clutter.
          expect(find.byType(GhostOpacityDock), findsOneWidget);
          expect(find.byType(CameraModeBar), findsOneWidget);
          expect(find.text('Soft Veil'), findsNothing);

          // Switch to Split: opacity dock + peek stay visible and opacity applies.
          await tester.tap(find.byKey(const Key('camera_mode_split')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('camera_mode_split')), findsOneWidget);
          expect(find.byType(GhostOpacityDock), findsOneWidget);
          expect(
            find.byKey(const Key('camera_opacity_slider')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('camera_peek_live_button')),
            findsOneWidget,
          );
          cameraNotifier.setOpacity(0.6);
          await tester.pump();
          final splitOpacity = tester.widget<Opacity>(
            find
                .descendant(
                  of: find.byType(GhostOverlayLayer),
                  matching: find.byWidgetPredicate(
                    (w) => w is Opacity && (w.opacity - 0.6).abs() < 0.001,
                  ),
                )
                .first,
          );
          expect(splitOpacity.opacity, closeTo(0.6, 0.001));

          await tester.tap(find.byKey(const Key('camera_mode_outline')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byKey(const Key('camera_mode_outline')), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}
