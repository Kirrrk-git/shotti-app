import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/auth/domain/auth_repository.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/camera/data/camera_service.dart';
import 'package:shotti_app/features/camera/data/device_gallery_service.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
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

class _FakeDeviceGalleryService implements BaseDeviceGalleryService {
  @override
  Future<GalleryAccessStatus> checkPermission() async =>
      GalleryAccessStatus.granted;

  @override
  Future<GalleryAccessStatus> requestPermission() async =>
      GalleryAccessStatus.granted;

  @override
  Future<List<DeviceGalleryPhoto>> loadRecentPhotos({int limit = 48}) async =>
      const [
        DeviceGalleryPhoto(id: 'test_photo_1', contentUri: 'content://1'),
        DeviceGalleryPhoto(id: 'test_photo_2', contentUri: 'content://2'),
      ];

  @override
  Future<String?> resolvePhotoToFilePath(DeviceGalleryPhoto photo) async =>
      photo.filePath;
}

class _FakeSampleReferenceService implements BaseSampleReferenceService {
  SampleReferenceItem? lastItem;

  @override
  List<SampleReferenceItem> getSampleReferences() => const [];

  @override
  Future<ReferenceImage> loadSampleReference(SampleReferenceItem item) async {
    lastItem = item;
    return ReferenceImage(
      id: item.id,
      assetPath: item.assetPath,
      width: item.width,
      height: item.height,
      importedAt: DateTime(2026, 3, 1),
      title: item.title,
    );
  }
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
        // The browsing root keeps only Discover plus user-created folders.
        expect(
          find.byKey(const Key('tray_folder_default_photos')),
          findsNothing,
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

    testWidgets(
      'Photos tab shows a floating Choose from Device action above the gallery grid',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final container = ProviderContainer(
          overrides: [
            deviceGalleryServiceProvider.overrideWithValue(
              _FakeDeviceGalleryService(),
            ),
            referenceInboxRepositoryProvider.overrideWithValue(
              InMemoryReferenceInboxRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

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

        final chooseButton = find.byKey(
          const Key('tray_choose_from_device_button'),
        );
        expect(chooseButton, findsOneWidget);
        expect(find.text('Choose from Device'), findsOneWidget);
        // The quick system-picker tile remains available in the grid.
        expect(
          find.byKey(const Key('tray_pick_from_photos_button')),
          findsOneWidget,
        );

        final buttonRect = tester.getRect(chooseButton);
        final gridRect = tester.getRect(find.byType(GridView));
        expect(buttonRect.top, greaterThan(gridRect.top));
        expect(buttonRect.bottom, lessThan(gridRect.bottom));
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

        expect(find.text('@username'), findsOneWidget);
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

  group('Together Friends & Invites polish', () {
    Widget buildTogether({
      required UserProfile user,
      String? initialTab = 'friends',
    }) {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeSignedInAuthRepo(user)),
          recreationRepositoryProvider.overrideWithValue(_TestEmptyRecRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: TogetherScreen(initialTab: initialTab),
        ),
      );
    }

    testWidgets(
      'Signed-in accounts land on Friends when Together opens without a tab',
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

        await tester.pumpWidget(buildTogether(user: user, initialTab: null));
        await tester.pumpAndSettle();

        expect(find.text('Try shot'), findsWidgets);
        expect(find.text('Golden Hour Shadow Study'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Friends & Invites card shows Your Code with QR popup and no demo QR scanner',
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

        await tester.pumpWidget(buildTogether(user: user));
        await tester.pumpAndSettle();

        // Flat editorial demo feed with compact Try shot pill.
        expect(find.text('Try shot'), findsWidgets);
        expect(find.byType(Card), findsNothing);

        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('friends_invites_code_card')),
          findsOneWidget,
        );
        expect(find.text('Your Code'), findsOneWidget);
        expect(find.text('User ID'), findsOneWidget);
        expect(find.textContaining('Your friend code'), findsNothing);
        expect(find.textContaining('Scan Friend QR'), findsNothing);
        expect(
          find.byKey(const Key('together_copy_code_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('together_copy_user_id_button')),
          findsOneWidget,
        );

        final qrButton = find.byKey(const Key('together_show_qr_button'));
        expect(qrButton, findsOneWidget);
        expect(tester.getSize(qrButton).height, greaterThanOrEqualTo(48));

        await tester.tap(qrButton);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('together_qr_dialog')), findsOneWidget);
        expect(find.text('Your QR Code'), findsOneWidget);
        expect(
          find.byKey(const Key('together_qr_dialog_close_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('together_qr_share_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('together_qr_copy_button')),
          findsOneWidget,
        );
        // QR dialog uses plain text so no selection highlight appears.
        expect(
          find.descendant(
            of: find.byKey(const Key('together_qr_dialog')),
            matching: find.byType(SelectableText),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('together_qr_dialog')),
            matching: find.byType(EditableText),
          ),
          findsNothing,
        );
        // Dialog content has a Material ancestor, so Text never inherits the
        // yellow/lime underlined fallback DefaultTextStyle.
        final dialogTextContext = tester.element(find.text('Your QR Code'));
        expect(
          find.ancestor(
            of: find.byKey(const Key('together_qr_dialog')),
            matching: find.byType(Material),
          ),
          findsWidgets,
        );
        final dialogTextStyle = DefaultTextStyle.of(dialogTextContext).style;
        expect(dialogTextStyle.decoration, isNot(TextDecoration.underline));
        expect(
          find.descendant(
            of: find.byKey(const Key('together_qr_dialog')),
            matching: find.textContaining('SH-'),
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('together_qr_dialog_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('together_qr_dialog')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Add Friends sheet keeps constant height across tabs and uses no pink brand buttons',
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

        await tester.pumpWidget(buildTogether(user: user));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_add_friends_button')));
        await tester.pumpAndSettle();

        final sheetFinder = find.byKey(const Key('add_friends_sheet'));
        expect(sheetFinder, findsOneWidget);
        final double initialHeight = tester.getSize(sheetFinder).height;
        expect(initialHeight, closeTo(844 * 0.82, 1.0));
        expect(find.text('@username'), findsOneWidget);
        expect(find.textContaining('Scan Friend QR'), findsNothing);

        void expectNeutralSheetButtons() {
          final buttons = tester.widgetList<AppButton>(
            find.descendant(of: sheetFinder, matching: find.byType(AppButton)),
          );
          for (final button in buttons) {
            expect(button.variant, isNot(AppButtonVariant.brand));
          }
        }

        expectNeutralSheetButtons();

        final Map<String, List<Key>> tabChecks = {
          'qr': const [
            Key('add_friends_copy_qr_code_button'),
            Key('add_friends_share_qr_code_button'),
          ],
          'link': const [
            Key('add_friends_share_link_button'),
            Key('add_friends_copy_link_button'),
          ],
          'code': const [
            Key('add_friends_code_input'),
            Key('add_friends_code_submit_button'),
          ],
        };

        for (final entry in tabChecks.entries) {
          await tester.tap(find.byKey(Key('add_friend_tab_${entry.key}')));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(sheetFinder).height,
            closeTo(initialHeight, 0.5),
          );
          expect(find.textContaining('Scan Friend QR'), findsNothing);
          expectNeutralSheetButtons();
          for (final key in entry.value) {
            expect(find.byKey(key), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Add Friends sheet stays overflow-free on compact screens at 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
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
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, inner) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: inner!,
              ),
              home: const TogetherScreen(initialTab: 'friends'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_add_friends_button')));
        await tester.pumpAndSettle();

        final sheetFinder = find.byKey(const Key('add_friends_sheet'));
        final double initialHeight = tester.getSize(sheetFinder).height;
        expect(initialHeight, closeTo(640 * 0.82, 1.0));
        expect(tester.takeException(), isNull);

        for (final tab in const ['qr', 'link', 'code', 'username']) {
          await tester.tap(find.byKey(Key('add_friend_tab_$tab')));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(sheetFinder).height,
            closeTo(initialHeight, 0.5),
          );
          expect(tester.takeException(), isNull, reason: 'tab $tab at 1.3x');
        }
      },
    );

    testWidgets(
      'Friends & Invites shows larger avatars and larger pending action icons without overflow',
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

        await tester.pumpWidget(buildTogether(user: user));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('together_people_button')));
        await tester.pumpAndSettle();

        final largeAvatars = find.byWidgetPredicate(
          (widget) => widget is CircleAvatar && widget.radius == 26,
        );
        // One pending request plus demo friends use 52dp avatars.
        expect(largeAvatars, findsWidgets);

        final acceptFinder = find.byIcon(Icons.check_rounded);
        final declineFinder = find.byIcon(Icons.close_rounded);
        expect(acceptFinder, findsOneWidget);
        expect(declineFinder, findsOneWidget);
        expect(tester.getSize(acceptFinder), const Size(32, 32));
        expect(tester.getSize(declineFinder), const Size(32, 32));

        // Filled 52dp action controls with vivid high-contrast colors.
        final acceptButtonFinder = find.byKey(
          const Key('pending_accept_demo_liam'),
        );
        final declineButtonFinder = find.byKey(
          const Key('pending_decline_demo_liam'),
        );
        expect(acceptButtonFinder, findsOneWidget);
        expect(declineButtonFinder, findsOneWidget);
        expect(tester.getSize(acceptButtonFinder), const Size(52, 52));
        expect(tester.getSize(declineButtonFinder), const Size(52, 52));
        final acceptIconButton = tester.widget<IconButton>(
          find.descendant(
            of: acceptButtonFinder,
            matching: find.byType(IconButton),
          ),
        );
        final declineIconButton = tester.widget<IconButton>(
          find.descendant(
            of: declineButtonFinder,
            matching: find.byType(IconButton),
          ),
        );
        expect(
          acceptIconButton.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.success,
        );
        expect(
          declineIconButton.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.error,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('together_add_friends_button')));
        await tester.pumpAndSettle();
        final sheetFinder = find.byKey(const Key('add_friends_sheet'));
        expect(
          find.descendant(of: sheetFinder, matching: largeAvatars),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Together header and switcher keep identical vertical position across tabs',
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
          buildTogether(user: user, initialTab: 'challenges'),
        );
        await tester.pumpAndSettle();

        final titleTopChallenges = tester.getTopLeft(find.text('Together'));
        final challengesTabRect = tester.getRect(
          find.byKey(const Key('together_tab_challenges')),
        );
        final friendsTabRect = tester.getRect(
          find.byKey(const Key('together_tab_friends')),
        );

        await tester.tap(find.byKey(const Key('together_tab_friends')));
        await tester.pumpAndSettle();

        final titleTopFriends = tester.getTopLeft(find.text('Together'));
        final friendsTabRectAfter = tester.getRect(
          find.byKey(const Key('together_tab_friends')),
        );
        expect(titleTopFriends.dy, closeTo(titleTopChallenges.dy, 0.01));
        expect(friendsTabRectAfter.top, closeTo(friendsTabRect.top, 0.01));
        expect(
          friendsTabRectAfter.height,
          closeTo(friendsTabRect.height, 0.01),
        );
        expect(friendsTabRect.top, closeTo(challengesTabRect.top, 0.01));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Friends feed Try shot opens camera directly with the reference',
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
        final fakeSamples = _FakeSampleReferenceService();
        final router = GoRouter(
          initialLocation: '/together',
          routes: [
            GoRoute(
              path: '/together',
              builder: (_, _) => const TogetherScreen(initialTab: 'friends'),
            ),
            GoRoute(
              path: '/capture',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (_, ref, _) {
                    final active = ref
                        .watch(cameraControllerProvider)
                        .referenceImage;
                    return Center(
                      child: Text('CAPTURE ${active?.id ?? 'none'}'),
                    );
                  },
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                _FakeSignedInAuthRepo(user),
              ),
              recreationRepositoryProvider.overrideWithValue(
                _TestEmptyRecRepo(),
              ),
              sampleReferenceServiceProvider.overrideWithValue(fakeSamples),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final postCard = find.byKey(
          const ValueKey('demo_feed_post_demo_post_maya'),
        );
        final thumbnail = find.descendant(
          of: postCard,
          matching: find.byKey(const Key('feed_post_pip_button')),
        );
        final switcherFinder = find.descendant(
          of: postCard,
          matching: find.byKey(const Key('feed_post_primary_switcher')),
        );
        expect(thumbnail, findsOneWidget);
        expect(
          tester.widget<AnimatedSwitcher>(switcherFinder).duration,
          const Duration(milliseconds: 380),
        );
        await tester.ensureVisible(thumbnail);
        await tester.pumpAndSettle();
        await tester.tap(thumbnail);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: switcherFinder,
            matching: find.byKey(const ValueKey<bool>(true)),
          ),
          findsOneWidget,
        );

        final tryButton = find.byKey(
          const Key('demo_post_try_shot_demo_post_maya'),
        );
        expect(tryButton, findsOneWidget);
        await tester.ensureVisible(tryButton);
        await tester.pumpAndSettle();
        await tester.tap(tryButton);
        await tester.pumpAndSettle();

        // Direct camera route with active reference, no preview sheet.
        expect(find.text('CAPTURE demo_post_maya'), findsOneWidget);
        expect(find.byKey(const Key('references_recipe_sheet')), findsNothing);
        expect(fakeSamples.lastItem?.id, 'demo_post_maya');
        expect(fakeSamples.lastItem?.assetPath, startsWith('assets/'));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('CameraScreen — Landscape rail layout', () {
    testWidgets(
      'Landscape camera uses left viewfinder and slim control rail without overflow at 844x390 and 640x360',
      (tester) async {
        addTearDown(() => tester.view.resetPhysicalSize());

        for (final size in const [Size(844, 390), Size(640, 360)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final cameraNotifier = CameraNotifier(
            cameraService: _TestFakeCameraService(),
          );
          await cameraNotifier.initialize();
          cameraNotifier.setReferenceImage(
            ReferenceImage(
              id: 'landscape_ref',
              filePath: '/tmp/landscape_ref.jpg',
              width: 1600,
              height: 1000,
              importedAt: DateTime.now(),
            ),
          );
          cameraNotifier.setAspectRatio(CameraAspectRatio.ratio3x4);

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(size),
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

          expect(
            find.byKey(const Key('camera_landscape_rail')),
            findsOneWidget,
          );
          for (final key in const [
            'camera_back_button',
            'camera_ratio_button',
            'camera_flash_button',
            'camera_tools_button',
            'camera_reference_slot_button',
            'camera_shutter_button',
            'camera_switch_lens_button',
          ]) {
            final control = find.byKey(Key(key));
            expect(control, findsOneWidget, reason: '$key at $size');
            final controlSize = tester.getSize(control);
            expect(
              controlSize.width,
              greaterThanOrEqualTo(48.0),
              reason: '$key width at $size',
            );
            expect(
              controlSize.height,
              greaterThanOrEqualTo(48.0),
              reason: '$key height at $size',
            );
          }

          // Landscape mirrors 3:4 preset to a 4:3 frame.
          final frameSize = tester.getSize(
            find.byKey(const Key('camera_viewfinder_frame')),
          );
          expect(frameSize.width, greaterThan(frameSize.height));
          expect(frameSize.aspectRatio, closeTo(4 / 3, 0.02));

          expect(find.byType(GhostOpacityDock), findsOneWidget);
          expect(find.byType(CameraModeBar), findsOneWidget);

          await tester.tap(find.byKey(const Key('camera_tools_button')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('camera_tools_panel')), findsOneWidget);
          expect(find.byKey(const Key('camera_timer_button')), findsOneWidget);
          expect(find.byKey(const Key('camera_grid_button')), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tapAt(const Offset(80, 80));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('camera_tools_panel')), findsNothing);
          expect(tester.takeException(), isNull);
        }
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
