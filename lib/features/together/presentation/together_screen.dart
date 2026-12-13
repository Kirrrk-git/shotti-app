import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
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
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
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

enum _TogetherSegment {
  challenges('Challenges'),
  friends('Friends');

  const _TogetherSegment(this.label);
  final String label;
}

class _TogetherScreenState extends ConsumerState<TogetherScreen> {
  late _TogetherSegment _activeSegment;

  @override
  void initState() {
    super.initState();
    _activeSegment = widget.initialTab == 'friends'
        ? _TogetherSegment.friends
        : _TogetherSegment.challenges;
  }

  @override
  void didUpdateWidget(covariant TogetherScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null) {
      final next = widget.initialTab == 'friends'
          ? _TogetherSegment.friends
          : _TogetherSegment.challenges;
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
  }) {
    HapticFeedback.selectionClick();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(
            SampleReferenceItem(
              id: id,
              title: title,
              category: 'Weekly Challenge',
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
  }) {
    HapticFeedback.selectionClick();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.challenge(
        title: title,
        categoryLabel: categoryLabel,
        description: tip,
        assetPath: assetPath,
        heroTag: heroTag,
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
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: const Text('Friends & Invites'),
          ),
          body: _PeopleCircleView(
            currentUserId: effectiveUserId,
            onAddFriendTap: () => _onAddFriendTap(effectiveUserId),
          ),
        ),
      ),
    );
  }

  void _onCreateChallengePressed(String? currentUserId) {
    HapticFeedback.selectionClick();
    _CreateChallengeSheet.show(context, currentUserId: currentUserId);
  }

  void _onAddFriendTap(String? currentUserId) {
    HapticFeedback.selectionClick();
    if (currentUserId == null || currentUserId.isEmpty) {
      AuthModalSheet.show(context, showReplayOnboarding: false);
      return;
    }
    _showAddFriendDialog(context, ref, currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final isSignedIn = user != null && !user.isAnonymous;
    final effectiveUserId = isSignedIn ? user.uid : null;
    final pendingCount = effectiveUserId != null
        ? ref.watch(pendingRequestsProvider(effectiveUserId)).length
        : 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: "Together" + contextual CTA
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space24,
                    AppTheme.space8,
                    AppTheme.space24,
                    AppTheme.space16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Together',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_activeSegment == _TogetherSegment.challenges)
                        _HeaderActionPill(
                          key: const Key('together_create_challenge_button'),
                          icon: Icons.add_rounded,
                          label: 'Challenge',
                          tooltip: 'New challenge',
                          onTap: () =>
                              _onCreateChallengePressed(effectiveUserId),
                        )
                      else ...[
                        _HeaderActionPill(
                          key: const Key('together_people_button'),
                          icon: Icons.group_outlined,
                          label: pendingCount > 0
                              ? 'People ($pendingCount)'
                              : 'People',
                          tooltip: 'Manage friends and invites',
                          isSecondary: true,
                          onTap: () => _openPeoplePage(effectiveUserId),
                        ),
                        const SizedBox(width: 8),
                        _HeaderActionPill(
                          key: const Key('together_add_friend_button'),
                          icon: Icons.person_add_outlined,
                          label: 'Add',
                          tooltip: 'Add friend by user ID',
                          onTap: () => _onAddFriendTap(effectiveUserId),
                        ),
                      ],
                    ],
                  ),
                ),

                // Top-level underline tabs matching References grammar: Challenges | Friends
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space24,
                    0,
                    AppTheme.space24,
                    AppTheme.space12,
                  ),
                  physics: const ClampingScrollPhysics(),
                  child: Row(
                    children: [
                      _TopSegmentButton(
                        key: const Key('together_tab_challenges'),
                        label: _TogetherSegment.challenges.label,
                        isSelected:
                            _activeSegment == _TogetherSegment.challenges,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _activeSegment = _TogetherSegment.challenges,
                          );
                        },
                      ),
                      const SizedBox(width: 24),
                      _TopSegmentButton(
                        key: const Key('together_tab_friends'),
                        label: pendingCount > 0
                            ? 'Friends ($pendingCount)'
                            : _TogetherSegment.friends.label,
                        isSelected: _activeSegment == _TogetherSegment.friends,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _activeSegment = _TogetherSegment.friends,
                          );
                        },
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _activeSegment == _TogetherSegment.challenges
                      ? _buildChallengesBody(context, effectiveUserId)
                      : _CircleFeedView(
                          currentUserId: effectiveUserId,
                          onOpenPeople: () => _openPeoplePage(effectiveUserId),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChallengesBody(BuildContext context, String? effectiveUserId) {
    final liveChallengesAsync = effectiveUserId != null
        ? ref.watch(activeChallengesStreamProvider)
        : const AsyncValue<List<RecreationChallenge>>.data([]);
    final liveChallenges = liveChallengesAsync.value ?? const [];
    final curatedPrompts = DemoShowcaseCatalog.demoChallenges;
    final pairStudies = OnboardingShowcaseData.pairs.reversed.toList();

    return CustomScrollView(
      slivers: [
        if (liveChallenges.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space24),
            sliver: SliverList.builder(
              itemCount: liveChallenges.length,
              itemBuilder: (context, index) => _LiveChallengeCard(
                challenge: liveChallenges[index],
                currentUserId: effectiveUserId,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space24),
          sliver: SliverList.builder(
            itemCount: curatedPrompts.length,
            itemBuilder: (context, index) {
              final item = curatedPrompts[index];
              return _CuratedChallengeCard(
                challenge: item,
                heroTag: 'challenge_${item.id}',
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.space24,
              AppTheme.space16,
              AppTheme.space24,
              AppTheme.space16,
            ),
            child: Text(
              'Match the Shot',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space24),
          sliver: SliverList.builder(
            itemCount: pairStudies.length,
            itemBuilder: (context, index) {
              final pair = pairStudies[index];
              return _EditorialPairStudyCard(
                pair: pair,
                heroTag: 'study_${pair.id}',
                onTryFrame: () => _previewChallenge(
                  id: 'study_${pair.id}',
                  title: pair.label,
                  categoryLabel: 'Match Challenge',
                  assetPath: pair.referenceAsset,
                  tip: pair.caption,
                  heroTag: 'study_${pair.id}',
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

class _HeaderActionPill extends StatelessWidget {
  const _HeaderActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.isSecondary = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool isSecondary;

  @override
  Widget build(BuildContext context) {
    final bg = isSecondary ? AppColors.surfaceWarm : AppColors.textPrimary;
    final fg = isSecondary ? AppColors.textPrimary : Colors.white;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: SpringPressable(
          pressedScale: 0.95,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                constraints: const BoxConstraints(minHeight: 38),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: fg),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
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
    );
  }
}

class _TopSegmentButton extends StatelessWidget {
  const _TopSegmentButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label tab',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: AppMotion.resolveDuration(context, AppMotion.state),
                curve: AppMotion.easeOutExpo,
                width: isSelected ? 22 : 0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen Photo / Reference Challenge Composer replacing raw `https://...` URL input.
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
  final ImagePicker _picker = ImagePicker();

  String? _selectedReferencePath;
  String? _selectedReferenceLabel;
  bool _isAssetReference = true;
  bool _isSubmitting = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final first = DemoShowcaseCatalog.exploreItems.first.sample;
    _selectedReferencePath = first.assetPath;
    _selectedReferenceLabel = first.title;
    _isAssetReference = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _tipController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotoFromGallery() async {
    HapticFeedback.selectionClick();
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() {
          _selectedReferencePath = picked.path;
          _selectedReferenceLabel = picked.name;
          _isAssetReference = false;
          _validationError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _validationError = 'Could not open system photo picker.',
        );
      }
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final refPath = _selectedReferencePath;
    if (title.isEmpty) {
      setState(() => _validationError = 'Enter a short challenge title.');
      return;
    }
    if (refPath == null || refPath.isEmpty) {
      setState(() => _validationError = 'Choose a reference photo.');
      return;
    }

    final currentUserId = widget.currentUserId;
    if (currentUserId == null || currentUserId.isEmpty) {
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      Navigator.of(context).pop();
      AuthModalSheet.show(rootContext, showReplayOnboarding: false);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationError = null;
    });

    final user = ref.read(authNotifierProvider).value;
    await ref
        .read(challengeControllerProvider.notifier)
        .createChallenge(
          creatorId: currentUserId,
          creatorDisplayName: user?.effectiveName ?? 'Photographer',
          referenceImageUrl: refPath,
          referenceTitle: title,
          description: _tipController.text.trim(),
        );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Challenge published. Friends can try it from Together.',
          ),
        ),
      );
    }
  }

  Widget _buildPreviewImage() {
    final path = _selectedReferencePath;
    if (path == null || path.isEmpty) {
      return const ColoredBox(color: AppColors.surfaceSoft);
    }
    if (_isAssetReference) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 720);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 720,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.surfaceSoft,
        child: Center(child: Icon(Icons.photo_outlined)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
    final options = [
      ...DemoShowcaseCatalog.exploreItems.where(
        (item) => savedIds.contains(item.sample.id),
      ),
      ...DemoShowcaseCatalog.exploreItems.where(
        (item) => !savedIds.contains(item.sample.id),
      ),
    ];

    return Scaffold(
      key: const Key('create_challenge_sheet'),
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          child: StudioContentFrame(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Close challenge composer',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'New Challenge',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 184,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.studioBorder),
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
                                    colors: [
                                      Colors.transparent,
                                      AppColors.obsidian.withValues(
                                        alpha: 0.72,
                                      ),
                                    ],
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
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      key: const Key(
                                        'create_challenge_pick_photo_button',
                                      ),
                                      onPressed: _pickPhotoFromGallery,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: AppColors.obsidian,
                                        minimumSize: const Size(
                                          AppTheme.minTouchTarget,
                                          40,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        shape: const StadiumBorder(),
                                      ),
                                      icon: const Icon(
                                        Icons.photo_library_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Pick from Photos',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 86,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: options.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final item = options[index];
                              final isSelected =
                                  _isAssetReference &&
                                  _selectedReferencePath ==
                                      item.sample.assetPath;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedReferencePath =
                                        item.sample.assetPath;
                                    _selectedReferenceLabel = item.sample.title;
                                    _isAssetReference = true;
                                    _validationError = null;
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
                                          ? AppColors.primary
                                          : AppColors.studioBorder,
                                      width: isSelected ? 2.5 : 1.0,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        item.sample.assetPath,
                                        fit: BoxFit.cover,
                                        cacheWidth: 200,
                                      ),
                                      if (isSelected)
                                        Positioned(
                                          top: 5,
                                          right: 5,
                                          child: Container(
                                            width: 20,
                                            height: 20,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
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
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.studioBorder),
                          ),
                          child: Column(
                            children: [
                              TextField(
                                key: const Key('create_challenge_title_field'),
                                controller: _titleController,
                                decoration: const InputDecoration(
                                  labelText: 'Challenge Title (e.g., Golden Hour Shadow)',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _tipController,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Composition Tip (optional)',
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_validationError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _validationError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(color: AppColors.studioBorder),
                    ),
                  ),
                  child: AppButton(
                    key: const Key('create_challenge_publish_button'),
                    label: widget.currentUserId == null
                        ? 'Sign In to Publish'
                        : 'Publish Challenge',
                    isLoading: _isSubmitting,
                    isFullWidth: true,
                    onPressed: _submit,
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

class _EditorialPairStudyCard extends StatelessWidget {
  const _EditorialPairStudyCard({
    required this.pair,
    required this.onTryFrame,
    this.heroTag,
  });

  final MatchedPhotoPair pair;
  final VoidCallback onTryFrame;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    Widget refImage = _StudyHalfTile(
      assetPath: pair.referenceAsset,
      caption: 'REF',
      accent: false,
    );
    if (heroTag != null) {
      refImage = Hero(tag: heroTag!, child: refImage);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space16),
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onTryFrame,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A2E131B),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 224,
                  child: Row(
                    children: [
                      Expanded(child: refImage),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StudyHalfTile(
                          assetPath: pair.recreatedAsset,
                          caption: 'SHOT',
                          accent: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pair.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.25,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pair.caption,
                            maxLines: 2,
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
                    const SizedBox(width: 12),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceWarm,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.textPrimary,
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

class _StudyHalfTile extends StatelessWidget {
  const _StudyHalfTile({
    required this.assetPath,
    required this.caption,
    required this.accent,
  });

  final String assetPath;
  final String caption;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(assetPath, fit: BoxFit.cover, cacheWidth: 460),
        Positioned(
          left: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: AppColors.obsidian.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
            child: Text(
              caption,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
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
  });

  final DemoChallengeItem challenge;
  final VoidCallback onShootPressed;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    Widget photo = Image.asset(
      challenge.imageAsset,
      fit: BoxFit.cover,
      cacheWidth: 680,
    );
    if (heroTag != null) {
      photo = Hero(tag: heroTag!, child: photo);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space16),
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onShootPressed,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 256,
            child: Stack(
              fit: StackFit.expand,
              children: [
                photo,
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.44, 0.72, 1.0],
                      colors: [
                        Colors.transparent,
                        const Color(0xFF120A0F).withValues(alpha: 0.14),
                        const Color(0xFF120A0F).withValues(alpha: 0.74),
                        const Color(0xFF120A0F).withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'WEEKLY CHALLENGE',
                        style: TextStyle(
                          color: Color(0xFFFFB6D4),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        challenge.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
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
                  Image.network(
                    challenge.referenceImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.blushWash),
                  )
                else
                  const ColoredBox(color: AppColors.blushWash),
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
                            backgroundColor: AppColors.primaryTint,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                color: AppColors.primary,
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
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Submissions',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.primary,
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
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Back to Together',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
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
                        child: Image.network(
                          challenge.referenceImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.blushWash,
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
                          color: AppColors.primary,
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
    required this.onOpenPeople,
  });

  final String? currentUserId;
  final VoidCallback onOpenPeople;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedState = ref.watch(socialFeedNotifierProvider);
    final realPosts = feedState.value ?? const <CloudPost>[];

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(socialFeedNotifierProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.only(
          bottom: AppTheme.floatingNavBottomClearance + 28,
        ),
        children: [
          if (realPosts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space20,
                vertical: AppTheme.space12,
              ),
              child: currentUserId == null
                  ? AppEmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'Private Friends Circle',
                      description: 'Sign in to share recreations privately with close friends.',
                      actionLabel: 'Sign In',
                      onActionPressed: () => AuthModalSheet.show(
                        context,
                        showReplayOnboarding: false,
                      ),
                    )
                  : AppEmptyState(
                      icon: Icons.photo_library_outlined,
                      title: 'No friend recreations yet',
                      description: 'Invite a close friend from the People tab to start sharing pairs.',
                      actionLabel: 'Open People',
                      onActionPressed: onOpenPeople,
                    ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
              child: Column(
                children: realPosts
                    .map(
                      (post) => _ReferenceFeedPostCard(
                        post: post,
                        currentUserId: currentUserId,
                      ),
                    )
                    .toList(),
              ),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.studioBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.06),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryTint,
                  radius: 17,
                  child: Text(
                    post.ownerDisplayName.isNotEmpty
                        ? post.ownerDisplayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.ownerDisplayName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _formatTime(post.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.navInactive,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: AppColors.textMuted,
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
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 0.90,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  primaryUrl.startsWith('http')
                      ? Image.network(
                          primaryUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _errorPlaceholder(),
                        )
                      : _errorPlaceholder(),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _showReferencePrimary = !_showReferencePrimary,
                        );
                      },
                      child: Container(
                        width: 84,
                        height: 108,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11.5),
                          child: pipUrl.startsWith('http')
                              ? Image.network(
                                  pipUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      _errorPlaceholder(),
                                )
                              : _errorPlaceholder(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space4),
          _FriendPostActionRow(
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
          if (post.caption != null && post.caption!.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                post.caption!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorPlaceholder() {
    return Container(
      color: AppColors.surfaceSoft,
      child: const Center(
        child: Icon(Icons.image_outlined, color: AppColors.textMuted, size: 28),
      ),
    );
  }

  void _handleMenuAction(BuildContext context, WidgetRef ref, String action) {
    final post = widget.post;
    final currentUserId = widget.currentUserId;
    if (action == 'delete') {
      ref.read(socialFeedNotifierProvider.notifier).deletePost(post.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Post deleted.')));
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post reported to moderation. Thank you.'),
        ),
      );
    } else if (action == 'block') {
      if (currentUserId == null) {
        AuthModalSheet.show(context, showReplayOnboarding: false);
        return;
      }
      ref
          .read(friendshipControllerProvider.notifier)
          .blockUser(userId: currentUserId, targetUserId: post.ownerId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Blocked ${post.ownerDisplayName}')),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space24,
        AppTheme.space8,
        AppTheme.space24,
        AppTheme.floatingNavBottomClearance + 28,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppTheme.space20),
          decoration: BoxDecoration(
            color: AppColors.surfaceWarm,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.studioBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Invite by User ID',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Send a private request to trade recreation pairs.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              AppButton(
                label: 'Add friend by ID',
                icon: Icons.person_add_alt_1_rounded,
                variant: AppButtonVariant.primary,
                isFullWidth: true,
                onPressed: onAddFriendTap,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.space20),
        if (pending.isNotEmpty) ...[
          Text(
            'Pending Requests (${pending.length})',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppTheme.space8),
          ...pending.map((req) => _PendingRequestTile(request: req)),
          const SizedBox(height: AppTheme.space16),
        ],
        Text(
          'Your Circle (${realFriends.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.space12),
        if (realFriends.isEmpty)
          const AppEmptyState(
            icon: Icons.group_outlined,
            title: 'No friends connected yet',
            description: 'Invite a close friend by User ID to share recreation pairs privately.',
            padding: EdgeInsets.symmetric(vertical: AppTheme.space12),
          )
        else
          ...realFriends.map(
            (f) => _FriendCard(friendship: f, currentUserId: currentUserId!),
          ),
      ],
    );
  }
}

void _showAddFriendDialog(
  BuildContext context,
  WidgetRef ref,
  String currentUserId,
) {
  final controller = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add Friend'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Enter your friend's user ID to send a recreation request:",
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppTheme.space12),
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'User ID',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final targetId = controller.text.trim();
            if (targetId.isNotEmpty) {
              Navigator.of(ctx).pop();
              final currentUser = ref.read(authNotifierProvider).value;
              await ref
                  .read(friendshipControllerProvider.notifier)
                  .sendRequest(
                    senderId: currentUserId,
                    senderDisplayName:
                        currentUser?.effectiveName ?? 'Photographer',
                    receiverId: targetId,
                    receiverDisplayName: 'Photographer $targetId',
                  );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Friend request sent.')),
                );
              }
            }
          },
          child: const Text('Send Request'),
        ),
      ],
    ),
  );
}

class _PendingRequestTile extends ConsumerWidget {
  const _PendingRequestTile({required this.request});

  final Friendship request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trimmedName = request.senderDisplayName.trim();
    final initial = trimmedName.isNotEmpty ? trimmedName[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space8),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          side: const BorderSide(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryTint,
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          title: Text(
            request.senderDisplayName,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: const Text(
            'wants to be recreation friends',
            style: TextStyle(fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                ),
                tooltip: 'Accept',
                onPressed: () => ref
                    .read(friendshipControllerProvider.notifier)
                    .acceptRequest(request.id),
              ),
              IconButton(
                icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                tooltip: 'Decline',
                onPressed: () => ref
                    .read(friendshipControllerProvider.notifier)
                    .declineRequest(request.id),
              ),
            ],
          ),
        ),
      ),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          side: const BorderSide(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryTint,
            child: Text(
              otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          title: Text(
            otherName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Sharing enabled with this friend',
            style: TextStyle(fontSize: 12),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) async {
              if (val == 'block') {
                await ref
                    .read(friendshipControllerProvider.notifier)
                    .blockUser(userId: currentUserId, targetUserId: otherId);
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Blocked $otherName')));
                }
              } else if (val == 'remove') {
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
      ),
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

    return Container(
      height: 460 + bottomInset,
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
                              backgroundColor: AppColors.primaryTint,
                              child: Text(
                                c.authorDisplayName.isNotEmpty
                                    ? c.authorDisplayName[0]
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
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
                  child: CircularProgressIndicator(color: AppColors.primary),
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
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.primary,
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
                iconColor: isLiked
                    ? AppColors.coralVibrant
                    : AppColors.textPrimary,
                countColor: isLiked
                    ? AppColors.coralVibrant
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
