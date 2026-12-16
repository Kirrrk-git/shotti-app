import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/app_error_view.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_dialog.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/core/widgets/studio_page_header.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/presentation/challenge_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/presentation/friendship_controller.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/references/presentation/reference_preview_page.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/presentation/social_controller.dart';

/// Option A consolidated collaborative tab (`/together`) merging Weekly
/// Challenges and Private Friend Recreation Circle under one clean 2-segment shell.
class TogetherScreen extends ConsumerStatefulWidget {
  const TogetherScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  ConsumerState<TogetherScreen> createState() => _TogetherScreenState();
}

const bool _kEnableUserChallengeCreation = false;
const bool _kEnableLiveChallenges = false;

// Neutral social surface tokens (no pink accents on Friends & Invites flows).
const Color _kTogetherInk = AppColors.obsidian;
const Color _kTogetherMuted = Color(0xFF64646C);
const Color _kTogetherHairline = Color(0xFFE7E7EC);
const Color _kTogetherSurfaceMuted = Color(0xFFF2F2F5);

enum _TogetherSegment {
  friends('Friends'),
  challenges('Challenges');

  const _TogetherSegment(this.label);
  final String label;
}

class _TogetherScreenState extends ConsumerState<TogetherScreen> {
  late _TogetherSegment _activeSegment;
  bool _userPickedSegment = false;
  bool _didAutoResolveDefault = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialTab == 'friends') {
      _activeSegment = _TogetherSegment.friends;
      _userPickedSegment = true;
    } else if (widget.initialTab == 'challenges') {
      _activeSegment = _TogetherSegment.challenges;
      _userPickedSegment = true;
    } else {
      _activeSegment = _TogetherSegment.challenges;
    }
  }

  @override
  void didUpdateWidget(covariant TogetherScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null) {
      final next = widget.initialTab == 'challenges'
          ? _TogetherSegment.challenges
          : _TogetherSegment.friends;
      _userPickedSegment = true;
      if (next != _activeSegment) {
        setState(() => _activeSegment = next);
      }
    }
  }

  void _launchChallengeInCamera({
    required String id,
    required String title,
    required String assetPath,
    required String tip,
    String category = 'Weekly Challenge',
  }) {
    HapticFeedback.selectionClick();
    dismissKeyboard();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(
            SampleReferenceItem(
              id: id,
              title: title,
              category: category,
              description: title,
              assetPath: assetPath,
              tips: tip,
              width: 896,
              height: 1200,
            ),
          )
          .catchError((_) {}),
    );
    context.push('/capture');
  }

  void _previewChallenge({
    required String id,
    required String title,
    required String categoryLabel,
    required String assetPath,
    required String tip,
    String? heroTag,
    double sourceBorderRadius = 26.0,
  }) {
    HapticFeedback.selectionClick();
    dismissKeyboard();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.challenge(
        title: title,
        categoryLabel: categoryLabel,
        description: tip,
        assetPath: assetPath,
        heroTag: heroTag,
        sourceBorderRadius: sourceBorderRadius,
        onRecreate: () => _launchChallengeInCamera(
          id: id,
          title: title,
          assetPath: assetPath,
          tip: tip,
        ),
      ),
    );
  }

  void _openPeoplePage(String? effectiveUserId) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (pageCtx) => Scaffold(
          backgroundColor: AppColors.background,
          body: StudioBackdrop(
            child: SafeArea(
              bottom: false,
              child: StudioContentFrame(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      child: Row(
                        children: [
                          _TogetherBackOrb(
                            semanticLabel: 'Back to Together',
                            onTap: () => Navigator.of(pageCtx).pop(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Friends & Invites',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(pageCtx).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _PeopleCircleView(
                        currentUserId: effectiveUserId,
                        onAddFriendTap: () => _onAddFriendTap(effectiveUserId),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onCreateChallengePressed(String? currentUserId) {
    if (!_kEnableUserChallengeCreation) return;
    HapticFeedback.selectionClick();
    _CreateChallengeSheet.show(context, currentUserId: currentUserId);
  }

  void _onAddFriendTap(String? currentUserId) {
    HapticFeedback.selectionClick();
    if (currentUserId == null || currentUserId.isEmpty) {
      AuthModalSheet.show(context, showReplayOnboarding: false);
      return;
    }
    _showAddFriendsSheet(context, ref, currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final isSignedIn = user != null && !user.isAnonymous;
    final effectiveUserId = isSignedIn ? user.uid : null;
    final realPendingCount = effectiveUserId != null
        ? ref.watch(pendingRequestsProvider(effectiveUserId)).length
        : 0;
    final realFriendsCount = effectiveUserId != null
        ? ref.watch(acceptedFriendsProvider(effectiveUserId)).length
        : 0;
    final demoCircle = effectiveUserId != null
        ? ref.watch(_demoCircleProvider)
        : null;
    final pendingCount = effectiveUserId == null
        ? 0
        : (realPendingCount > 0 || realFriendsCount > 0)
        ? realPendingCount
        : (demoCircle?.pendingRequests.length ?? 0);

    if (effectiveUserId != null &&
        !_userPickedSegment &&
        !_didAutoResolveDefault) {
      final friendshipsAsync = ref.watch(
        userFriendshipsStreamProvider(effectiveUserId),
      );
      if (friendshipsAsync.hasValue) {
        _didAutoResolveDefault = true;
        final hasFriends = ref
            .read(acceptedFriendsProvider(effectiveUserId))
            .isNotEmpty;
        if (hasFriends && _activeSegment != _TogetherSegment.friends) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_userPickedSegment) {
              setState(() => _activeSegment = _TogetherSegment.friends);
            }
          });
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: "Together" + fixed 44x44 trailing slot so the title
                // and Friends/Challenges switcher never shift vertically.
                StudioPageHeader(
                  title: 'Together',
                  padding: const EdgeInsets.fromLTRB(24, 10, 20, 12),
                  trailing: SizedBox(
                    width: 44,
                    height: 44,
                    child: _activeSegment == _TogetherSegment.friends
                        ? Semantics(
                            button: true,
                            label: pendingCount > 0
                                ? 'Friends and invites ($pendingCount pending)'
                                : 'Friends and invites',
                            child: Tooltip(
                              message: 'Friends & invites',
                              child: SpringPressable(
                                key: const Key('together_people_button'),
                                pressedScale: 0.92,
                                onTap: () => _openPeoplePage(effectiveUserId),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Color(0x142E131B),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.group_add_outlined,
                                        size: 23,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (pendingCount > 0)
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minWidth: 18,
                                            minHeight: 18,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.obsidian,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            pendingCount > 99
                                                ? '99+'
                                                : '$pendingCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : (_kEnableUserChallengeCreation
                              ? Semantics(
                                  button: true,
                                  label: 'New challenge',
                                  child: Tooltip(
                                    message: 'New challenge',
                                    child: SpringPressable(
                                      key: const Key(
                                        'together_create_challenge_button',
                                      ),
                                      pressedScale: 0.92,
                                      onTap: () => _onCreateChallengePressed(
                                        effectiveUserId,
                                      ),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Color(0x142E131B),
                                              blurRadius: 12,
                                              offset: Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.add_rounded,
                                          size: 25,
                                          color: AppColors.obsidian,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink()),
                  ),
                ),

                // Liquid gliding segment switcher: Friends | Challenges
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: LiquidRubberSwitcher<_TogetherSegment>(
                    selectedValue: _activeSegment,
                    onChanged: (nextSegment) {
                      setState(() {
                        _userPickedSegment = true;
                        _activeSegment = nextSegment;
                      });
                    },
                    items: [
                      LiquidSegmentItem(
                        key: const Key('together_tab_friends'),
                        value: _TogetherSegment.friends,
                        label: _TogetherSegment.friends.label,
                        showDot: pendingCount > 0,
                        semanticLabel: 'Friends tab',
                      ),
                      LiquidSegmentItem(
                        key: const Key('together_tab_challenges'),
                        value: _TogetherSegment.challenges,
                        label: _TogetherSegment.challenges.label,
                        semanticLabel: 'Challenges tab',
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _activeSegment == _TogetherSegment.friends
                      ? _CircleFeedView(
                          currentUserId: effectiveUserId,
                          currentUserName: user?.effectiveName ?? 'You',
                          onOpenPeople: () => _openPeoplePage(effectiveUserId),
                          onTryReference: (post) => _launchChallengeInCamera(
                            id: post.id,
                            title: post.title,
                            assetPath: post.referenceAsset,
                            tip: post.caption,
                            category: 'Friends Circle',
                          ),
                        )
                      : _buildChallengesBody(context, effectiveUserId),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChallengesBody(BuildContext context, String? effectiveUserId) {
    final liveChallengesAsync =
        (_kEnableLiveChallenges && effectiveUserId != null)
        ? ref.watch(activeChallengesStreamProvider)
        : const AsyncValue<List<RecreationChallenge>>.data([]);
    final List<RecreationChallenge> liveChallenges =
        liveChallengesAsync.value ?? const <RecreationChallenge>[];
    final curatedPrompts = DemoShowcaseCatalog.demoChallenges;
    final savedPairs =
        ref.watch(recreationsControllerProvider).value ??
        const <RecreationPair>[];
    final Set<String> completedIds = {
      for (final item in curatedPrompts)
        if (savedPairs.any(
          (p) =>
              p.referenceId == item.id ||
              p.referenceTitle == item.title ||
              p.referenceImagePath == item.imageAsset,
        ))
          item.id,
    };
    final pairStudies = OnboardingShowcaseData.pairs.reversed.toList();

    return CustomScrollView(
      slivers: [
        if (_kEnableLiveChallenges && liveChallenges.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
            sliver: SliverList.builder(
              itemCount: liveChallenges.length,
              itemBuilder: (context, index) => _LiveChallengeCard(
                challenge: liveChallenges[index],
                currentUserId: effectiveUserId,
              ),
            ),
          ),
        if (completedIds.isNotEmpty && curatedPrompts.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D171216),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '${completedIds.length} of ${curatedPrompts.length} weekly shots matched',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (completedIds.length / curatedPrompts.length)
                            .clamp(0.0, 1.0),
                        minHeight: 3.5,
                        color: AppColors.success,
                        backgroundColor: const Color(0xFFE7EAEB),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
          sliver: SliverList.builder(
            itemCount: curatedPrompts.length,
            itemBuilder: (context, index) {
              final item = curatedPrompts[index];
              return _CuratedChallengeCard(
                challenge: item,
                heroTag: 'challenge_${item.id}',
                isCompleted: completedIds.contains(item.id),
                onShootPressed: () => _previewChallenge(
                  id: item.id,
                  title: item.title,
                  categoryLabel: 'Challenge',
                  assetPath: item.imageAsset,
                  tip: item.tip,
                  heroTag: 'challenge_${item.id}',
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 22, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Match the Shot',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.45,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Tap either photo to inspect or recreate',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
          sliver: SliverList.builder(
            itemCount: pairStudies.length,
            itemBuilder: (context, index) {
              final pair = pairStudies[index];
              final refTag = 'study_${pair.id}_ref';
              final shotTag = 'study_${pair.id}_shot';
              return _EditorialPairStudyCard(
                pair: pair,
                refHeroTag: refTag,
                shotHeroTag: shotTag,
                onTryRef: () => _previewChallenge(
                  id: refTag,
                  title: pair.label,
                  categoryLabel: 'Reference',
                  assetPath: pair.referenceAsset,
                  tip: pair.caption,
                  heroTag: refTag,
                  sourceBorderRadius: 24.0,
                ),
                onTryShot: () => _previewChallenge(
                  id: shotTag,
                  title: pair.label,
                  categoryLabel: 'Shot',
                  assetPath: pair.recreatedAsset,
                  tip: pair.caption,
                  heroTag: shotTag,
                  sourceBorderRadius: 24.0,
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppTheme.floatingNavBottomClearance + 28),
        ),
      ],
    );
  }
}

class _TogetherBackOrb extends StatelessWidget {
  const _TogetherBackOrb({required this.semanticLabel, required this.onTap});

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x142E131B),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

enum _ChallengeComposerStep { compose, preview }

class _VaultChallengeRef {
  const _VaultChallengeRef({
    required this.id,
    required this.label,
    required this.path,
    required this.isAsset,
  });

  final String id;
  final String label;
  final String path;
  final bool isAsset;
}

/// Clean 2-step Challenge Composer (`Compose` -> `Preview & Publish`) sourcing
/// only from the user's Vault references and device Photos.
class _CreateChallengeSheet extends ConsumerStatefulWidget {
  const _CreateChallengeSheet({required this.currentUserId});

  final String? currentUserId;

  static Future<void> show(BuildContext context, {String? currentUserId}) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _CreateChallengeSheet(currentUserId: currentUserId),
      ),
    );
  }

  @override
  ConsumerState<_CreateChallengeSheet> createState() =>
      _CreateChallengeSheetState();
}

class _CreateChallengeSheetState extends ConsumerState<_CreateChallengeSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _tipController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _tipFocus = FocusNode();
  final ImagePicker _picker = ImagePicker();

  _ChallengeComposerStep _step = _ChallengeComposerStep.compose;
  String? _selectedReferencePath;
  String? _selectedReferenceLabel;
  bool _isAssetReference = false;
  bool _isSubmitting = false;
  String? _photoError;
  String? _titleError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(_onFocusChanged);
    _tipFocus.addListener(_onFocusChanged);
    _titleController.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _titleFocus
      ..removeListener(_onFocusChanged)
      ..dispose();
    _tipFocus
      ..removeListener(_onFocusChanged)
      ..dispose();
    _titleController
      ..removeListener(_onTitleChanged)
      ..dispose();
    _tipController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onTitleChanged() {
    if (_titleError != null && _titleController.text.trim().isNotEmpty) {
      setState(() => _titleError = null);
    }
  }

  List<_VaultChallengeRef> _collectUserVaultRefs() {
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final savedIds = ref.watch(savedLookbookProvider);
    final List<_VaultChallengeRef> items = <_VaultChallengeRef>[];

    for (final item in inboxItems) {
      final String? path = item.imagePath;
      if (item.kind == InboxItemKind.image && path != null && path.isNotEmpty) {
        items.add(
          _VaultChallengeRef(
            id: 'inbox_${item.id}',
            label: item.displayTitle,
            path: path,
            isAsset: false,
          ),
        );
      }
    }

    for (final sampleItem in DemoShowcaseCatalog.exploreItems) {
      if (savedIds.contains(sampleItem.sample.id)) {
        items.add(
          _VaultChallengeRef(
            id: 'sample_${sampleItem.sample.id}',
            label: sampleItem.sample.title,
            path: sampleItem.sample.assetPath,
            isAsset: true,
          ),
        );
      }
    }
    return items;
  }

  Future<void> _pickPhotoFromGallery() async {
    HapticFeedback.selectionClick();
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null && picked.path.isNotEmpty && mounted) {
        setState(() {
          _selectedReferencePath = picked.path;
          _selectedReferenceLabel = picked.name;
          _isAssetReference = false;
          _photoError = null;
          _submitError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _photoError = 'Could not open system photo picker.');
      }
    }
  }

  void _goToPreview() {
    FocusScope.of(context).unfocus();
    final String? refPath = _selectedReferencePath;
    final String title = _titleController.text.trim();
    String? nextPhotoErr;
    String? nextTitleErr;

    if (refPath == null || refPath.isEmpty) {
      nextPhotoErr = 'Choose a reference photo from your Vault or Photos.';
    }
    if (title.isEmpty) {
      nextTitleErr = 'Enter a short title for your challenge.';
    } else if (title.length < 2) {
      nextTitleErr = 'Title must be at least 2 characters.';
    }

    if (nextPhotoErr != null || nextTitleErr != null) {
      HapticFeedback.lightImpact();
      setState(() {
        _photoError = nextPhotoErr;
        _titleError = nextTitleErr;
      });
      if (nextPhotoErr == null && nextTitleErr != null) {
        _titleFocus.requestFocus();
      }
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _photoError = null;
      _titleError = null;
      _submitError = null;
      _step = _ChallengeComposerStep.preview;
    });
  }

  Future<void> _submit() async {
    final String title = _titleController.text.trim();
    final String? refPath = _selectedReferencePath;
    if (refPath == null || refPath.isEmpty || title.isEmpty) {
      setState(() => _step = _ChallengeComposerStep.compose);
      return;
    }

    final currentUserId = widget.currentUserId;
    if (currentUserId == null || currentUserId.isEmpty) {
      await AuthModalSheet.show(context, showReplayOnboarding: false);
      if (!mounted) return;
      final refreshed = ref.read(authNotifierProvider).value;
      if (refreshed == null || refreshed.isAnonymous) return;
    }

    final resolvedUserId =
        ref.read(authNotifierProvider).value?.uid ?? widget.currentUserId;
    if (resolvedUserId == null || resolvedUserId.isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final user = ref.read(authNotifierProvider).value;
      await ref
          .read(challengeControllerProvider.notifier)
          .createChallenge(
            creatorId: resolvedUserId,
            creatorDisplayName: user?.effectiveName ?? 'Photographer',
            referenceImageUrl: refPath,
            referenceTitle: title,
            description: _tipController.text.trim(),
          );

      if (mounted) {
        Navigator.of(context).pop();
        ShottiToast.show(
          context,
          message: 'Challenge published to Friends',
          type: ShottiToastType.success,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submitError = 'Could not publish challenge. Check your connection and try again.';
        });
      }
    }
  }

  Widget _buildPreviewImage() {
    final path = _selectedReferencePath;
    if (path == null || path.isEmpty) {
      return const ColoredBox(color: Color(0xFFEAEAEF));
    }
    if (_isAssetReference) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 720);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 720,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: Color(0xFFEAEAEF),
        child: Center(
          child: Icon(Icons.photo_outlined, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final bool isPreview = _step == _ChallengeComposerStep.preview;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.obsidian,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 5),
        AnimatedContainer(
          duration: AppMotion.resolveDuration(context, AppMotion.state),
          curve: AppMotion.easeOutExpo,
          width: 18,
          height: 4,
          decoration: BoxDecoration(
            color: isPreview ? AppColors.obsidian : const Color(0xFFDCDCE4),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ],
    );
  }

  Widget _buildComposeStep(List<_VaultChallengeRef> userRefs) {
    final bool hasSelection =
        _selectedReferencePath != null && _selectedReferencePath!.isNotEmpty;
    final bool hasPhotoError = _photoError != null && _photoError!.isNotEmpty;
    final bool hasTitleError = _titleError != null && _titleError!.isNotEmpty;

    return Column(
      key: const ValueKey<_ChallengeComposerStep>(
        _ChallengeComposerStep.compose,
      ),
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Reference Photo Stage
                GestureDetector(
                  key: hasSelection
                      ? null
                      : const Key('create_challenge_pick_photo_button'),
                  onTap: hasSelection ? null : _pickPhotoFromGallery,
                  child: AnimatedContainer(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.state,
                    ),
                    height: 228,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAEAEF),
                      borderRadius: BorderRadius.circular(24),
                      border: hasPhotoError
                          ? Border.all(
                              color: const Color(0xFFDC2626),
                              width: 1.5,
                            )
                          : null,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x10171216),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: hasSelection
                        ? GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openFullScreenPhoto(context),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _buildPreviewImage(),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        AppColors.obsidian.withValues(
                                          alpha: 0.54,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 12,
                                  right: 12,
                                  child: ClipOval(
                                    child: BackdropFilter(
                                      filter: ui.ImageFilter.blur(
                                        sigmaX: 8,
                                        sigmaY: 8,
                                      ),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0x88121116),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.25,
                                            ),
                                            width: 0.7,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.open_in_full_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 14,
                                  right: 14,
                                  bottom: 12,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _selectedReferenceLabel ??
                                              'Selected reference',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SpringPressable(
                                        key: const Key(
                                          'create_challenge_pick_photo_button',
                                        ),
                                        pressedScale: 0.94,
                                        onTap: _pickPhotoFromGallery,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x1C171216),
                                                blurRadius: 10,
                                                offset: Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.photo_library_outlined,
                                                size: 15,
                                                color: AppColors.obsidian,
                                              ),
                                              SizedBox(width: 6),
                                              Text(
                                                'Change photo',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.obsidian,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Color(0x12171216),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 24,
                                      color: AppColors.obsidian,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Choose a reference photo',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Pick from Photos or select from your Vault below',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
                if (hasPhotoError) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 14.5,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _photoError!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 2. User's Vault References Strip (only if user has references)
                if (userRefs.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 8),
                    child: Text(
                      'FROM YOUR VAULT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 78,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: userRefs.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return GestureDetector(
                            onTap: _pickPhotoFromGallery,
                            child: Container(
                              width: 72,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAEAEF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 22,
                                    color: AppColors.obsidian,
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Photos',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.obsidian,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final refItem = userRefs[index - 1];
                        final bool isSelected =
                            _selectedReferencePath == refItem.path;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedReferencePath = refItem.path;
                              _selectedReferenceLabel = refItem.label;
                              _isAssetReference = refItem.isAsset;
                              _photoError = null;
                              _submitError = null;
                            });
                          },
                          child: AnimatedContainer(
                            duration: AppMotion.resolveDuration(
                              context,
                              AppMotion.state,
                            ),
                            width: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.obsidian
                                    : const Color(0xFFE2E2EA),
                                width: isSelected ? 2.2 : 1.0,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (refItem.isAsset)
                                  Image.asset(
                                    refItem.path,
                                    fit: BoxFit.cover,
                                    cacheWidth: 200,
                                  )
                                else
                                  Image.file(
                                    File(refItem.path),
                                    fit: BoxFit.cover,
                                    cacheWidth: 200,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: Color(0xFFEAEAEF),
                                    ),
                                  ),
                                if (isSelected)
                                  Positioned(
                                    top: 5,
                                    right: 5,
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: AppColors.obsidian,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // 3. Clean White Details Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0E171216),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Title',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 7),
                      AnimatedContainer(
                        duration: AppMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 180),
                        ),
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: hasTitleError
                              ? const Color(0xFFFEF2F2)
                              : _titleFocus.hasFocus
                              ? Colors.white
                              : const Color(0xFFF5F5F8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: hasTitleError
                                ? const Color(0xFFDC2626)
                                : _titleFocus.hasFocus
                                ? AppColors.obsidian
                                : const Color(0xFFE6E6EC),
                            width: hasTitleError || _titleFocus.hasFocus
                                ? 1.5
                                : 1.0,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: TextField(
                          key: const Key('create_challenge_title_field'),
                          controller: _titleController,
                          focusNode: _titleFocus,
                          maxLength: 60,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _tipFocus.requestFocus(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. Golden hour window light',
                            hintStyle: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.70,
                              ),
                            ),
                            counterText: '',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isCollapsed: true,
                          ),
                        ),
                      ),
                      if (hasTitleError) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 14.5,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                _titleError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            'Framing tip',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(optional)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.75,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      AnimatedContainer(
                        duration: AppMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 180),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _tipFocus.hasFocus
                              ? Colors.white
                              : const Color(0xFFF5F5F8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _tipFocus.hasFocus
                                ? AppColors.obsidian
                                : const Color(0xFFE6E6EC),
                            width: _tipFocus.hasFocus ? 1.5 : 1.0,
                          ),
                        ),
                        child: TextField(
                          controller: _tipController,
                          focusNode: _tipFocus,
                          minLines: 2,
                          maxLines: 3,
                          maxLength: 140,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Share the angle, lighting, or pose cue',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.70,
                              ),
                            ),
                            counterText: '',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isCollapsed: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: SpringPressable(
            pressedScale: 0.97,
            onTap: _goToPreview,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22171216),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Next',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openFullScreenPhoto(BuildContext context) {
    final String? path = _selectedReferencePath;
    if (path == null || path.isEmpty) return;
    HapticFeedback.selectionClick();
    Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0xFF09090B),
        transitionDuration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 260),
        ),
        reverseTransitionDuration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 200),
        ),
        pageBuilder: (_, _, _) => _ChallengePhotoFullScreenViewer(
          path: path,
          isAsset: _isAssetReference,
          title: _selectedReferenceLabel ?? _titleController.text.trim(),
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: AppMotion.easeOutExpo,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildPreviewStep() {
    final user = ref.watch(authNotifierProvider).value;
    final String creatorName =
        (user != null &&
            !user.isAnonymous &&
            user.effectiveName.trim().isNotEmpty)
        ? user.effectiveName.trim()
        : 'You';
    final String title = _titleController.text.trim();
    final String tip = _tipController.text.trim();

    return Column(
      key: const ValueKey<_ChallengeComposerStep>(
        _ChallengeComposerStep.preview,
      ),
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GestureDetector(
              onTap: () => _openFullScreenPhoto(context),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x182E131B),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildPreviewImage(),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.44, 0.74, 1.0],
                          colors: [
                            Colors.transparent,
                            const Color(0xFF120A0F).withValues(alpha: 0.14),
                            const Color(0xFF120A0F).withValues(alpha: 0.76),
                            const Color(0xFF120A0F).withValues(alpha: 0.94),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      top: 16,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x99121116),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 0.6,
                              ),
                            ),
                            child: const Text(
                              'This Week',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      top: 16,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x99121116),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 0.6,
                              ),
                            ),
                            child: Text(
                              'By $creatorName',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    height: 1.16,
                                    letterSpacing: -0.35,
                                  ),
                                ),
                                if (tip.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    tip,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.86,
                                      ),
                                      fontSize: 13.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ClipOval(
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 10,
                                sigmaY: 10,
                              ),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                    width: 0.7,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.open_in_full_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_submitError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 17,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _submitError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.group_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.currentUserId == null
                      ? 'Sign in required before publishing to Friends'
                      : 'Shares with your Friends Circle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: SpringPressable(
                  pressedScale: 0.97,
                  onTap: _isSubmitting
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _step = _ChallengeComposerStep.compose,
                          );
                        },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFE2E2EA)),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: SpringPressable(
                  key: const Key('create_challenge_publish_button'),
                  pressedScale: 0.97,
                  onTap: _isSubmitting ? null : _submit,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.obsidian,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22171216),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.currentUserId == null
                                ? 'Sign In & Publish'
                                : 'Publish Challenge',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<_VaultChallengeRef> userRefs = _collectUserVaultRefs();
    final bool isPreview = _step == _ChallengeComposerStep.preview;

    return Scaffold(
      key: const Key('create_challenge_sheet'),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StudioContentFrame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: Row(
                  children: [
                    _TogetherBackOrb(
                      semanticLabel: isPreview
                          ? 'Back to edit challenge'
                          : 'Close challenge composer',
                      onTap: () {
                        if (isPreview) {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _step = _ChallengeComposerStep.compose,
                          );
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isPreview ? 'Preview Challenge' : 'New Challenge',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    _buildStepIndicator(),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.resolveDuration(
                    context,
                    const Duration(milliseconds: 220),
                  ),
                  switchInCurve: AppMotion.easeOutExpo,
                  child: isPreview
                      ? _buildPreviewStep()
                      : _buildComposeStep(userRefs),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialPairStudyCard extends StatelessWidget {
  const _EditorialPairStudyCard({
    required this.pair,
    required this.onTryRef,
    required this.onTryShot,
    required this.refHeroTag,
    required this.shotHeroTag,
  });

  final MatchedPhotoPair pair;
  final VoidCallback onTryRef;
  final VoidCallback onTryShot;
  final String refHeroTag;
  final String shotHeroTag;

  @override
  Widget build(BuildContext context) {
    final Widget refTile = SpringPressable(
      pressedScale: 0.97,
      onTap: onTryRef,
      child: _StudyHalfTile(
        assetPath: pair.referenceAsset,
        caption: 'REF',
        accent: false,
        heroTag: refHeroTag,
      ),
    );
    final Widget shotTile = SpringPressable(
      pressedScale: 0.97,
      onTap: onTryShot,
      child: _StudyHalfTile(
        assetPath: pair.recreatedAsset,
        caption: 'SHOT',
        accent: true,
        heroTag: shotHeroTag,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 232,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x162E131B),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Expanded(child: refTile),
                const SizedBox(width: 3),
                Expanded(child: shotTile),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pair.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pair.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyHalfTile extends StatelessWidget {
  const _StudyHalfTile({
    required this.assetPath,
    required this.caption,
    required this.accent,
    required this.heroTag,
  });

  final String assetPath;
  final String caption;
  final bool accent;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Hero(
          tag: heroTag,
          createRectTween: (begin, end) => RectTween(begin: begin, end: end),
          child: Image.asset(assetPath, fit: BoxFit.cover, cacheWidth: 460),
        ),
        Positioned(
          left: 10,
          top: 10,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: accent
                      ? Colors.white.withValues(alpha: 0.88)
                      : AppColors.obsidian.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 0.6,
                  ),
                ),
                child: Text(
                  caption,
                  style: AppTypography.monoTelemetry(
                    color: accent ? AppColors.obsidian : Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x78121116),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 0.6,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.open_in_full_rounded,
                  size: 13.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CuratedChallengeCard extends StatelessWidget {
  const _CuratedChallengeCard({
    required this.challenge,
    required this.onShootPressed,
    this.heroTag,
    this.isCompleted = false,
  });

  final DemoChallengeItem challenge;
  final VoidCallback onShootPressed;
  final String? heroTag;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    Widget photo = Image.asset(
      challenge.imageAsset,
      fit: BoxFit.cover,
      cacheWidth: 680,
    );
    if (heroTag != null) {
      photo = Hero(
        tag: heroTag!,
        createRectTween: (begin, end) => RectTween(begin: begin, end: end),
        child: photo,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onShootPressed,
        child: Container(
          height: 286,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [
              BoxShadow(
                color: Color(0x182E131B),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              photo,
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.44, 0.74, 1.0],
                    colors: [
                      Colors.transparent,
                      const Color(0xFF120A0F).withValues(alpha: 0.14),
                      const Color(0xFF120A0F).withValues(alpha: 0.76),
                      const Color(0xFF120A0F).withValues(alpha: 0.94),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x99121116),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 0.6,
                        ),
                      ),
                      child: const Text(
                        'This Week',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (isCompleted)
                Positioned(
                  right: 16,
                  top: 16,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xBD121116),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.studioMint.withValues(alpha: 0.55),
                            width: 0.8,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: AppColors.studioMint,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Shot',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            challenge.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18.5,
                              fontWeight: FontWeight.w700,
                              height: 1.18,
                              letterSpacing: -0.35,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            challenge.tip,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ClipOval(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                              width: 0.7,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildChallengeRefMedia(String source, {required Widget fallback}) {
  final trimmed = source.trim();
  if (trimmed.isEmpty) return fallback;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return Image.network(
      trimmed,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
  if (trimmed.startsWith('assets/')) {
    return Image.asset(
      trimmed,
      fit: BoxFit.cover,
      cacheWidth: 640,
      errorBuilder: (_, _, _) => fallback,
    );
  }
  return Image.file(
    File(trimmed),
    fit: BoxFit.cover,
    cacheWidth: 640,
    errorBuilder: (_, _, _) => fallback,
  );
}

class _LiveChallengeCard extends StatelessWidget {
  const _LiveChallengeCard({
    required this.challenge,
    required this.currentUserId,
  });

  final RecreationChallenge challenge;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final hasImage = challenge.referenceImageUrl.trim().isNotEmpty;
    final initial = challenge.creatorDisplayName.trim().isNotEmpty
        ? challenge.creatorDisplayName.trim()[0].toUpperCase()
        : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.studioBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D2E131B),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: hasImage ? 124 : 56,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  _buildChallengeRefMedia(
                    challenge.referenceImageUrl,
                    fallback: const ColoredBox(color: Color(0xFFE9EAEE)),
                  )
                else
                  const ColoredBox(color: Color(0xFFE9EAEE)),
                if (hasImage)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          const Color(0xFF120A0F).withValues(alpha: 0.56),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  left: 14,
                  bottom: 10,
                  right: 14,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                      decoration: BoxDecoration(
                        color: hasImage
                            ? const Color(0xFF120A0F).withValues(alpha: 0.65)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: hasImage
                              ? Colors.white.withValues(alpha: 0.2)
                              : AppColors.studioBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 11,
                            backgroundColor: const Color(0xFFE9EAEE),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                color: AppColors.obsidian,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              challenge.creatorDisplayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: hasImage
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  challenge.referenceTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (challenge.description != null &&
                    challenge.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    challenge.description!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: SpringPressable(
                    pressedScale: 0.96,
                    onTap: () =>
                        _ChallengeEntriesSheet.show(context, challenge),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppTheme.minTouchTarget,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9EAEE),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Submissions',
                                style: TextStyle(
                                  color: AppColors.obsidian,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.obsidian,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeEntriesSheet extends ConsumerWidget {
  const _ChallengeEntriesSheet({required this.challenge});

  final RecreationChallenge challenge;

  static void show(BuildContext context, RecreationChallenge challenge) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ChallengeEntriesSheet(challenge: challenge),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(challengeEntriesProvider(challenge.id));
    final hasRefImage = challenge.referenceImageUrl.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Row(
                    children: [
                      _TogetherBackOrb(
                        semanticLabel: 'Back to Together',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              challenge.referenceTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'By ${challenge.creatorDisplayName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasRefImage)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        height: 148,
                        child: _buildChallengeRefMedia(
                          challenge.referenceImageUrl,
                          fallback: const ColoredBox(
                            color: Color(0xFFE9EAEE),
                            child: Center(child: Icon(Icons.photo_outlined)),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (challenge.description != null &&
                    challenge.description!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(
                      challenge.description!,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                const Divider(height: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: entriesAsync.when(
                      data: (entries) {
                        if (entries.isEmpty) {
                          return const AppEmptyState(
                            icon: Icons.photo_library_outlined,
                            title: 'No recreations yet',
                            description: 'Be the first photographer to submit a recreation for this prompt.',
                          );
                        }
                        return LayoutBuilder(
                          builder: (context, constraints) => GridView.builder(
                            padding: const EdgeInsets.only(bottom: 24),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:
                                      StudioLayoutMetrics.columnsForWidth(
                                        constraints.maxWidth,
                                        maxColumns: 4,
                                        targetItemWidth: 200,
                                      ),
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.78,
                                ),
                            itemCount: entries.length,
                            itemBuilder: (_, index) {
                              final entry = entries[index];
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child:
                                    entry.recreationImageUrl.startsWith('http')
                                    ? Image.network(
                                        entry.recreationImageUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: AppColors.surfaceSoft,
                                          child: const Icon(
                                            Icons.image_not_supported,
                                          ),
                                        ),
                                      )
                                    : Container(color: AppColors.surfaceSoft),
                              );
                            },
                          ),
                        );
                      },
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.obsidian,
                        ),
                      ),
                      error: (_, _) => const Center(
                        child: Text('Failed to load submissions right now.'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleFeedView extends ConsumerWidget {
  const _CircleFeedView({
    required this.currentUserId,
    required this.currentUserName,
    required this.onOpenPeople,
    required this.onTryReference,
  });

  final String? currentUserId;
  final String currentUserName;
  final VoidCallback onOpenPeople;
  final ValueChanged<_DemoCirclePost> onTryReference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedState = ref.watch(socialFeedNotifierProvider);
    final realPosts = feedState.value ?? const <CloudPost>[];
    final demoCircle = currentUserId != null
        ? ref.watch(_demoCircleProvider)
        : null;

    return RefreshIndicator(
      color: AppColors.obsidian,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(socialFeedNotifierProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.only(
          bottom: AppTheme.floatingNavBottomClearance + 28,
        ),
        children: [
          if (feedState.isLoading &&
              !feedState.hasValue &&
              currentUserId == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppTheme.space32),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.obsidian),
              ),
            )
          else if (feedState.hasError &&
              !feedState.hasValue &&
              currentUserId == null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space20,
                vertical: AppTheme.space12,
              ),
              child: AppErrorView(
                title: 'Could not load circle feed',
                message: 'Check your connection and pull down or tap retry.',
                retryLabel: 'Retry',
                onRetry: () => ref.invalidate(socialFeedNotifierProvider),
              ),
            )
          else if (currentUserId == null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space20,
                vertical: AppTheme.space12,
              ),
              child: AppEmptyState(
                icon: Icons.people_outline_rounded,
                title: 'Private Friends Circle',
                description: 'Sign in to share recreations privately with close friends.',
                actionLabel: 'Sign In',
                onActionPressed: () =>
                    AuthModalSheet.show(context, showReplayOnboarding: false),
              ),
            )
          else if (realPosts.isEmpty && demoCircle != null) ...[
            _FriendsCircleStrip(
              friends: demoCircle.friends,
              pendingCount: demoCircle.pendingRequests.length,
              onOpenPeople: onOpenPeople,
            ),
            const SizedBox(height: 8),
            Column(
              children: demoCircle.posts
                  .map(
                    (post) => _DemoFeedPostCard(
                      post: post,
                      currentUserName: currentUserName,
                      onTryShot: () => onTryReference(post),
                    ),
                  )
                  .toList(),
            ),
          ] else if (realPosts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space20,
                vertical: AppTheme.space12,
              ),
              child: AppEmptyState(
                icon: Icons.photo_library_outlined,
                title: 'No friend recreations yet',
                description: 'Invite a close friend from the People tab to start sharing pairs.',
                actionLabel: 'Open People',
                onActionPressed: onOpenPeople,
              ),
            )
          else
            Column(
              children: realPosts
                  .map(
                    (post) => _ReferenceFeedPostCard(
                      post: post,
                      currentUserId: currentUserId,
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _ReferenceFeedPostCard extends ConsumerStatefulWidget {
  const _ReferenceFeedPostCard({
    required this.post,
    required this.currentUserId,
  });

  final CloudPost post;
  final String? currentUserId;

  @override
  ConsumerState<_ReferenceFeedPostCard> createState() =>
      _ReferenceFeedPostCardState();
}

class _ReferenceFeedPostCardState
    extends ConsumerState<_ReferenceFeedPostCard> {
  bool _showReferencePrimary = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final currentUserId = widget.currentUserId;
    final hasLiked =
        ref
            .watch(
              hasUserLikedProvider((
                postId: post.id,
                userId: currentUserId ?? '',
              )),
            )
            .value ??
        false;
    final commentCount =
        ref.watch(postCommentsProvider(post.id)).value?.length ?? 0;

    final primaryUrl = _showReferencePrimary
        ? post.referenceImageUrl
        : post.recreationImageUrl;
    final pipUrl = _showReferencePrimary
        ? post.recreationImageUrl
        : post.referenceImageUrl;

    final caption = post.caption?.trim() ?? '';

    return Column(
      key: ValueKey('feed_post_${post.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FeedPostHeader(
          leading: _FeedInitialAvatar(
            initial: post.ownerDisplayName.isNotEmpty
                ? post.ownerDisplayName[0].toUpperCase()
                : '?',
          ),
          name: post.ownerDisplayName,
          subtitle: _formatTime(post.createdAt),
          trailing: PopupMenuButton<String>(
            tooltip: 'Post options',
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_horiz_rounded,
              size: 20,
              color: _kTogetherMuted,
            ),
            onSelected: (val) => _handleMenuAction(context, ref, val),
            itemBuilder: (_) => [
              if (currentUserId != null && currentUserId == post.ownerId)
                const PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete Post',
                    style: TextStyle(color: AppColors.error),
                  ),
                )
              else ...[
                const PopupMenuItem(
                  value: 'report',
                  child: Text('Report Inappropriate'),
                ),
                const PopupMenuItem(
                  value: 'block',
                  child: Text(
                    'Block Creator',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        _FeedPostMedia(
          showingReference: _showReferencePrimary,
          onToggle: () {
            HapticFeedback.selectionClick();
            setState(() => _showReferencePrimary = !_showReferencePrimary);
          },
          primary: primaryUrl.startsWith('http')
              ? Image.network(
                  primaryUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _errorPlaceholder(),
                )
              : _errorPlaceholder(),
          secondary: pipUrl.startsWith('http')
              ? Image.network(
                  pipUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 240,
                  errorBuilder: (_, _, _) => _errorPlaceholder(),
                )
              : _errorPlaceholder(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 16, 0),
          child: _FriendPostActionRow(
            isLiked: hasLiked,
            likeCount: post.likeCount,
            commentCount: commentCount,
            onLike: () {
              if (currentUserId == null) {
                AuthModalSheet.show(context, showReplayOnboarding: false);
                return;
              }
              HapticFeedback.selectionClick();
              ref
                  .read(socialFeedNotifierProvider.notifier)
                  .toggleLike(postId: post.id, userId: currentUserId);
            },
            onComment: () => _CommentsBottomSheet.show(context, post.id),
            onShare: () async {
              HapticFeedback.selectionClick();
              try {
                await SharePlus.instance.share(
                  ShareParams(
                    text:
                        '${post.ownerDisplayName} on Shotti: ${post.caption ?? 'Recreation pair'}',
                  ),
                );
              } catch (_) {}
            },
          ),
        ),
        if (caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: _FeedPostCaption(
              author: post.ownerDisplayName,
              caption: caption,
            ),
          ),
        const _FeedPostDivider(),
      ],
    );
  }

  Widget _errorPlaceholder() {
    return Container(
      color: _kTogetherSurfaceMuted,
      child: const Center(
        child: Icon(Icons.image_outlined, color: _kTogetherMuted, size: 28),
      ),
    );
  }

  Future<void> _handleMenuAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final post = widget.post;
    final currentUserId = widget.currentUserId;
    if (action == 'delete') {
      final confirmed = await showShottiDialog<bool>(
        context: context,
        builder: (dialogCtx) => ShottiDialogCard(
          title: 'Delete post?',
          subtitle:
              'This removes the shared recreation from your Friends Circle.',
          content: const SizedBox.shrink(),
          cancelLabel: 'Cancel',
          onCancel: () => Navigator.of(dialogCtx).pop(false),
          confirmLabel: 'Delete',
          isDestructive: true,
          onConfirm: () => Navigator.of(dialogCtx).pop(true),
        ),
      );
      if (confirmed == true) {
        await ref.read(socialFeedNotifierProvider.notifier).deletePost(post.id);
        if (context.mounted) {
          ShottiToast.show(
            context,
            message: 'Post removed from Friends Circle',
            type: ShottiToastType.info,
          );
        }
      }
    } else if (action == 'report') {
      if (currentUserId == null) {
        AuthModalSheet.show(context, showReplayOnboarding: false);
        return;
      }
      ref
          .read(socialFeedNotifierProvider.notifier)
          .reportPost(
            postId: post.id,
            reporterId: currentUserId,
            reason: 'Inappropriate content',
          );
      ShottiToast.show(
        context,
        message: 'Post reported to moderation',
        type: ShottiToastType.warning,
      );
    } else if (action == 'block') {
      if (currentUserId == null) {
        AuthModalSheet.show(context, showReplayOnboarding: false);
        return;
      }
      ref
          .read(friendshipControllerProvider.notifier)
          .blockUser(userId: currentUserId, targetUserId: post.ownerId);
      ShottiToast.show(
        context,
        message: 'Blocked ${post.ownerDisplayName}',
        type: ShottiToastType.error,
      );
    }
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _FeedPostHeader extends StatelessWidget {
  const _FeedPostHeader({
    required this.leading,
    required this.name,
    required this.subtitle,
    this.trailing,
  });

  final Widget leading;
  final String name;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                    color: _kTogetherInk,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _kTogetherMuted,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _FeedInitialAvatar extends StatelessWidget {
  const _FeedInitialAvatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 17,
      backgroundColor: _kTogetherSurfaceMuted,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _kTogetherInk,
        ),
      ),
    );
  }
}

class _FeedPostMedia extends StatelessWidget {
  const _FeedPostMedia({
    required this.primary,
    required this.secondary,
    required this.showingReference,
    required this.onToggle,
  });

  final Widget primary;
  final Widget secondary;
  final bool showingReference;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                key: const Key('feed_post_primary_switcher'),
                duration: AppMotion.resolveDuration(
                  context,
                  const Duration(milliseconds: 380),
                ),
                switchInCurve: Curves.easeInOutCubic,
                switchOutCurve: Curves.easeInOutCubic,
                transitionBuilder: (child, animation) {
                  if (AppMotion.reduceMotion(context)) return child;
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 1.018,
                        end: 1.0,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<bool>(showingReference),
                  child: SizedBox.expand(child: primary),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Semantics(
                  button: true,
                  label: showingReference
                      ? 'Showing reference, tap to show recreation'
                      : 'Showing recreation, tap to show reference',
                  child: GestureDetector(
                    key: const Key('feed_post_pip_button'),
                    onTap: onToggle,
                    child: Container(
                      width: 56,
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.5),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            secondary,
                            Positioned(
                              left: 5,
                              bottom: 5,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _kTogetherInk.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  showingReference ? 'SHOT' : 'REF',
                                  style: AppTypography.monoTelemetry(
                                    color: Colors.white,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedPostCaption extends StatelessWidget {
  const _FeedPostCaption({required this.author, required this.caption});

  final String author;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$author ',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _kTogetherInk,
            ),
          ),
          TextSpan(
            text: caption,
            style: TextStyle(color: _kTogetherInk.withValues(alpha: 0.82)),
          ),
        ],
        style: const TextStyle(fontSize: 13.5, height: 1.4),
      ),
    );
  }
}

class _FeedPostDivider extends StatelessWidget {
  const _FeedPostDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 14),
      child: Divider(
        height: 1,
        thickness: 1,
        indent: 20,
        endIndent: 20,
        color: _kTogetherHairline,
      ),
    );
  }
}

class _PeopleCircleView extends ConsumerWidget {
  const _PeopleCircleView({
    required this.currentUserId,
    required this.onAddFriendTap,
  });

  final String? currentUserId;
  final VoidCallback onAddFriendTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final realFriends = currentUserId != null
        ? ref.watch(acceptedFriendsProvider(currentUserId!))
        : <Friendship>[];
    final pending = currentUserId != null
        ? ref.watch(pendingRequestsProvider(currentUserId!))
        : <Friendship>[];
    final bool useDemoCircle =
        currentUserId != null && realFriends.isEmpty && pending.isEmpty;
    final demoCircle = useDemoCircle ? ref.watch(_demoCircleProvider) : null;
    final int visiblePendingCount = useDemoCircle
        ? (demoCircle?.pendingRequests.length ?? 0)
        : pending.length;
    final int visibleFriendsCount = useDemoCircle
        ? (demoCircle?.friends.length ?? 0)
        : realFriends.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space24,
        AppTheme.space12,
        AppTheme.space24,
        AppTheme.floatingNavBottomClearance + 28,
      ),
      children: [
        _FriendCodeCard(currentUserId: currentUserId),
        const SizedBox(height: AppTheme.space20),
        const Text(
          'Connect with Friends',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.35,
            color: _kTogetherInk,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Find creators by @username, share your QR code or invite link, or enter a Code.',
          style: TextStyle(fontSize: 13.5, color: _kTogetherMuted, height: 1.4),
        ),
        const SizedBox(height: AppTheme.space16),
        AppButton(
          key: const Key('together_add_friends_button'),
          label: currentUserId == null
              ? 'Sign in to add friends'
              : 'Add Friends',
          icon: currentUserId == null
              ? Icons.login_rounded
              : Icons.person_add_alt_1_rounded,
          variant: AppButtonVariant.primary,
          isFullWidth: true,
          onPressed: onAddFriendTap,
        ),
        const SizedBox(height: AppTheme.space32),
        if (visiblePendingCount > 0) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pending Requests',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.obsidian,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EAEE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  visiblePendingCount > 99 ? '99+' : '$visiblePendingCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.obsidian,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space8),
          if (useDemoCircle && demoCircle != null)
            ...demoCircle.pendingRequests.map(
              (req) => _DemoPendingRequestTile(request: req),
            )
          else
            ...pending.map((req) => _PendingRequestTile(request: req)),
          const SizedBox(height: AppTheme.space20),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                'Your Circle',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (visibleFriendsCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EAEE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  visibleFriendsCount > 99 ? '99+' : '$visibleFriendsCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.space12),
        if (visibleFriendsCount == 0)
          const AppEmptyState(
            icon: Icons.group_outlined,
            title: 'No friends connected yet',
            description: 'Invite a close friend by User ID to share recreation pairs privately.',
            padding: EdgeInsets.symmetric(vertical: AppTheme.space16),
          )
        else if (useDemoCircle && demoCircle != null)
          ...demoCircle.friends.map((friend) => _DemoFriendCard(friend: friend))
        else
          ...realFriends.map(
            (f) => _FriendCard(friendship: f, currentUserId: currentUserId!),
          ),
      ],
    );
  }
}

class _FriendCodeCard extends StatelessWidget {
  const _FriendCodeCard({required this.currentUserId});

  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final bool signedIn = currentUserId != null;
    final String? code = signedIn ? _demoFriendCodeFor(currentUserId!) : null;

    return Container(
      key: const Key('friends_invites_code_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kTogetherHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your Code',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _kTogetherInk,
                  ),
                ),
              ),
              if (signedIn)
                Material(
                  color: _kTogetherSurfaceMuted,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: IconButton(
                    key: const Key('together_show_qr_button'),
                    tooltip: 'Show QR code',
                    onPressed: () => _showQrCodeDialog(
                      context,
                      code: code!,
                      userId: currentUserId!,
                    ),
                    icon: const Icon(
                      Icons.qr_code_2_rounded,
                      size: 22,
                      color: _kTogetherInk,
                    ),
                  ),
                ),
            ],
          ),
          if (!signedIn) ...[
            const SizedBox(height: 6),
            const Text(
              'Sign in to get your Code and QR.',
              style: TextStyle(fontSize: 13, color: _kTogetherMuted),
            ),
          ] else ...[
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    code!,
                    style: AppTypography.monoTelemetry(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: _kTogetherInk,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('together_copy_code_button'),
                  tooltip: 'Copy Code',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ShottiToast.show(
                      context,
                      message: 'Copied Code $code',
                      type: ShottiToastType.success,
                    );
                  },
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: _kTogetherInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'User ID',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          color: _kTogetherMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      SelectableText(
                        currentUserId!,
                        style: AppTypography.monoTelemetry(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _kTogetherInk,
                        ).copyWith(height: 1.35),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('together_copy_user_id_button'),
                  tooltip: 'Copy User ID',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: currentUserId!));
                    ShottiToast.show(
                      context,
                      message: 'Copied User ID',
                      type: ShottiToastType.success,
                    );
                  },
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: _kTogetherInk,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> _showQrCodeDialog(
  BuildContext context, {
  required String code,
  required String userId,
}) {
  return showShottiDialog<void>(
    context: context,
    builder: (dialogCtx) => _TogetherQrDialog(code: code, userId: userId),
  );
}

class _TogetherQrDialog extends StatelessWidget {
  const _TogetherQrDialog({required this.code, required this.userId});

  final String code;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: SizedBox(
            width: double.infinity,
            child: Container(
              key: const Key('together_qr_dialog'),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24171216),
                    blurRadius: 32,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your QR Code',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.35,
                            color: _kTogetherInk,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('together_qr_dialog_close_button'),
                        tooltip: 'Close QR code',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _kTogetherMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _kTogetherSurfaceMuted,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: SizedBox(
                        width: 180,
                        height: 180,
                        child: CustomPaint(
                          painter: _DemoQrPainter(seedText: userId),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      code,
                      textAlign: TextAlign.center,
                      style: AppTypography.monoTelemetry(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: _kTogetherInk,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Show this QR code or share your Code so friends can connect with you on Shotti.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: _kTogetherMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppButton(
                    key: const Key('together_qr_share_button'),
                    label: 'Share Code',
                    icon: Icons.ios_share_rounded,
                    variant: AppButtonVariant.primary,
                    isFullWidth: true,
                    onPressed: () async {
                      HapticFeedback.selectionClick();
                      try {
                        await SharePlus.instance.share(
                          ShareParams(text: 'Add me on Shotti with Code $code'),
                        );
                      } catch (_) {
                        Clipboard.setData(ClipboardData(text: code));
                        if (context.mounted) {
                          ShottiToast.show(
                            context,
                            message: 'Copied Code $code',
                            type: ShottiToastType.info,
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    key: const Key('together_qr_copy_button'),
                    label: 'Copy Code',
                    icon: Icons.copy_rounded,
                    variant: AppButtonVariant.neutral,
                    isFullWidth: true,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ShottiToast.show(
                        context,
                        message: 'Copied Code $code',
                        type: ShottiToastType.success,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoDirectoryEntry {
  const _DemoDirectoryEntry({
    required this.friend,
    required this.specialty,
    required this.friendCode,
  });

  final _DemoCircleFriend friend;
  final String specialty;
  final String friendCode;
}

const List<_DemoDirectoryEntry> _demoDirectoryProfiles = [
  _DemoDirectoryEntry(
    friend: _DemoCircleFriend(
      id: 'demo_lena',
      name: 'Lena Navarro',
      handle: '@lena.gold',
      avatarAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
      activityLabel: 'Golden hour portraits',
    ),
    specialty: 'Golden hour & window light',
    friendCode: 'SH-LENA',
  ),
  _DemoDirectoryEntry(
    friend: _DemoCircleFriend(
      id: 'demo_mateo',
      name: 'Mateo Lim',
      handle: '@mateo.films',
      avatarAsset: 'assets/demo_gallery/demo_neon_street.jpg',
      activityLabel: 'Night street studies',
    ),
    specialty: 'Neon symmetry & architecture',
    friendCode: 'SH-MATEO',
  ),
  _DemoDirectoryEntry(
    friend: _DemoCircleFriend(
      id: 'demo_sora',
      name: 'Sora Takahashi',
      handle: '@sora.frames',
      avatarAsset: 'assets/demo_gallery/demo_pastel_clouds.jpg',
      activityLabel: 'Pastel minimalism',
    ),
    specialty: 'Sky palettes & still life',
    friendCode: 'SH-SORA',
  ),
  _DemoDirectoryEntry(
    friend: _DemoCircleFriend(
      id: 'demo_noah',
      name: 'Noah Velasco',
      handle: '@noah.aperture',
      avatarAsset: 'assets/demo_gallery/demo_headphones_portrait.jpg',
      activityLabel: 'Editorial portraits',
    ),
    specialty: 'Candid poses & framing',
    friendCode: 'SH-NOAH',
  ),
  _DemoDirectoryEntry(
    friend: _DemoCircleFriend(
      id: 'demo_chloe',
      name: 'Chloe Bautista',
      handle: '@chloe.analog',
      avatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      activityLabel: 'Warm garden light',
    ),
    specialty: 'Outdoor botanicals',
    friendCode: 'SH-CHLOE',
  ),
];

String _demoFriendCodeFor(String uid) {
  final cleaned = uid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
  if (cleaned.length >= 6) {
    return 'SH-${cleaned.substring(0, 6)}';
  }
  return 'SH-${cleaned.padRight(6, '7')}';
}

enum _AddFriendMethod {
  username('@username'),
  qr('QR'),
  link('Link'),
  code('Code');

  const _AddFriendMethod(this.label);
  final String label;
}

void _showAddFriendsSheet(
  BuildContext context,
  WidgetRef ref,
  String currentUserId,
) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddFriendsSheet(currentUserId: currentUserId),
  );
}

class _AddFriendsSheet extends ConsumerStatefulWidget {
  const _AddFriendsSheet({required this.currentUserId});

  final String currentUserId;

  @override
  ConsumerState<_AddFriendsSheet> createState() => _AddFriendsSheetState();
}

class _AddFriendsSheetState extends ConsumerState<_AddFriendsSheet> {
  _AddFriendMethod _method = _AddFriendMethod.username;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _addDirectoryFriend(_DemoDirectoryEntry entry) {
    HapticFeedback.selectionClick();
    ref.read(_demoCircleProvider.notifier).addDemoFriend(entry.friend);
    ShottiToast.show(
      context,
      message: 'Added ${entry.friend.handle} to Your Circle',
      type: ShottiToastType.success,
    );
  }

  Future<void> _submitCodeOrUserId([String? explicitInput]) async {
    final input = (explicitInput ?? _codeController.text).trim();
    if (input.isEmpty) return;

    final upper = input.toUpperCase();
    for (final entry in _demoDirectoryProfiles) {
      if (entry.friendCode.toUpperCase() == upper ||
          entry.friend.handle.toUpperCase() == upper) {
        _addDirectoryFriend(entry);
        _codeController.clear();
        return;
      }
    }

    // Raw Firebase User ID fallback preserved for existing direct ID requests
    final currentUser = ref.read(authNotifierProvider).value;
    try {
      await ref
          .read(friendshipControllerProvider.notifier)
          .sendRequest(
            senderId: widget.currentUserId,
            senderDisplayName: currentUser?.effectiveName ?? 'Photographer',
            receiverId: input,
            receiverDisplayName: 'Photographer $input',
          );
      if (!mounted) return;
      _codeController.clear();
      ShottiToast.show(
        context,
        message: 'Friend request sent',
        type: ShottiToastType.success,
      );
    } catch (_) {
      if (!mounted) return;
      ShottiToast.show(
        context,
        message: 'Friend code not recognized. Try a SH- code or User ID.',
        type: ShottiToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final demoState = ref.watch(_demoCircleProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final myCode = _demoFriendCodeFor(widget.currentUserId);
    final myUser = ref.watch(authNotifierProvider).value;
    final handleSlug = (myUser?.effectiveName ?? 'shotti.user')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    final inviteUrl =
        'https://shotti.app/invite/${handleSlug.isEmpty ? 'creator' : handleSlug}?code=$myCode';

    // Fixed sheet height keeps every method tab visually stable; it only
    // shrinks when the keyboard reduces the available viewport.
    final double targetHeight = screenH * 0.82;
    final double availableHeight = screenH - bottomInset;
    final double sheetHeight = targetHeight < availableHeight
        ? targetHeight
        : availableHeight;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        key: const Key('add_friends_sheet'),
        height: sheetHeight,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8D8DF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add Friends',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: _kTogetherInk,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _kTogetherMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LiquidRubberSwitcher<_AddFriendMethod>(
                    selectedValue: _method,
                    height: 48,
                    onChanged: (next) => setState(() => _method = next),
                    items: [
                      for (final m in _AddFriendMethod.values)
                        LiquidSegmentItem(
                          key: Key('add_friend_tab_${m.name}'),
                          value: m,
                          label: m.label,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    child: switch (_method) {
                      _AddFriendMethod.username => _buildUsernameTab(demoState),
                      _AddFriendMethod.qr => _buildQrTab(myCode),
                      _AddFriendMethod.link => _buildInviteLinkTab(inviteUrl),
                      _AddFriendMethod.code => _buildFriendCodeTab(myCode),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUsernameTab(_DemoCircleState demoState) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _demoDirectoryProfiles.where((entry) {
      if (q.isEmpty) return true;
      return entry.friend.handle.toLowerCase().contains(q) ||
          entry.friend.name.toLowerCase().contains(q) ||
          entry.specialty.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kTogetherHairline),
          ),
          child: TextField(
            key: const Key('add_friends_username_search'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search @username or name...',
              hintStyle: const TextStyle(
                color: _kTogetherMuted,
                fontSize: 13.5,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: const Icon(
                Icons.alternate_email_rounded,
                size: 19,
                color: _kTogetherMuted,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: _kTogetherMuted,
                      ),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const AppEmptyState(
            icon: Icons.person_search_rounded,
            title: 'No matching creators',
            description:
                'Try searching for @lena, @mateo, @sora, @noah, or @chloe.',
            padding: EdgeInsets.symmetric(vertical: 20),
          )
        else
          for (int i = 0; i < filtered.length; i++) ...[
            Builder(
              builder: (context) {
                final entry = filtered[i];
                final isAdded = demoState.friends.any(
                  (f) => f.id == entry.friend.id,
                );
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: _kTogetherSurfaceMuted,
                        backgroundImage: AssetImage(entry.friend.avatarAsset),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.friend.name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: _kTogetherInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              entry.friend.handle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _kTogetherMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              entry.specialty,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color: _kTogetherMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SpringPressable(
                        key: Key('add_friend_dir_${entry.friend.id}'),
                        pressedScale: 0.94,
                        onTap: isAdded
                            ? null
                            : () => _addDirectoryFriend(entry),
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 76,
                            minHeight: 44,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isAdded
                                ? _kTogetherSurfaceMuted
                                : _kTogetherInk,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isAdded ? 'Added' : 'Add',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isAdded ? _kTogetherMuted : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (i < filtered.length - 1)
              const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
          ],
      ],
    );
  }

  Widget _buildQrTab(String myCode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kTogetherHairline),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _kTogetherSurfaceMuted,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: SizedBox(
                  width: 156,
                  height: 156,
                  child: CustomPaint(
                    painter: _DemoQrPainter(seedText: widget.currentUserId),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SelectableText(
                myCode,
                textAlign: TextAlign.center,
                style: AppTypography.monoTelemetry(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: _kTogetherInk,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Show this QR code or share your Code so friends can connect with you on Shotti.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: _kTogetherMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          key: const Key('add_friends_copy_qr_code_button'),
          label: 'Copy Code',
          icon: Icons.copy_rounded,
          variant: AppButtonVariant.primary,
          isFullWidth: true,
          onPressed: () {
            HapticFeedback.selectionClick();
            Clipboard.setData(ClipboardData(text: myCode));
            ShottiToast.show(
              context,
              message: 'Copied Code $myCode',
              type: ShottiToastType.success,
            );
          },
        ),
        const SizedBox(height: 10),
        AppButton(
          key: const Key('add_friends_share_qr_code_button'),
          label: 'Share Code',
          icon: Icons.ios_share_rounded,
          variant: AppButtonVariant.neutral,
          isFullWidth: true,
          onPressed: () async {
            HapticFeedback.selectionClick();
            try {
              await SharePlus.instance.share(
                ShareParams(text: 'Add me on Shotti with Code $myCode'),
              );
            } catch (_) {
              Clipboard.setData(ClipboardData(text: myCode));
              if (!mounted) return;
              ShottiToast.show(
                context,
                message: 'Copied Code $myCode',
                type: ShottiToastType.info,
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildInviteLinkTab(String inviteUrl) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kTogetherHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Personal Invitation Link',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _kTogetherInk,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Share this link in any chat so friends can join your private recreation circle.',
            style: TextStyle(fontSize: 13, height: 1.4, color: _kTogetherMuted),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _kTogetherSurfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              inviteUrl,
              style: AppTypography.monoTelemetry(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _kTogetherInk,
              ).copyWith(height: 1.35),
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            key: const Key('add_friends_share_link_button'),
            label: 'Share Invite',
            icon: Icons.ios_share_rounded,
            variant: AppButtonVariant.primary,
            isFullWidth: true,
            onPressed: () async {
              HapticFeedback.selectionClick();
              try {
                await SharePlus.instance.share(
                  ShareParams(
                    text: 'Recreate photos with me on Shotti: $inviteUrl',
                  ),
                );
              } catch (_) {
                if (!mounted) return;
                Clipboard.setData(ClipboardData(text: inviteUrl));
                ShottiToast.show(
                  context,
                  message: 'Invitation link copied to share',
                  type: ShottiToastType.info,
                );
              }
            },
          ),
          const SizedBox(height: 10),
          AppButton(
            key: const Key('add_friends_copy_link_button'),
            label: 'Copy Link',
            icon: Icons.copy_rounded,
            variant: AppButtonVariant.neutral,
            isFullWidth: true,
            onPressed: () {
              HapticFeedback.selectionClick();
              Clipboard.setData(ClipboardData(text: inviteUrl));
              ShottiToast.show(
                context,
                message: 'Invitation link copied',
                type: ShottiToastType.success,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFriendCodeTab(String myCode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kTogetherHairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Code',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _kTogetherMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(
                      myCode,
                      style: AppTypography.monoTelemetry(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kTogetherInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: 'Copy',
                variant: AppButtonVariant.neutral,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  Clipboard.setData(ClipboardData(text: myCode));
                  ShottiToast.show(
                    context,
                    message: 'Copied $myCode',
                    type: ShottiToastType.success,
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kTogetherHairline),
          ),
          child: TextField(
            key: const Key('add_friends_code_input'),
            controller: _codeController,
            textInputAction: TextInputAction.send,
            onSubmitted: _submitCodeOrUserId,
            decoration: const InputDecoration(
              hintText: 'Enter Code (e.g. SH-LENA) or User ID',
              hintStyle: TextStyle(color: _kTogetherMuted, fontSize: 13),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: Icon(
                Icons.tag_rounded,
                size: 19,
                color: _kTogetherMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in _demoDirectoryProfiles.take(3))
              ActionChip(
                backgroundColor: _kTogetherSurfaceMuted,
                side: const BorderSide(color: _kTogetherHairline),
                label: Text(
                  entry.friendCode,
                  style: AppTypography.monoTelemetry(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _kTogetherInk,
                  ),
                ),
                onPressed: () {
                  _codeController.text = entry.friendCode;
                  unawaited(_submitCodeOrUserId(entry.friendCode));
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        AppButton(
          key: const Key('add_friends_code_submit_button'),
          label: 'Connect with Code',
          variant: AppButtonVariant.primary,
          isFullWidth: true,
          onPressed: _submitCodeOrUserId,
        ),
      ],
    );
  }
}

class _DemoQrPainter extends CustomPainter {
  const _DemoQrPainter({required this.seedText});

  final String seedText;

  @override
  void paint(Canvas canvas, Size size) {
    const int grid = 15;
    final double cell = size.width / grid;
    final Paint darkPaint = Paint()..color = AppColors.obsidian;
    final Paint accentPaint = Paint()..color = AppColors.obsidian;

    bool inFinder(int r, int c) {
      return (r < 5 && c < 5) ||
          (r < 5 && c >= grid - 5) ||
          (r >= grid - 5 && c < 5);
    }

    int hash = 2166136261;
    for (final unit in seedText.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (int r = 0; r < grid; r++) {
      for (int c = 0; c < grid; c++) {
        if (inFinder(r, c)) {
          final int lr = r >= grid - 5 ? r - (grid - 5) : r;
          final int lc = c >= grid - 5 ? c - (grid - 5) : c;
          final bool outer = lr == 0 || lr == 4 || lc == 0 || lc == 4;
          final bool center = lr == 2 && lc == 2;
          if (outer || center) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(
                  c * cell + 0.5,
                  r * cell + 0.5,
                  cell - 1,
                  cell - 1,
                ),
                const Radius.circular(2),
              ),
              center ? accentPaint : darkPaint,
            );
          }
          continue;
        }
        final int v = ((hash ^ (r * 31 + c * 17)) * 2654435761) & 0xFFFF;
        if (v % 11 < 5) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cell + 1, r * cell + 1, cell - 2, cell - 2),
              const Radius.circular(2.5),
            ),
            darkPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DemoQrPainter oldDelegate) =>
      oldDelegate.seedText != seedText;
}

class _PendingActionButton extends StatelessWidget {
  const _PendingActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 32,
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        fixedSize: const Size(52, 52),
        minimumSize: const Size(52, 52),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
      ),
      icon: Icon(icon),
    );
  }
}

class _PendingRequestTile extends ConsumerWidget {
  const _PendingRequestTile({required this.request});

  final Friendship request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trimmedName = request.senderDisplayName.trim();
    final initial = trimmedName.isNotEmpty ? trimmedName[0].toUpperCase() : '?';

    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: _kTogetherSurfaceMuted,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _kTogetherInk,
              ),
            ),
          ),
          title: Text(
            request.senderDisplayName,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: const Text(
            'wants to be recreation friends',
            style: TextStyle(fontSize: 12, color: _kTogetherMuted),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PendingActionButton(
                key: Key('pending_accept_${request.id}'),
                icon: Icons.check_rounded,
                tooltip: 'Accept',
                backgroundColor: AppColors.success,
                onPressed: () async {
                  await ref
                      .read(friendshipControllerProvider.notifier)
                      .acceptRequest(request.id);
                  if (context.mounted) {
                    ShottiToast.show(
                      context,
                      message: 'Added ${request.senderDisplayName} to Friends',
                      type: ShottiToastType.success,
                    );
                  }
                },
              ),
              const SizedBox(width: 8),
              _PendingActionButton(
                key: Key('pending_decline_${request.id}'),
                icon: Icons.close_rounded,
                tooltip: 'Decline',
                backgroundColor: AppColors.error,
                onPressed: () => ref
                    .read(friendshipControllerProvider.notifier)
                    .declineRequest(request.id),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
      ],
    );
  }
}

class _FriendCard extends ConsumerWidget {
  const _FriendCard({required this.friendship, required this.currentUserId});

  final Friendship friendship;
  final String currentUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final otherName = friendship.senderId == currentUserId
        ? friendship.receiverDisplayName
        : friendship.senderDisplayName;
    final otherId = friendship.senderId == currentUserId
        ? friendship.receiverId
        : friendship.senderId;

    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: _kTogetherSurfaceMuted,
            child: Text(
              otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _kTogetherInk,
              ),
            ),
          ),
          title: Text(
            otherName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Sharing enabled with this friend',
            style: TextStyle(fontSize: 12, color: _kTogetherMuted),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) async {
              if (val == 'block') {
                final bool? confirmed = await showShottiDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => ShottiDialogCard(
                    title: 'Block $otherName?',
                    subtitle: 'They will be removed from your Friends Circle and cannot send requests.',
                    cancelLabel: 'Cancel',
                    onCancel: () => Navigator.of(dialogCtx).pop(false),
                    confirmLabel: 'Block',
                    isDestructive: true,
                    onConfirm: () => Navigator.of(dialogCtx).pop(true),
                  ),
                );
                if (confirmed != true) return;
                await ref
                    .read(friendshipControllerProvider.notifier)
                    .blockUser(userId: currentUserId, targetUserId: otherId);
                if (context.mounted) {
                  ShottiToast.show(
                    context,
                    message: 'Blocked $otherName',
                    type: ShottiToastType.error,
                  );
                }
              } else if (val == 'remove') {
                final bool? confirmed = await showShottiDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => ShottiDialogCard(
                    title: 'Remove $otherName?',
                    subtitle:
                        'You will stop seeing each other in Friends Circle.',
                    cancelLabel: 'Cancel',
                    onCancel: () => Navigator.of(dialogCtx).pop(false),
                    confirmLabel: 'Remove',
                    isDestructive: true,
                    onConfirm: () => Navigator.of(dialogCtx).pop(true),
                  ),
                );
                if (confirmed != true) return;
                await ref
                    .read(friendshipControllerProvider.notifier)
                    .declineRequest(friendship.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'remove', child: Text('Remove Friend')),
              PopupMenuItem(
                value: 'block',
                child: Text(
                  'Block User',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
      ],
    );
  }
}

class _CommentsBottomSheet extends ConsumerStatefulWidget {
  const _CommentsBottomSheet({required this.postId});

  final String postId;

  static void show(BuildContext context, String postId) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CommentsBottomSheet(postId: postId),
    );
  }

  @override
  ConsumerState<_CommentsBottomSheet> createState() =>
      _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends ConsumerState<_CommentsBottomSheet> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(postCommentsProvider(widget.postId));
    final currentUser = ref.watch(authNotifierProvider).value;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxAllowedHeight = MediaQuery.sizeOf(context).height * 0.88;
    final sheetHeight = (460.0 + bottomInset).clamp(280.0, maxAllowedHeight);

    return Container(
      height: sheetHeight,
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              'Comments & Framing Tips',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: AppTheme.space24),
            Expanded(
              child: commentsAsync.when(
                data: (comments) {
                  if (comments.isEmpty) {
                    return const Center(
                      child: Text(
                        'No comments yet. Share a helpful framing tip.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: comments.length,
                    itemBuilder: (_, index) {
                      final c = comments[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: const Color(0xFFE9EAEE),
                              child: Text(
                                c.authorDisplayName.isNotEmpty
                                    ? c.authorDisplayName[0]
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.obsidian,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.authorDisplayName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    c.content,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.obsidian),
                ),
                error: (_, _) =>
                    const Center(child: Text('Unable to load comments')),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: currentUser != null
                          ? 'Add a tip or note...'
                          : 'Sign in to comment',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Send comment',
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.obsidian,
                  ),
                  onPressed: () async {
                    if (currentUser == null) {
                      AuthModalSheet.show(context, showReplayOnboarding: false);
                      return;
                    }
                    final text = _commentController.text.trim();
                    if (text.isNotEmpty) {
                      _commentController.clear();
                      await ref
                          .read(socialFeedNotifierProvider.notifier)
                          .addComment(
                            postId: widget.postId,
                            authorId: currentUser.uid,
                            authorDisplayName: currentUser.effectiveName,
                            content: text,
                          );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _SoftSocialIconKind { heart, comment, share }

class _FriendPostActionRow extends StatelessWidget {
  const _FriendPostActionRow({
    required this.isLiked,
    required this.likeCount,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });

  final bool isLiked;
  final int likeCount;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 4,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ActionMetricButton(
                kind: _SoftSocialIconKind.heart,
                isActive: isLiked,
                count: likeCount,
                iconColor: isLiked ? AppColors.obsidian : AppColors.textPrimary,
                countColor: isLiked
                    ? AppColors.obsidian
                    : AppColors.textSecondary,
                semanticLabel: isLiked
                    ? 'Unlike post, $likeCount'
                    : 'Like post, $likeCount',
                onPressed: onLike,
              ),
              _ActionMetricButton(
                kind: _SoftSocialIconKind.comment,
                isActive: false,
                count: commentCount,
                iconColor: AppColors.textPrimary,
                countColor: AppColors.textSecondary,
                semanticLabel: 'Comments, $commentCount',
                onPressed: onComment,
              ),
              _ActionMetricButton(
                kind: _SoftSocialIconKind.share,
                isActive: false,
                count: null,
                iconColor: AppColors.textPrimary,
                countColor: AppColors.textSecondary,
                semanticLabel: 'Share recreation pair',
                onPressed: onShare,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionMetricButton extends StatelessWidget {
  const _ActionMetricButton({
    required this.kind,
    required this.isActive,
    required this.count,
    required this.iconColor,
    required this.countColor,
    required this.semanticLabel,
    required this.onPressed,
  });

  final _SoftSocialIconKind kind;
  final bool isActive;
  final int? count;
  final Color iconColor;
  final Color countColor;
  final String semanticLabel;
  final VoidCallback onPressed;

  String _formatCount(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppTheme.minTouchTarget,
            minWidth: AppTheme.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(24, 24),
                  painter: _SoftSocialIconPainter(
                    kind: kind,
                    color: iconColor,
                    isActive: isActive,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 2.5),
                  Text(
                    _formatCount(count!),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: countColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftSocialIconPainter extends CustomPainter {
  const _SoftSocialIconPainter({
    required this.kind,
    required this.color,
    required this.isActive,
  });

  final _SoftSocialIconKind kind;
  final Color color;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (kind) {
      case _SoftSocialIconKind.heart:
        final path = Path()
          ..moveTo(12.0, 7.8)
          ..cubicTo(10.6, 4.7, 5.8, 4.4, 4.2, 7.6)
          ..cubicTo(2.7, 10.6, 4.4, 14.7, 10.2, 18.8)
          ..quadraticBezierTo(12.0, 20.1, 13.8, 18.8)
          ..cubicTo(19.6, 14.7, 21.3, 10.6, 19.8, 7.6)
          ..cubicTo(18.2, 4.4, 13.4, 4.7, 12.0, 7.8)
          ..close();
        if (isActive) {
          canvas.drawPath(path, fillPaint);
        }
        canvas.drawPath(path, strokePaint);

      case _SoftSocialIconKind.comment:
        final rect = Rect.fromCircle(
          center: const Offset(12, 11.7),
          radius: 8.1,
        );
        final path = Path()
          ..moveTo(5.6, 16.6)
          ..arcTo(rect, 2.49, 5.72, false)
          ..quadraticBezierTo(7.1, 19.8, 5.4, 19.4)
          ..quadraticBezierTo(4.7, 19.1, 5.6, 16.6)
          ..close();
        canvas.drawPath(path, strokePaint);

      case _SoftSocialIconKind.share:
        final circleRect = Rect.fromCircle(
          center: const Offset(12, 12),
          radius: 7.6,
        );
        canvas.drawArc(circleRect, 3.44, 2.50, false, strokePaint);
        final topArrow = Path()
          ..moveTo(16.2, 8.2)
          ..quadraticBezierTo(18.4, 9.6, 19.1, 9.4)
          ..quadraticBezierTo(19.8, 8.8, 20.6, 6.9);
        canvas.drawPath(topArrow, strokePaint);

        canvas.drawArc(circleRect, 0.30, 2.50, false, strokePaint);
        final bottomArrow = Path()
          ..moveTo(7.8, 15.8)
          ..quadraticBezierTo(5.6, 14.4, 4.9, 14.6)
          ..quadraticBezierTo(4.2, 15.2, 3.4, 17.1);
        canvas.drawPath(bottomArrow, strokePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SoftSocialIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.isActive != isActive;
}

class _ChallengePhotoFullScreenViewer extends StatefulWidget {
  const _ChallengePhotoFullScreenViewer({
    required this.path,
    required this.isAsset,
    required this.title,
  });

  final String path;
  final bool isAsset;
  final String title;

  @override
  State<_ChallengePhotoFullScreenViewer> createState() =>
      _ChallengePhotoFullScreenViewerState();
}

class _ChallengePhotoFullScreenViewerState
    extends State<_ChallengePhotoFullScreenViewer> {
  double _dragOffsetY = 0.0;

  @override
  Widget build(BuildContext context) {
    final double dragProgress = (_dragOffsetY / 260.0).clamp(0.0, 1.0);
    final double bgAlpha = (1.0 - dragProgress * 0.6).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF09090B).withValues(alpha: bgAlpha),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: (details) {
          setState(() {
            _dragOffsetY = (_dragOffsetY + details.delta.dy).clamp(0.0, 260.0);
          });
        },
        onVerticalDragEnd: (details) {
          final double velocity = details.primaryVelocity ?? 0.0;
          if (_dragOffsetY > 80.0 || velocity > 600.0) {
            Navigator.of(context).pop();
          } else {
            setState(() => _dragOffsetY = 0.0);
          }
        },
        child: Transform.translate(
          offset: Offset(0, _dragOffsetY * 0.85),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: widget.isAsset
                      ? Image.asset(
                          widget.path,
                          fit: BoxFit.contain,
                          cacheWidth: 1440,
                        )
                      : Image.file(
                          File(widget.path),
                          fit: BoxFit.contain,
                          cacheWidth: 1440,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.broken_image_outlined,
                            size: 48,
                            color: Colors.white54,
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        if (widget.title.trim().isNotEmpty)
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        const SizedBox(width: 12),
                        Semantics(
                          button: true,
                          label: 'Close full screen preview',
                          child: SpringPressable(
                            pressedScale: 0.92,
                            onTap: () => Navigator.of(context).pop(),
                            child: ClipOval(
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(
                                  sigmaX: 12,
                                  sigmaY: 12,
                                ),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0x99121116),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      width: 0.7,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoCircleFriend {
  const _DemoCircleFriend({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarAsset,
    required this.activityLabel,
  });

  final String id;
  final String name;
  final String handle;
  final String avatarAsset;
  final String activityLabel;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'handle': handle,
    'avatarAsset': avatarAsset,
    'activityLabel': activityLabel,
  };

  factory _DemoCircleFriend.fromJson(Map<String, dynamic> json) {
    return _DemoCircleFriend(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      handle: json['handle'] as String? ?? '',
      avatarAsset: json['avatarAsset'] as String? ?? '',
      activityLabel: json['activityLabel'] as String? ?? '',
    );
  }
}

class _DemoCircleComment {
  const _DemoCircleComment({
    required this.authorName,
    required this.text,
    required this.timeLabel,
  });

  final String authorName;
  final String text;
  final String timeLabel;

  Map<String, dynamic> toJson() => {
    'authorName': authorName,
    'text': text,
    'timeLabel': timeLabel,
  };

  factory _DemoCircleComment.fromJson(Map<String, dynamic> json) {
    return _DemoCircleComment(
      authorName: json['authorName'] as String? ?? '',
      text: json['text'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
    );
  }
}

class _DemoCirclePost {
  const _DemoCirclePost({
    required this.id,
    required this.title,
    required this.friendName,
    required this.friendAvatarAsset,
    required this.timeLabel,
    required this.referenceAsset,
    required this.recreationAsset,
    required this.caption,
    required this.likeCount,
    required this.isLiked,
    required this.comments,
  });

  final String id;
  final String title;
  final String friendName;
  final String friendAvatarAsset;
  final String timeLabel;
  final String referenceAsset;
  final String recreationAsset;
  final String caption;
  final int likeCount;
  final bool isLiked;
  final List<_DemoCircleComment> comments;

  _DemoCirclePost copyWith({
    int? likeCount,
    bool? isLiked,
    List<_DemoCircleComment>? comments,
  }) {
    return _DemoCirclePost(
      id: id,
      title: title,
      friendName: friendName,
      friendAvatarAsset: friendAvatarAsset,
      timeLabel: timeLabel,
      referenceAsset: referenceAsset,
      recreationAsset: recreationAsset,
      caption: caption,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      comments: comments ?? this.comments,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'friendName': friendName,
    'friendAvatarAsset': friendAvatarAsset,
    'timeLabel': timeLabel,
    'referenceAsset': referenceAsset,
    'recreationAsset': recreationAsset,
    'caption': caption,
    'likeCount': likeCount,
    'isLiked': isLiked,
    'comments': [for (final c in comments) c.toJson()],
  };

  factory _DemoCirclePost.fromJson(Map<String, dynamic> json) {
    final rawComments = json['comments'] as List<dynamic>? ?? const [];
    return _DemoCirclePost(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      friendName: json['friendName'] as String? ?? '',
      friendAvatarAsset: json['friendAvatarAsset'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      referenceAsset: json['referenceAsset'] as String? ?? '',
      recreationAsset: json['recreationAsset'] as String? ?? '',
      caption: json['caption'] as String? ?? '',
      likeCount: json['likeCount'] as int? ?? 0,
      isLiked: json['isLiked'] as bool? ?? false,
      comments: [
        for (final item in rawComments)
          if (item is Map<String, dynamic>) _DemoCircleComment.fromJson(item),
      ],
    );
  }
}

class _DemoCircleState {
  const _DemoCircleState({
    required this.friends,
    required this.pendingRequests,
    required this.posts,
  });

  final List<_DemoCircleFriend> friends;
  final List<_DemoCircleFriend> pendingRequests;
  final List<_DemoCirclePost> posts;

  _DemoCircleState copyWith({
    List<_DemoCircleFriend>? friends,
    List<_DemoCircleFriend>? pendingRequests,
    List<_DemoCirclePost>? posts,
  }) {
    return _DemoCircleState(
      friends: friends ?? this.friends,
      pendingRequests: pendingRequests ?? this.pendingRequests,
      posts: posts ?? this.posts,
    );
  }

  Map<String, dynamic> toJson() => {
    'friends': [for (final f in friends) f.toJson()],
    'pendingRequests': [for (final r in pendingRequests) r.toJson()],
    'posts': [for (final p in posts) p.toJson()],
  };

  factory _DemoCircleState.fromJson(Map<String, dynamic> json) {
    final rawFriends = json['friends'] as List<dynamic>? ?? const [];
    final rawPending = json['pendingRequests'] as List<dynamic>? ?? const [];
    final rawPosts = json['posts'] as List<dynamic>? ?? const [];
    return _DemoCircleState(
      friends: [
        for (final f in rawFriends)
          if (f is Map<String, dynamic>) _DemoCircleFriend.fromJson(f),
      ],
      pendingRequests: [
        for (final r in rawPending)
          if (r is Map<String, dynamic>) _DemoCircleFriend.fromJson(r),
      ],
      posts: [
        for (final p in rawPosts)
          if (p is Map<String, dynamic>) _DemoCirclePost.fromJson(p),
      ],
    );
  }
}

class _DemoCircleNotifier extends Notifier<_DemoCircleState> {
  static const String _prefsKeyPrefix = 'shotti_demo_circle_v1_';
  String _activeScope = kGuestAccountScope;
  bool _isMutated = false;

  String _prefsKeyFor(String scope) => '$_prefsKeyPrefix$scope';

  @override
  _DemoCircleState build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    _isMutated = false;
    unawaited(_hydrate(scope));
    return _defaultState();
  }

  _DemoCircleState _defaultState() {
    final pairs = OnboardingShowcaseData.pairs;
    return _DemoCircleState(
      friends: const [
        _DemoCircleFriend(
          id: 'demo_maya',
          name: 'Maya Santos',
          handle: '@maya.frames',
          avatarAsset: 'assets/demo_gallery/demo_headphones_portrait.jpg',
          activityLabel: 'Shot 18m ago',
        ),
        _DemoCircleFriend(
          id: 'demo_kenji',
          name: 'Kenji Park',
          handle: '@kenji.light',
          avatarAsset: 'assets/demo_gallery/demo_neon_street.jpg',
          activityLabel: 'Shot 2h ago',
        ),
        _DemoCircleFriend(
          id: 'demo_aira',
          name: 'Aira Mendoza',
          handle: '@aira.studio',
          avatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
          activityLabel: 'Active today',
        ),
      ],
      pendingRequests: const [
        _DemoCircleFriend(
          id: 'demo_liam',
          name: 'Liam Cruz',
          handle: '@liam.lens',
          avatarAsset: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
          activityLabel: 'Connected today',
        ),
      ],
      posts: [
        _DemoCirclePost(
          id: 'demo_post_maya',
          title: pairs[0].label,
          friendName: 'Maya Santos',
          friendAvatarAsset: 'assets/demo_gallery/demo_headphones_portrait.jpg',
          timeLabel: '18m ago',
          referenceAsset: pairs[0].referenceAsset,
          recreationAsset: pairs[0].recreatedAsset,
          caption: 'Matched the window light angle on the second take.',
          likeCount: 14,
          isLiked: false,
          comments: const [
            _DemoCircleComment(
              authorName: 'Kenji Park',
              text: 'The rim light came out super clean.',
              timeLabel: '12m ago',
            ),
            _DemoCircleComment(
              authorName: 'Aira Mendoza',
              text: 'Head tilt is spot on.',
              timeLabel: '6m ago',
            ),
          ],
        ),
        _DemoCirclePost(
          id: 'demo_post_kenji',
          title: pairs[1].label,
          friendName: 'Kenji Park',
          friendAvatarAsset: 'assets/demo_gallery/demo_neon_street.jpg',
          timeLabel: '2h ago',
          referenceAsset: pairs[1].referenceAsset,
          recreationAsset: pairs[1].recreatedAsset,
          caption: 'Used Outline mode to nail the cup spacing.',
          likeCount: 27,
          isLiked: true,
          comments: const [
            _DemoCircleComment(
              authorName: 'Maya Santos',
              text: 'Trying this setup tomorrow morning.',
              timeLabel: '1h ago',
            ),
          ],
        ),
        _DemoCirclePost(
          id: 'demo_post_aira',
          title: pairs[3].label,
          friendName: 'Aira Mendoza',
          friendAvatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
          timeLabel: 'Yesterday',
          referenceAsset: pairs[3].referenceAsset,
          recreationAsset: pairs[3].recreatedAsset,
          caption: 'Weekend garden walk recreate with Ghost at 35%.',
          likeCount: 19,
          isLiked: false,
          comments: const [
            _DemoCircleComment(
              authorName: 'Maya Santos',
              text: 'Love how natural the framing feels.',
              timeLabel: '20h ago',
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _hydrate(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_activeScope != scope || _isMutated) return;
      final raw = prefs.getString(_prefsKeyFor(scope));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final restored = _DemoCircleState.fromJson(decoded);
      if (_activeScope == scope && !_isMutated) {
        state = restored;
      }
    } catch (_) {
      // Fall back safely to default catalog if local prefs fail.
    }
  }

  void _persist(String scope, _DemoCircleState next) {
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (_activeScope != scope) return;
        await prefs.setString(_prefsKeyFor(scope), jsonEncode(next.toJson()));
      } catch (_) {}
    }());
  }

  void _commit(_DemoCircleState next) {
    _isMutated = true;
    state = next;
    _persist(_activeScope, next);
  }

  bool isConnectedOrPending(String friendId) {
    return state.friends.any((f) => f.id == friendId) ||
        state.pendingRequests.any((r) => r.id == friendId);
  }

  void addDemoFriend(_DemoCircleFriend friend) {
    if (state.friends.any((f) => f.id == friend.id)) return;
    _commit(
      state.copyWith(
        pendingRequests: state.pendingRequests
            .where((r) => r.id != friend.id)
            .toList(),
        friends: [friend, ...state.friends],
      ),
    );
  }

  void toggleLike(String postId) {
    _commit(
      state.copyWith(
        posts: [
          for (final post in state.posts)
            if (post.id == postId)
              post.copyWith(
                isLiked: !post.isLiked,
                likeCount: post.isLiked
                    ? (post.likeCount - 1).clamp(0, 999999)
                    : post.likeCount + 1,
              )
            else
              post,
        ],
      ),
    );
  }

  void addComment(String postId, String authorName, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _commit(
      state.copyWith(
        posts: [
          for (final post in state.posts)
            if (post.id == postId)
              post.copyWith(
                comments: [
                  ...post.comments,
                  _DemoCircleComment(
                    authorName: authorName,
                    text: trimmed,
                    timeLabel: 'Just now',
                  ),
                ],
              )
            else
              post,
        ],
      ),
    );
  }

  void acceptRequest(String requestId) {
    final idx = state.pendingRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final accepted = state.pendingRequests[idx];
    _commit(
      state.copyWith(
        pendingRequests: state.pendingRequests
            .where((r) => r.id != requestId)
            .toList(),
        friends: [accepted, ...state.friends],
      ),
    );
  }

  void declineRequest(String requestId) {
    _commit(
      state.copyWith(
        pendingRequests: state.pendingRequests
            .where((r) => r.id != requestId)
            .toList(),
      ),
    );
  }
}

final _demoCircleProvider =
    NotifierProvider<_DemoCircleNotifier, _DemoCircleState>(
      _DemoCircleNotifier.new,
    );

class _FriendsCircleStrip extends StatelessWidget {
  const _FriendsCircleStrip({
    required this.friends,
    required this.pendingCount,
    required this.onOpenPeople,
  });

  final List<_DemoCircleFriend> friends;
  final int pendingCount;
  final VoidCallback onOpenPeople;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
        children: [
          Semantics(
            button: true,
            label: pendingCount > 0
                ? 'Manage friends and $pendingCount pending invite'
                : 'Invite friends',
            child: GestureDetector(
              onTap: onOpenPeople,
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x10171216),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 22,
                            color: AppColors.obsidian,
                          ),
                        ),
                        if (pendingCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: _kTogetherInk,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '$pendingCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Invite',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final friend in friends)
            GestureDetector(
              onTap: onOpenPeople,
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x10171216),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            friend.avatarAsset,
                            fit: BoxFit.cover,
                            cacheWidth: 160,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        friend.name.split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DemoFeedPostCard extends ConsumerStatefulWidget {
  const _DemoFeedPostCard({
    required this.post,
    required this.currentUserName,
    required this.onTryShot,
  });

  final _DemoCirclePost post;
  final String currentUserName;
  final VoidCallback onTryShot;

  @override
  ConsumerState<_DemoFeedPostCard> createState() => _DemoFeedPostCardState();
}

class _DemoFeedPostCardState extends ConsumerState<_DemoFeedPostCard> {
  bool _showReferencePrimary = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final primaryAsset = _showReferencePrimary
        ? post.referenceAsset
        : post.recreationAsset;
    final pipAsset = _showReferencePrimary
        ? post.recreationAsset
        : post.referenceAsset;

    return Column(
      key: ValueKey('demo_feed_post_${post.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FeedPostHeader(
          leading: CircleAvatar(
            radius: 17,
            backgroundColor: _kTogetherSurfaceMuted,
            backgroundImage: AssetImage(post.friendAvatarAsset),
          ),
          name: post.friendName,
          subtitle: post.timeLabel,
        ),
        _FeedPostMedia(
          showingReference: _showReferencePrimary,
          onToggle: () {
            HapticFeedback.selectionClick();
            setState(() => _showReferencePrimary = !_showReferencePrimary);
          },
          primary: Image.asset(
            primaryAsset,
            fit: BoxFit.cover,
            cacheWidth: 680,
          ),
          secondary: Image.asset(pipAsset, fit: BoxFit.cover, cacheWidth: 220),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: _FriendPostActionRow(
                  isLiked: post.isLiked,
                  likeCount: post.likeCount,
                  commentCount: post.comments.length,
                  onLike: () {
                    HapticFeedback.selectionClick();
                    ref.read(_demoCircleProvider.notifier).toggleLike(post.id);
                  },
                  onComment: () => _DemoCommentsSheet.show(
                    context,
                    postId: post.id,
                    currentUserName: widget.currentUserName,
                  ),
                  onShare: () async {
                    HapticFeedback.selectionClick();
                    try {
                      await SharePlus.instance.share(
                        ShareParams(
                          text: '${post.friendName} on Shotti: ${post.caption}',
                        ),
                      );
                    } catch (_) {}
                  },
                ),
              ),
              TextButton.icon(
                key: Key('demo_post_try_shot_${post.id}'),
                onPressed: widget.onTryShot,
                style: TextButton.styleFrom(
                  foregroundColor: _kTogetherInk,
                  backgroundColor: _kTogetherSurfaceMuted,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text(
                  'Try shot',
                  maxLines: 1,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: _FeedPostCaption(
            author: post.friendName,
            caption: post.caption,
          ),
        ),
        const _FeedPostDivider(),
      ],
    );
  }
}

class _DemoCommentsSheet extends ConsumerStatefulWidget {
  const _DemoCommentsSheet({
    required this.postId,
    required this.currentUserName,
  });

  final String postId;
  final String currentUserName;

  static Future<void> show(
    BuildContext context, {
    required String postId,
    required String currentUserName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _DemoCommentsSheet(postId: postId, currentUserName: currentUserName),
    );
  }

  @override
  ConsumerState<_DemoCommentsSheet> createState() => _DemoCommentsSheetState();
}

class _DemoCommentsSheetState extends ConsumerState<_DemoCommentsSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    ref
        .read(_demoCircleProvider.notifier)
        .addComment(widget.postId, widget.currentUserName, text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final demoState = ref.watch(_demoCircleProvider);
    final post = demoState.posts.firstWhere(
      (p) => p.id == widget.postId,
      orElse: () => demoState.posts.first,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.68,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCDDE2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Comments (${post.comments.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: post.comments.length,
                  itemBuilder: (_, index) {
                    final comment = post.comments[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: const Color(0xFFE9EAEE),
                            child: Text(
                              comment.authorName.isNotEmpty
                                  ? comment.authorName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.obsidian,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      comment.authorName,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      comment.timeLabel,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  comment.text,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          hintText: 'Add a note...',
                          filled: true,
                          fillColor: const Color(0xFFF3F3F6),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: _submit,
                      tooltip: 'Send comment',
                      icon: const Icon(
                        Icons.arrow_upward_rounded,
                        color: AppColors.obsidian,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoPendingRequestTile extends ConsumerWidget {
  const _DemoPendingRequestTile({required this.request});

  final _DemoCircleFriend request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: _kTogetherSurfaceMuted,
            backgroundImage: AssetImage(request.avatarAsset),
          ),
          title: Text(
            request.name,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: Text(
            '${request.handle} · wants to trade shots',
            style: const TextStyle(fontSize: 12, color: _kTogetherMuted),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PendingActionButton(
                key: Key('pending_accept_${request.id}'),
                icon: Icons.check_rounded,
                tooltip: 'Accept',
                backgroundColor: AppColors.success,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(_demoCircleProvider.notifier)
                      .acceptRequest(request.id);
                  ShottiToast.show(
                    context,
                    message: 'Added ${request.name} to Friends',
                    type: ShottiToastType.success,
                  );
                },
              ),
              const SizedBox(width: 8),
              _PendingActionButton(
                key: Key('pending_decline_${request.id}'),
                icon: Icons.close_rounded,
                tooltip: 'Decline',
                backgroundColor: AppColors.error,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(_demoCircleProvider.notifier)
                      .declineRequest(request.id);
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
      ],
    );
  }
}

class _DemoFriendCard extends StatelessWidget {
  const _DemoFriendCard({required this.friend});

  final _DemoCircleFriend friend;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: _kTogetherSurfaceMuted,
            backgroundImage: AssetImage(friend.avatarAsset),
          ),
          title: Text(
            friend.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${friend.handle} · ${friend.activityLabel}',
            style: const TextStyle(fontSize: 12, color: _kTogetherMuted),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _kTogetherHairline),
      ],
    );
  }
}
