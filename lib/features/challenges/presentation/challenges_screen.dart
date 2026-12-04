import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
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
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_card.dart';

/// Editorial Weekly Challenges view matching the Shotti Figma concept:
/// circular back navigation, 3w streak pill, atmospheric twilight hero banner,
/// clean floating-pill segmented control, and side-by-side REF/SHOT pair cards.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

enum _ChallengeSection {
  matchedPairs('Pair Studies'),
  activePrompts('Active Briefs'),
  myEntries('My Entries');

  const _ChallengeSection(this.label);
  final String label;
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  _ChallengeSection _selectedSection = _ChallengeSection.matchedPairs;
  final Set<String> _likedPairIds = {};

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

  void _onCreateChallengePressed(String? currentUserId) {
    HapticFeedback.selectionClick();
    if (currentUserId == null || currentUserId.isEmpty) {
      AuthModalSheet.show(context);
      return;
    }
    _showCreateChallengeDialog(context, currentUserId);
  }

  Future<void> _showCreateChallengeDialog(
    BuildContext context,
    String creatorId,
  ) async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    final descController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Propose Weekly Challenge'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Challenge Title (e.g., Golden Hour Shadow)',
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: 'Reference Image URL',
                  hintText: 'https://...',
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              TextField(
                controller: descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Composition Tip (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final title = titleController.text.trim();
              final url = urlController.text.trim();
              if (title.isEmpty || url.isEmpty) return;

              Navigator.of(ctx).pop();
              final user = ref.read(authNotifierProvider).value;
              await ref
                  .read(challengeControllerProvider.notifier)
                  .createChallenge(
                    creatorId: creatorId,
                    creatorDisplayName: user?.effectiveName ?? 'Photographer',
                    referenceImageUrl: url,
                    referenceTitle: title,
                    description: descController.text.trim(),
                  );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Weekly prompt published. Friends can join from Challenges.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final isSignedIn = user != null && !user.isAnonymous;
    final effectiveUserId = isSignedIn ? user.uid : null;

    final liveChallengesAsync = effectiveUserId != null
        ? ref.watch(activeChallengesStreamProvider)
        : const AsyncValue<List<RecreationChallenge>>.data([]);
    final localPairsAsync = ref.watch(recreationsControllerProvider);
    final remainingDemoChallenges = DemoShowcaseCatalog.demoChallenges;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: CustomScrollView(
              slivers: [
                // Editorial Header: Circular back button, "Challenges", Streak + Create pills
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space20,
                      AppTheme.space8,
                      AppTheme.space20,
                      AppTheme.space16,
                    ),
                    child: Row(
                      children: [
                        if (Navigator.of(context).canPop()) ...[
                          Semantics(
                            button: true,
                            label: 'Go back',
                            child: SpringPressable(
                              pressedScale: 0.94,
                              onTap: () => context.pop(),
                              child: SizedBox(
                                width: AppTheme.minTouchTarget,
                                height: AppTheme.minTouchTarget,
                                child: Center(
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Icon(
                                      Icons.chevron_left_rounded,
                                      size: 22,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Challenges',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      height: 1.15,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.streakAmber.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_fire_department_rounded,
                                      size: 13.5,
                                      color: AppColors.streakAmber,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      '3w streak',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Propose new weekly challenge',
                          child: Tooltip(
                            message: 'New weekly prompt',
                            child: SpringPressable(
                              key: const Key('challenges_create_button'),
                              pressedScale: 0.94,
                              onTap: () =>
                                  _onCreateChallengePressed(effectiveUserId),
                              child: SizedBox(
                                width: AppTheme.minTouchTarget,
                                height: AppTheme.minTouchTarget,
                                child: Center(
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.studioBorder
                                            .withValues(alpha: 0.85),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.04,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      size: 21,
                                      color: AppColors.textPrimary,
                                    ),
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

                // Atmospheric Hero Weekly Challenge Banner
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space20,
                      0,
                      AppTheme.space20,
                      AppTheme.space12,
                    ),
                    child: _FeaturedHeroBanner(
                      onShootEntry: () => _launchChallengeInCamera(
                        id: 'chal_w14_golden_backlight',
                        title: 'Golden Backlight & Long Shadows',
                        assetPath:
                            'assets/demo_gallery/demo_twilight_silhouette.jpg',
                        tip: 'Place warm rim light behind subject near dusk.',
                      ),
                    ),
                  ),
                ),

                // Editorial Underline Section Tabs
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space20,
                      0,
                      AppTheme.space20,
                      AppTheme.space16,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: _ChallengeSection.values.map((section) {
                            final isSelected = section == _selectedSection;
                            return Expanded(
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: '${section.label} section',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedSection = section);
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: AppTheme.minTouchTarget,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          child: Text(
                                            section.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? AppColors.textPrimary
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                        AnimatedContainer(
                                          duration: AppMotion.resolveDuration(
                                            context,
                                            AppMotion.state,
                                          ),
                                          curve: AppMotion.easeOutExpo,
                                          height: 2.5,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primary
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const Divider(height: 1),
                      ],
                    ),
                  ),
                ),

                ...switch (_selectedSection) {
                  _ChallengeSection.matchedPairs => _buildPairStudiesSlivers(
                    context,
                  ),
                  _ChallengeSection.activePrompts => _buildActivePromptsSlivers(
                    context,
                    liveChallenges: liveChallengesAsync.value ?? const [],
                    curatedPrompts: remainingDemoChallenges,
                    currentUserId: effectiveUserId,
                  ),
                  _ChallengeSection.myEntries => _buildMyEntriesSlivers(
                    context,
                    pairsAsync: localPairsAsync,
                  ),
                },

                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: AppTheme.floatingNavBottomClearance + 28,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPairStudiesSlivers(BuildContext context) {
    final ordered = OnboardingShowcaseData.pairs.reversed.toList();
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
        sliver: SliverList.builder(
          itemCount: ordered.length,
          itemBuilder: (context, index) {
            final pair = ordered[index];
            final isLiked = _likedPairIds.contains(pair.id);
            return _EditorialPairStudyCard(
              pair: pair,
              authorName: index == 0
                  ? 'Maya Lin'
                  : (index == 1 ? 'Liam Reyes' : 'Sora Vance'),
              matchNote: 'Week 14 study',
              likeCount: (index == 0 ? 84 : 62) + (isLiked ? 1 : 0),
              isLiked: isLiked,
              onToggleLike: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isLiked) {
                    _likedPairIds.remove(pair.id);
                  } else {
                    _likedPairIds.add(pair.id);
                  }
                });
              },
              onTryFrame: () => _launchChallengeInCamera(
                id: 'study_${pair.id}',
                title: pair.label,
                assetPath: pair.referenceAsset,
                tip: pair.caption,
              ),
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildActivePromptsSlivers(
    BuildContext context, {
    required List<RecreationChallenge> liveChallenges,
    required List<DemoChallengeItem> curatedPrompts,
    required String? currentUserId,
  }) {
    return [
      if (liveChallenges.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
          sliver: SliverList.builder(
            itemCount: liveChallenges.length,
            itemBuilder: (context, index) => _LiveChallengeCard(
              challenge: liveChallenges[index],
              currentUserId: currentUserId,
            ),
          ),
        ),
      ],
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
        sliver: SliverList.builder(
          itemCount: curatedPrompts.length,
          itemBuilder: (context, index) {
            final item = curatedPrompts[index];
            return _CuratedChallengeCard(
              challenge: item,
              onShootPressed: () => _launchChallengeInCamera(
                id: item.id,
                title: item.title,
                assetPath: item.imageAsset,
                tip: item.tip,
              ),
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildMyEntriesSlivers(
    BuildContext context, {
    required AsyncValue<List<RecreationPair>> pairsAsync,
  }) {
    final pairs = pairsAsync.value ?? const <RecreationPair>[];
    if (pairs.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space20,
              vertical: AppTheme.space12,
            ),
            child: AppEmptyState(
              icon: Icons.camera_alt_outlined,
              title: 'No challenge entries yet',
              description: 'Select a weekly prompt to open its ghost overlay in your camera.',
              actionLabel: 'Browse Active Briefs',
              onActionPressed: () {
                setState(
                  () => _selectedSection = _ChallengeSection.activePrompts,
                );
              },
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
        sliver: SliverList.builder(
          itemCount: pairs.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space12),
            child: RecreationCard(pair: pairs[index]),
          ),
        ),
      ),
    ];
  }
}

class _FeaturedHeroBanner extends StatelessWidget {
  const _FeaturedHeroBanner({required this.onShootEntry});

  final VoidCallback onShootEntry;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 244,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/demo_gallery/demo_twilight_silhouette.jpg',
              fit: BoxFit.cover,
              cacheWidth: 760,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.55, 1.0],
                  colors: [
                    const Color(0xFF0F0A0D).withValues(alpha: 0.22),
                    const Color(0xFF120A0F).withValues(alpha: 0.62),
                    const Color(0xFF120A0F).withValues(alpha: 0.90),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Week 14 · 2 days left',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Golden Backlight & Long Shadows',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      letterSpacing: -0.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Place warm rim light behind subject near dusk.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SpringPressable(
                    pressedScale: 0.96,
                    onTap: onShootEntry,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppTheme.minTouchTarget,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Container(
                          key: const Key('challenges_featured_shoot'),
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_rounded,
                                color: AppColors.primary,
                                size: 16,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Shoot Entry',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialPairStudyCard extends StatelessWidget {
  const _EditorialPairStudyCard({
    required this.pair,
    required this.authorName,
    required this.matchNote,
    required this.likeCount,
    required this.isLiked,
    required this.onToggleLike,
    required this.onTryFrame,
  });

  final MatchedPhotoPair pair;
  final String authorName;
  final String matchNote;
  final int likeCount;
  final bool isLiked;
  final VoidCallback onToggleLike;
  final VoidCallback onTryFrame;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.studioBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage: AssetImage(pair.referenceAsset),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      matchNote,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                selected: isLiked,
                label: isLiked
                    ? 'Remove like ($likeCount likes)'
                    : 'Like study ($likeCount likes)',
                child: SpringPressable(
                  pressedScale: 0.94,
                  onTap: onToggleLike,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      child: AnimatedContainer(
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.press,
                        ),
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isLiked
                              ? AppColors.primary
                              : AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isLiked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 14,
                              color: isLiked
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$likeCount',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isLiked
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontFeatures: AppTypography.tabularFigures,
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
          const SizedBox(height: 12),
          SizedBox(
            height: 238,
            child: Row(
              children: [
                Expanded(
                  child: _StudyHalfTile(
                    assetPath: pair.referenceAsset,
                    caption: 'Reference',
                    accent: false,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StudyHalfTile(
                    assetPath: pair.recreatedAsset,
                    caption: 'Shot',
                    accent: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SpringPressable(
            pressedScale: 0.97,
            onTap: onTryFrame,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Use this reference in Camera',
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
  });

  final String assetPath;
  final String caption;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(assetPath, fit: BoxFit.cover, cacheWidth: 420),
          ),
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            caption,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: accent ? FontWeight.w600 : FontWeight.w500,
              color: accent ? AppColors.primary : AppColors.textMuted,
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
  });

  final DemoChallengeItem challenge;
  final VoidCallback onShootPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space12),
      padding: const EdgeInsets.all(AppTheme.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.studioBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              challenge.imageAsset,
              width: 82,
              height: 96,
              fit: BoxFit.cover,
              cacheWidth: 300,
            ),
          ),
          const SizedBox(width: AppTheme.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  challenge.tip,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppTheme.space12),
                FilledButton(
                  onPressed: onShootPressed,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(
                      AppTheme.minTouchTarget,
                      AppTheme.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Join & Shoot'),
                ),
              ],
            ),
          ),
        ],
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
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space12),
      padding: const EdgeInsets.all(AppTheme.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.studioBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryTint,
                child: Text(
                  challenge.creatorDisplayName.isNotEmpty
                      ? challenge.creatorDisplayName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.referenceTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'By ${challenge.creatorDisplayName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (challenge.description != null &&
              challenge.description!.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space8),
            Text(
              challenge.description!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textPrimary),
            ),
          ],
          const SizedBox(height: AppTheme.space12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () => _ChallengeEntriesSheet.show(context, challenge),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surfaceSoft,
                foregroundColor: AppColors.textPrimary,
                elevation: 0,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('View Submissions'),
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
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChallengeEntriesSheet(challenge: challenge),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(challengeEntriesProvider(challenge.id));

    return Container(
      height: 500,
      padding: const EdgeInsets.all(AppTheme.space20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              '${challenge.referenceTitle} • Submissions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: AppTheme.space24),
            Expanded(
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
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: StudioLayoutMetrics.columnsForWidth(
                          constraints.maxWidth,
                          maxColumns: 4,
                          targetItemWidth: 200,
                        ),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: entries.length,
                      itemBuilder: (_, index) {
                        final entry = entries[index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: entry.recreationImageUrl.startsWith('http')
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
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, _) => const Center(
                  child: Text('Failed to load submissions right now.'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
