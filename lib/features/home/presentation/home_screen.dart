import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/core/widgets/studio_action_icons.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

/// Endless social recreation feed modeled on the Shotti editorial reference:
/// clean header with top-right search, circular stories strip, and infinite
/// full-bleed rounded recreation cards with soft-edged Heart, 2-arrow circular
/// Repost, and Comment actions plus an interactive Reference PiP toggle.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeFeedEntry {
  const _HomeFeedEntry({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.authorAvatarAsset,
    required this.caption,
    required this.recreationImage,
    required this.referenceImage,
    required this.isLocalFile,
    required this.likes,
    required this.reposts,
    required this.comments,
    required this.sample,
  });

  final String id;
  final String authorName;
  final String authorHandle;
  final String authorAvatarAsset;
  final String caption;
  final String recreationImage;
  final String referenceImage;
  final bool isLocalFile;
  final int likes;
  final int reposts;
  final List<({String author, String text})> comments;
  final SampleReferenceItem sample;
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final Set<String> _likedIds = {};
  final Set<String> _repostedIds = {};
  final Set<String> _showingRefIds = {};
  final Map<String, List<({String author, String text})>> _extraComments = {};
  Timer? _clockTimer;
  int _currentHour = DateTime.now().toLocal().hour;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _syncLocalHour();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncLocalHour();
    }
  }

  void _syncLocalHour() {
    final int hour = DateTime.now().toLocal().hour;
    if (hour != _currentHour && mounted) {
      setState(() => _currentHour = hour);
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  List<_HomeFeedEntry> _buildBaseFeed(List<RecreationPair> localPairs) {
    final List<_HomeFeedEntry> entries = [];

    for (final pair in localPairs) {
      entries.add(
        _HomeFeedEntry(
          id: 'local_${pair.id}',
          authorName: 'You',
          authorHandle: '@local_studio',
          authorAvatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
          caption: 'Fresh studio recreation framed with Shotti overlay. #ShottiStudio',
          recreationImage: pair.recreationImagePath,
          referenceImage: pair.referenceImagePath,
          isLocalFile: true,
          likes: 42,
          reposts: 6,
          comments: const [
            (author: 'Mika', text: 'Super clean alignment on this take!'),
          ],
          sample: DemoShowcaseCatalog.exploreItems.first.sample,
        ),
      );
    }

    final pairs = DemoShowcaseCatalog.demoProfilePairs;
    final demoPosts = DemoShowcaseCatalog.demoPosts;
    final friends = DemoShowcaseCatalog.demoFriends;
    final explore = DemoShowcaseCatalog.exploreItems;

    // Curated recreation pairs with rich social metadata.
    final List<_HomeFeedEntry> curated = [
      _HomeFeedEntry(
        id: 'feed_0',
        authorName: 'Aira Lin',
        authorHandle: '@aira.light',
        authorAvatarAsset: friends[2].avatarAsset,
        caption: 'Soft golden blooms and gentle foreground blur — matched the original pose at 35% ghost. #GoldenHour #Portrait',
        recreationImage: pairs[2].recreationAsset,
        referenceImage: pairs[2].referenceAsset,
        isLocalFile: false,
        likes: 12300,
        reposts: 250,
        comments: demoPosts[2].initialComments,
        sample: pairs[2].sample,
      ),
      _HomeFeedEntry(
        id: 'feed_1',
        authorName: 'Mika Tan',
        authorHandle: '@mika.frames',
        authorAvatarAsset: friends[0].avatarAsset,
        caption: 'Morning tabletop study. Lined up the cup handle and journal spine right on the grid. #CafeFlatlay #WarmLight',
        recreationImage: pairs[0].recreationAsset,
        referenceImage: pairs[0].referenceAsset,
        isLocalFile: false,
        likes: 8420,
        reposts: 184,
        comments: demoPosts[0].initialComments,
        sample: pairs[0].sample,
      ),
      _HomeFeedEntry(
        id: 'feed_2',
        authorName: 'Kenji Sato',
        authorHandle: '@kenji.raw',
        authorAvatarAsset: friends[1].avatarAsset,
        caption: 'Alley backlight right before dusk. Tilted 10° to catch the exact shoulder rim glow. #StreetPortrait #Sunset',
        recreationImage: pairs[1].recreationAsset,
        referenceImage: pairs[1].referenceAsset,
        isLocalFile: false,
        likes: 15800,
        reposts: 312,
        comments: demoPosts[1].initialComments,
        sample: pairs[1].sample,
      ),
      _HomeFeedEntry(
        id: 'feed_3',
        authorName: 'Sora Park',
        authorHandle: '@sora.film',
        authorAvatarAsset: friends[4].avatarAsset,
        caption: 'Atrium symmetry locked with the horizon leveler. Clean leading lines all the way up. #Architecture #Minimal',
        recreationImage: pairs[3].recreationAsset,
        referenceImage: pairs[3].referenceAsset,
        isLocalFile: false,
        likes: 6910,
        reposts: 129,
        comments: const [
          (author: 'Drew', text: 'The vanishing point is dead center!'),
          (author: 'Mika', text: 'Saving this ref for my weekend walk.'),
        ],
        sample: pairs[3].sample,
      ),
      _HomeFeedEntry(
        id: 'feed_4',
        authorName: 'Drew Reyes',
        authorHandle: '@drew.optics',
        authorAvatarAsset: friends[3].avatarAsset,
        caption: 'Diffused window light + headphones. Kept the shoulders relaxed and turned 30° toward the glass. #IndoorLight',
        recreationImage: explore[3].sample.assetPath,
        referenceImage: pairs[1].referenceAsset,
        isLocalFile: false,
        likes: 9340,
        reposts: 205,
        comments: const [
          (author: 'Aira', text: 'So soft! Love the skin tones here.'),
        ],
        sample: explore[3].sample,
      ),
      _HomeFeedEntry(
        id: 'feed_5',
        authorName: 'Hana Sato',
        authorHandle: '@hana.softlight',
        authorAvatarAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
        caption: '4 PM botanical shadows across warm plaster. Held still for the crisp leaf edges. #ShadowStudy #Aesthetic',
        recreationImage: explore[6].sample.assetPath,
        referenceImage: explore[2].sample.assetPath,
        isLocalFile: false,
        likes: 11200,
        reposts: 274,
        comments: const [
          (author: 'Kenji', text: 'Plaster texture came out super crisp.'),
        ],
        sample: explore[6].sample,
      ),
    ];

    entries.addAll(curated);
    return entries;
  }

  void _openCameraWithSample(SampleReferenceItem sample) {
    HapticFeedback.selectionClick();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample)
          .catchError((_) {}),
    );
    context.push('/capture');
  }

  void _toggleLike(String keyId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_likedIds.contains(keyId)) {
        _likedIds.remove(keyId);
      } else {
        _likedIds.add(keyId);
      }
    });
  }

  void _toggleRepost(String keyId, _HomeFeedEntry entry) {
    HapticFeedback.selectionClick();
    final bool willRepost = !_repostedIds.contains(keyId);
    setState(() {
      if (willRepost) {
        _repostedIds.add(keyId);
      } else {
        _repostedIds.remove(keyId);
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            willRepost
                ? 'Reposted ${entry.authorName}\'s recreation'
                : 'Removed repost',
          ),
          action: willRepost
              ? SnackBarAction(
                  label: 'Recreate',
                  onPressed: () => _openCameraWithSample(entry.sample),
                )
              : null,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _toggleReferencePreview(String keyId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_showingRefIds.contains(keyId)) {
        _showingRefIds.remove(keyId);
      } else {
        _showingRefIds.add(keyId);
      }
    });
  }

  void _showStoryPreview(DemoFriendProfile friend) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: AspectRatio(
            aspectRatio: 9 / 15,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(friend.avatarAsset, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.70),
                      ],
                      stops: const [0.0, 0.35, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: AssetImage(friend.avatarAsset),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              friend.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              friend.handle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 20,
                  child: Text(
                    friend.statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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

  void _showCommentsSheet(String keyId, _HomeFeedEntry entry) {
    HapticFeedback.selectionClick();
    final TextEditingController inputController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final allComments = [...entry.comments, ...?_extraComments[keyId]];
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Comments (${allComments.length})',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: allComments.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final c = allComments[idx];
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.primaryTint,
                                  child: Text(
                                    c.author.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.author,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        c.text,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: inputController,
                              textInputAction: TextInputAction.send,
                              decoration: InputDecoration(
                                hintText: 'Add a note on this shot...',
                                filled: true,
                                fillColor: AppColors.surfaceSoft,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) {
                                final text = inputController.text.trim();
                                if (text.isEmpty) return;
                                setState(() {
                                  _extraComments
                                      .putIfAbsent(keyId, () => [])
                                      .add((author: 'You', text: text));
                                });
                                setModalState(() {});
                                inputController.clear();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              final text = inputController.text.trim();
                              if (text.isEmpty) return;
                              setState(() {
                                _extraComments.putIfAbsent(keyId, () => []).add(
                                  (author: 'You', text: text),
                                );
                              });
                              setModalState(() {});
                              inputController.clear();
                            },
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(inputController.dispose);
  }

  String _formatCount(int count) {
    if (count >= 1000) {
      final double k = count / 1000.0;
      return '${k.toStringAsFixed(k >= 10 ? 1 : 1)}k';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final localPairs = recreationsAsync.value ?? const <RecreationPair>[];
    final baseFeed = _buildBaseFeed(localPairs);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: ListView.builder(
              padding: const EdgeInsets.only(
                top: AppTheme.space8,
                bottom: AppTheme.floatingNavBottomClearance + 24,
              ),
              // Endless scroll feel: header + stories + repeating feed cards.
              itemCount: 2 + (baseFeed.length * 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildTopBar(context);
                }
                if (index == 1) {
                  return _buildStoriesStrip(context);
                }

                final int feedIndex = index - 2;
                final _HomeFeedEntry entry =
                    baseFeed[feedIndex % baseFeed.length];
                final String cardKey = '${entry.id}_$feedIndex';
                final bool isLiked = _likedIds.contains(cardKey);
                final bool isReposted = _repostedIds.contains(cardKey);
                final bool showingRef = _showingRefIds.contains(cardKey);
                final int commentCount =
                    entry.comments.length +
                    (_extraComments[cardKey]?.length ?? 0);

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _FeedPostCard(
                    entry: entry,
                    isLiked: isLiked,
                    isReposted: isReposted,
                    showingRef: showingRef,
                    likesLabel: _formatCount(entry.likes + (isLiked ? 1 : 0)),
                    repostsLabel: _formatCount(
                      entry.reposts + (isReposted ? 1 : 0),
                    ),
                    commentsLabel: _formatCount(commentCount),
                    onToggleLike: () => _toggleLike(cardKey),
                    onToggleRepost: () => _toggleRepost(cardKey, entry),
                    onOpenComments: () => _showCommentsSheet(cardKey, entry),
                    onToggleReference: () => _toggleReferencePreview(cardKey),
                    onTryInCamera: () => _openCameraWithSample(entry.sample),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String _timeOfDayGreeting() {
    final int hour = DateTime.now().toLocal().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }

  void _showNotificationsSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Notifications',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                const _NotificationRow(
                  avatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
                  title: 'Aira Lin liked your Rose Garden recreation',
                  timeAgo: '14m ago',
                ),
                const Divider(height: 18),
                const _NotificationRow(
                  avatarAsset:
                      'assets/demo_gallery/demo_headphones_portrait.jpg',
                  title: 'Mika Tan reposted your Café Flat-Lay',
                  timeAgo: '2h ago',
                ),
                const Divider(height: 18),
                const _NotificationRow(
                  avatarAsset:
                      'assets/demo_gallery/demo_twilight_silhouette.jpg',
                  title: 'Weekly Challenge: Golden Backlight is live',
                  timeAgo: '5h ago',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final bool isConnected = user != null && !user.isAnonymous;
    final String displayName = isConnected ? user.effectiveName : 'Local Guest';
    final String? avatarUrl = isConnected ? user.avatarUrl : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 14, 12),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Open your profile',
            child: SpringPressable(
              key: const Key('home_profile_button'),
              pressedScale: 0.94,
              onTap: () {
                HapticFeedback.selectionClick();
                context.go('/profile');
              },
              child: Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.studioBorder.withValues(alpha: 0.9),
                    width: 1.2,
                  ),
                ),
                child: ClipOval(
                  child: avatarUrl != null && avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const ShottiMascot.avatar(size: 40),
                        )
                      : const ShottiMascot.avatar(size: 40),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _timeOfDayGreeting(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                    color: AppColors.textPrimary,
                    height: 1.18,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Search references and creators',
            child: SpringPressable(
              key: const Key('home_search_button'),
              pressedScale: 0.92,
              onTap: () {
                HapticFeedback.selectionClick();
                context.push('/search');
              },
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
                        color: AppColors.studioBorder.withValues(alpha: 0.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: StudioActionIcon(
                        type: StudioActionIconType.search,
                        color: AppColors.textPrimary,
                        size: 20,
                        strokeWidth: 1.75,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: 'Open notifications',
            child: SpringPressable(
              key: const Key('home_notifications_button'),
              pressedScale: 0.92,
              onTap: _showNotificationsSheet,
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
                        color: AppColors.studioBorder.withValues(alpha: 0.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const StudioActionIcon(
                          type: StudioActionIconType.bell,
                          color: AppColors.textPrimary,
                          size: 20,
                          strokeWidth: 1.75,
                        ),
                        Positioned(
                          top: 9,
                          right: 10,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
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
    );
  }

  Widget _buildStoriesStrip(BuildContext context) {
    final friends = DemoShowcaseCatalog.demoFriends;
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        itemCount: friends.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Semantics(
              button: true,
              label: 'Add story in camera',
              child: SpringPressable(
                pressedScale: 0.93,
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.push('/capture');
                },
                child: SizedBox(
                  width: 66,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Add story',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final friend = friends[index - 1];
          return Semantics(
            button: true,
            label: 'View ${friend.name}\'s story',
            child: SpringPressable(
              pressedScale: 0.94,
              onTap: () => _showStoryPreview(friend),
              child: SizedBox(
                width: 66,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: friend.isOnline
                              ? AppColors.primary
                              : AppColors.studioBorder,
                          width: 2.0,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          friend.avatarAsset,
                          fit: BoxFit.cover,
                          cacheWidth: 180,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      friend.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FeedPostCard extends StatelessWidget {
  const _FeedPostCard({
    required this.entry,
    required this.isLiked,
    required this.isReposted,
    required this.showingRef,
    required this.likesLabel,
    required this.repostsLabel,
    required this.commentsLabel,
    required this.onToggleLike,
    required this.onToggleRepost,
    required this.onOpenComments,
    required this.onToggleReference,
    required this.onTryInCamera,
  });

  final _HomeFeedEntry entry;
  final bool isLiked;
  final bool isReposted;
  final bool showingRef;
  final String likesLabel;
  final String repostsLabel;
  final String commentsLabel;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleRepost;
  final VoidCallback onOpenComments;
  final VoidCallback onToggleReference;
  final VoidCallback onTryInCamera;

  Widget _buildImage(String path, {required bool isFile}) {
    if (isFile) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(color: AppColors.surfaceSoft),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      cacheWidth: 960,
      errorBuilder: (_, _, _) => Container(color: AppColors.surfaceSoft),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: AspectRatio(
        aspectRatio: 0.80,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Photographic optical iris-wipe stage with clean Reference thumbnail + Viewfinder icon.
            GestureDetector(
              onDoubleTap: onToggleLike,
              child: RecreationReferenceStage(
                recreationWidget: _buildImage(
                  entry.recreationImage,
                  isFile: entry.isLocalFile,
                ),
                referenceWidget: _buildImage(
                  entry.referenceImage,
                  isFile: entry.isLocalFile,
                ),
                showingReference: showingRef,
                onToggleReference: onToggleReference,
                onTryInCamera: onTryInCamera,
              ),
            ),

            // Bottom contrast gradient scrim (leaves top controls clean and tappable).
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                    stops: const [0.46, 0.68, 1.0],
                  ),
                ),
              ),
            ),

            // Right-side vertical floating action rail: Heart, 2-arrow Repost, Comment.
            Positioned(
              right: 12,
              bottom: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _FeedRailAction(
                    label: 'Like post',
                    countText: likesLabel,
                    onTap: onToggleLike,
                    icon: StudioActionIcon(
                      type: StudioActionIconType.heart,
                      color: isLiked ? AppColors.primaryVibrant : Colors.white,
                      isFilled: isLiked,
                      size: 25,
                      strokeWidth: 1.9,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FeedRailAction(
                    label: 'Repost recreation',
                    countText: repostsLabel,
                    onTap: onToggleRepost,
                    icon: StudioActionIcon(
                      type: StudioActionIconType.repostLoop,
                      color: isReposted
                          ? AppColors.primaryVibrant
                          : Colors.white,
                      size: 24,
                      strokeWidth: 1.9,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FeedRailAction(
                    label: 'Open comments',
                    countText: commentsLabel,
                    onTap: onOpenComments,
                    icon: const StudioActionIcon(
                      type: StudioActionIconType.comment,
                      color: Colors.white,
                      size: 24,
                      strokeWidth: 1.9,
                    ),
                  ),
                ],
              ),
            ),

            // Bottom-left creator info & caption.
            Positioned(
              left: 16,
              right: 76,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            entry.authorAvatarAsset,
                            fit: BoxFit.cover,
                            cacheWidth: 120,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            Text(
                              entry.authorHandle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    entry.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      height: 1.38,
                      fontWeight: FontWeight.w500,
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

class _FeedRailAction extends StatelessWidget {
  const _FeedRailAction({
    required this.label,
    required this.countText,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String countText;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, $countText',
      child: SpringPressable(
        pressedScale: 0.88,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppTheme.minTouchTarget,
            minHeight: AppTheme.minTouchTarget,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(
                countText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 6,
                      offset: Offset(0, 1),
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

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.avatarAsset,
    required this.title,
    required this.timeAgo,
  });

  final String avatarAsset;
  final String title;
  final String timeAgo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(radius: 18, backgroundImage: AssetImage(avatarAsset)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timeAgo,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
