import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/challenges/domain/recreation_challenge.dart';
import 'package:shotti_app/features/challenges/presentation/challenge_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/presentation/friendship_controller.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/presentation/social_controller.dart';

/// Friends & Challenges screen matching the reference layout:
/// bold "Friends" header with Add Friend button, vibrant purple sliding
/// segmented toggle ("All", "Active", "Suggestions"), populated horizontal
/// Stories strip ("Add Story", Mika, Kenji, Aira, Drew, Sora), and full-bleed
/// rounded photo feed cards with floating purple heart reactions.
class FriendsChallengesScreen extends ConsumerStatefulWidget {
  const FriendsChallengesScreen({super.key});

  @override
  ConsumerState<FriendsChallengesScreen> createState() =>
      _FriendsChallengesScreenState();
}

class _FriendsChallengesScreenState
    extends ConsumerState<FriendsChallengesScreen> {
  static const List<String> _segments = ['All', 'Active', 'Suggestions'];
  int _selectedSegment = 0;

  // Interactive demo state so likes, bookmarks, shares, sends, comments, and friend requests respond immediately.
  final Set<String> _likedDemoPostIds = {};
  final Set<String> _bookmarkedDemoPostIds = {};
  final Map<String, int> _demoShareIncrements = {};
  final Map<String, int> _demoSendIncrements = {};
  final Map<String, List<({String author, String text})>> _demoPostComments = {
    for (final p in DemoShowcaseCatalog.demoPosts)
      p.id: List.of(p.initialComments),
  };
  final Set<String> _requestedSuggestionIds = {};

  void _onAddFriendTap(String? currentUserId) {
    if (currentUserId == null || currentUserId.isEmpty) {
      AuthModalSheet.show(context);
      return;
    }
    _showAddFriendDialog(context, ref, currentUserId);
  }

  void _toggleDemoLike(String postId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_likedDemoPostIds.contains(postId)) {
        _likedDemoPostIds.remove(postId);
      } else {
        _likedDemoPostIds.add(postId);
      }
    });
  }

  void _toggleDemoBookmark(String postId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_bookmarkedDemoPostIds.contains(postId)) {
        _bookmarkedDemoPostIds.remove(postId);
      } else {
        _bookmarkedDemoPostIds.add(postId);
      }
    });
  }

  Future<void> _sharePost(String authorName, String caption) async {
    HapticFeedback.selectionClick();
    try {
      await SharePlus.instance.share(
        ShareParams(text: '$authorName on Shotti: $caption'),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ready to share $authorName\'s shot')),
        );
      }
    }
  }

  void _showSendToFriendSheet(String authorName) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                Text(
                  'Send $authorName\'s shot to...',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.space12),
                ...DemoShowcaseCatalog.demoFriends
                    .take(4)
                    .map(
                      (friend) => ListTile(
                        leading: CircleAvatar(
                          backgroundImage: AssetImage(friend.avatarAsset),
                        ),
                        title: Text(friend.name),
                        subtitle: Text(friend.handle),
                        trailing: FilledButton(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Sent to ${friend.name}'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: const Text('Send'),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFriendsMenuSheet(String? effectiveUserId) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                Text(
                  'Friends & Community',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.space12),
                ListTile(
                  leading: const Icon(
                    Icons.person_add_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Add friend by ID'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _onAddFriendTap(effectiveUserId);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.emoji_events_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Weekly challenges'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    setState(() => _selectedSegment = 1);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.group_add_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Suggested photographers'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    setState(() => _selectedSegment = 2);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Shoot a story'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    context.push('/capture');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _addDemoComment(String postId, String text) {
    setState(() {
      final list = _demoPostComments.putIfAbsent(postId, () => []);
      list.add((author: 'You', text: text));
    });
  }

  void _toggleSuggestionRequest(String friendId, String name) {
    HapticFeedback.selectionClick();
    final already = _requestedSuggestionIds.contains(friendId);
    setState(() {
      if (already) {
        _requestedSuggestionIds.remove(friendId);
      } else {
        _requestedSuggestionIds.add(friendId);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          already
              ? 'Cancelled request to $name'
              : 'Friend request sent to $name',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _recreateAssetInCamera(
    String id,
    String title,
    String assetPath,
    String tip,
  ) async {
    HapticFeedback.selectionClick();
    await ref
        .read(cameraControllerProvider.notifier)
        .selectSampleReference(
          SampleReferenceItem(
            id: id,
            title: title,
            category: 'Friends',
            description: title,
            assetPath: assetPath,
            tips: tip,
            width: 896,
            height: 1200,
          ),
        );
    if (mounted) {
      context.push('/capture');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final isSignedIn = user != null && !user.isAnonymous;
    final effectiveUserId = isSignedIn ? user.uid : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Clean Friends Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.space20,
                  AppTheme.space12,
                  AppTheme.space12,
                  AppTheme.space8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Friends',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                      ),
                    ),
                    _DoubleLineBurgerButton(
                      onPressed: () => _showFriendsMenuSheet(effectiveUserId),
                    ),
                  ],
                ),
              ),

              // Reference Pill Segmented Control (All | Active | Suggestions)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.space20,
                  AppTheme.space4,
                  AppTheme.space20,
                  AppTheme.space12,
                ),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    border: Border.all(
                      color: AppColors.lavender200.withValues(alpha: 0.65),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final segWidth = constraints.maxWidth / _segments.length;
                      return Stack(
                        children: [
                          AnimatedPositioned(
                            duration: AppMotion.resolveDuration(
                              context,
                              AppMotion.state,
                            ),
                            curve: AppMotion.easeOutExpo,
                            left: _selectedSegment * segWidth,
                            top: 0,
                            bottom: 0,
                            width: segWidth,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    Color(0xFF7D57FF),
                                    AppColors.primary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusFull,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.25,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: List.generate(_segments.length, (i) {
                              final active = i == _selectedSegment;
                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedSegment = i);
                                  },
                                  child: Center(
                                    child: Text(
                                      _segments[i],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: active
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: active
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.resolveDuration(context, AppMotion.state),
                  switchInCurve: AppMotion.easeOutExpo,
                  child: switch (_selectedSegment) {
                    0 => _AllFriendsFeedView(
                      key: const ValueKey('tab_all'),
                      currentUserId: effectiveUserId,
                      likedDemoPostIds: _likedDemoPostIds,
                      bookmarkedDemoPostIds: _bookmarkedDemoPostIds,
                      demoShareIncrements: _demoShareIncrements,
                      demoSendIncrements: _demoSendIncrements,
                      demoPostComments: _demoPostComments,
                      onToggleDemoLike: _toggleDemoLike,
                      onToggleDemoBookmark: _toggleDemoBookmark,
                      onShareDemoPost: (post) {
                        setState(() {
                          _demoShareIncrements[post.id] =
                              (_demoShareIncrements[post.id] ?? 0) + 1;
                        });
                        _sharePost(post.authorName, post.caption);
                      },
                      onSendDemoPost: (post) {
                        setState(() {
                          _demoSendIncrements[post.id] =
                              (_demoSendIncrements[post.id] ?? 0) + 1;
                        });
                        _showSendToFriendSheet(post.authorName);
                      },
                      onAddDemoComment: _addDemoComment,
                      onOpenStory: (friend) => _showStoryPreview(
                        context,
                        friend,
                        onRecreate: () => _recreateAssetInCamera(
                          friend.id,
                          '${friend.name}\'s Shot',
                          friend.avatarAsset,
                          'Match ${friend.name}\'s framing gently with the ghost guide.',
                        ),
                      ),
                    ),
                    1 => _ActiveChallengesView(
                      key: const ValueKey('tab_active'),
                      currentUserId: effectiveUserId,
                      onRecreateChallenge: (chal) => _recreateAssetInCamera(
                        chal.id,
                        chal.title,
                        chal.imageAsset,
                        chal.tip,
                      ),
                    ),
                    _ => _SuggestionsRequestsView(
                      key: const ValueKey('tab_suggestions'),
                      currentUserId: effectiveUserId,
                      requestedIds: _requestedSuggestionIds,
                      onToggleRequest: _toggleSuggestionRequest,
                      onAddFriendTap: () => _onAddFriendTap(effectiveUserId),
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStoryPreview(
    BuildContext context,
    DemoFriendProfile friend, {
    required VoidCallback onRecreate,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: AssetImage(friend.avatarAsset),
                    ),
                    const SizedBox(width: AppTheme.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friend.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            friend.statusText,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: 'Close story preview',
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.space16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Image.asset(friend.avatarAsset, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    onRecreate();
                  },
                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  label: Text('Recreate ${friend.name}\'s shot'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AllFriendsFeedView extends ConsumerWidget {
  const _AllFriendsFeedView({
    super.key,
    required this.currentUserId,
    required this.likedDemoPostIds,
    required this.bookmarkedDemoPostIds,
    required this.demoShareIncrements,
    required this.demoSendIncrements,
    required this.demoPostComments,
    required this.onToggleDemoLike,
    required this.onToggleDemoBookmark,
    required this.onShareDemoPost,
    required this.onSendDemoPost,
    required this.onAddDemoComment,
    required this.onOpenStory,
  });

  final String? currentUserId;
  final Set<String> likedDemoPostIds;
  final Set<String> bookmarkedDemoPostIds;
  final Map<String, int> demoShareIncrements;
  final Map<String, int> demoSendIncrements;
  final Map<String, List<({String author, String text})>> demoPostComments;
  final ValueChanged<String> onToggleDemoLike;
  final ValueChanged<String> onToggleDemoBookmark;
  final ValueChanged<DemoFriendPost> onShareDemoPost;
  final ValueChanged<DemoFriendPost> onSendDemoPost;
  final void Function(String postId, String text) onAddDemoComment;
  final ValueChanged<DemoFriendProfile> onOpenStory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedState = ref.watch(socialFeedNotifierProvider);
    final realFriends = currentUserId != null
        ? ref.watch(acceptedFriendsProvider(currentUserId!))
        : <Friendship>[];
    final realPosts = feedState.value ?? const <CloudPost>[];

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(socialFeedNotifierProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.only(
          bottom: AppTheme.floatingNavBottomClearance,
        ),
        children: [
          // Horizontal Stories / Active Friends Strip
          _StoriesStrip(
            realFriends: realFriends,
            currentUserId: currentUserId ?? '',
            onAddStory: () => context.push('/capture'),
            onTapDemoFriend: onOpenStory,
          ),

          const SizedBox(height: AppTheme.space20),

          // Live Cloud Posts (when present)
          if (realPosts.isNotEmpty)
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

          // Populated Demo Friends Activity Feed
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
            child: Column(
              children: DemoShowcaseCatalog.demoPosts
                  .map(
                    (demoPost) => _DemoFeedPostCard(
                      post: demoPost,
                      isLiked: likedDemoPostIds.contains(demoPost.id),
                      isBookmarked: bookmarkedDemoPostIds.contains(demoPost.id),
                      shareCount:
                          demoPost.initialShares +
                          (demoShareIncrements[demoPost.id] ?? 0),
                      sendCount:
                          demoPost.initialSends +
                          (demoSendIncrements[demoPost.id] ?? 0),
                      comments: demoPostComments[demoPost.id] ?? const [],
                      onToggleLike: () => onToggleDemoLike(demoPost.id),
                      onToggleBookmark: () => onToggleDemoBookmark(demoPost.id),
                      onShare: () => onShareDemoPost(demoPost),
                      onSend: () => onSendDemoPost(demoPost),
                      onAddComment: (text) =>
                          onAddDemoComment(demoPost.id, text),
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

class _StoriesStrip extends StatelessWidget {
  const _StoriesStrip({
    required this.realFriends,
    required this.currentUserId,
    required this.onAddStory,
    required this.onTapDemoFriend,
  });

  final List<Friendship> realFriends;
  final String currentUserId;
  final VoidCallback onAddStory;
  final ValueChanged<DemoFriendProfile> onTapDemoFriend;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 94,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space20),
        children: [
          _AddStoryAvatar(onTap: onAddStory),
          const SizedBox(width: AppTheme.space16),
          ...realFriends.map((f) {
            final otherName = f.senderId == currentUserId
                ? f.receiverDisplayName
                : f.senderDisplayName;
            final firstName = otherName.trim().split(' ').first;
            return Padding(
              padding: const EdgeInsets.only(right: AppTheme.space16),
              child: _FriendStoryAvatar(
                name: firstName.isEmpty ? 'Friend' : firstName,
                initial: firstName.isNotEmpty
                    ? firstName[0].toUpperCase()
                    : '?',
                isOnline: true,
              ),
            );
          }),
          ...DemoShowcaseCatalog.demoFriends.map((friend) {
            return Padding(
              padding: const EdgeInsets.only(right: AppTheme.space16),
              child: GestureDetector(
                onTap: () => onTapDemoFriend(friend),
                child: _FriendStoryAvatar(
                  name: friend.name,
                  initial: friend.name[0],
                  avatarAsset: friend.avatarAsset,
                  isOnline: friend.isOnline,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AddStoryAvatar extends StatelessWidget {
  const _AddStoryAvatar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add Story — open camera',
      child: SpringPressable(
        pressedScale: 0.94,
        onTap: onTap,
        child: SizedBox(
          width: 66,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: const Color(0xFF7B57FF),
                        width: 2,
                      ),
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF8360FF), AppColors.primary],
                        ),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Add Story',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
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
}

class _FriendStoryAvatar extends StatelessWidget {
  const _FriendStoryAvatar({
    required this.name,
    required this.initial,
    required this.isOnline,
    this.avatarAsset,
  });

  final String name;
  final String initial;
  final bool isOnline;
  final String? avatarAsset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 66,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lavender400, width: 2),
                ),
                child: ClipOval(
                  child: avatarAsset != null
                      ? Image.asset(
                          avatarAsset!,
                          fit: BoxFit.cover,
                          cacheWidth: 160,
                        )
                      : CircleAvatar(
                          backgroundColor: AppColors.primaryTint,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                ),
              ),
              if (isOnline)
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoFeedPostCard extends StatefulWidget {
  const _DemoFeedPostCard({
    required this.post,
    required this.isLiked,
    required this.isBookmarked,
    required this.shareCount,
    required this.sendCount,
    required this.comments,
    required this.onToggleLike,
    required this.onToggleBookmark,
    required this.onShare,
    required this.onSend,
    required this.onAddComment,
  });

  final DemoFriendPost post;
  final bool isLiked;
  final bool isBookmarked;
  final int shareCount;
  final int sendCount;
  final List<({String author, String text})> comments;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleBookmark;
  final VoidCallback onShare;
  final VoidCallback onSend;
  final ValueChanged<String> onAddComment;

  @override
  State<_DemoFeedPostCard> createState() => _DemoFeedPostCardState();
}

class _DemoFeedPostCardState extends State<_DemoFeedPostCard> {
  bool _showReferencePrimary = false;

  void _showDemoPostOptionsSheet(BuildContext context, DemoFriendPost post) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                Text(
                  '${post.authorName}\'s Shot',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.space12),
                ListTile(
                  leading: const Icon(
                    Icons.compare_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    _showReferencePrimary
                        ? 'Show recreation photo'
                        : 'Show reference photo',
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    setState(
                      () => _showReferencePrimary = !_showReferencePrimary,
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.ios_share_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Share shot'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    widget.onShare();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    widget.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    widget.isBookmarked
                        ? 'Remove from Saved'
                        : 'Save reference',
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    widget.onToggleBookmark();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openDemoCommentsSheet() {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Container(
              height: 440 + bottomInset,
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
                      child: ListView.builder(
                        itemCount: widget.comments.length,
                        itemBuilder: (_, idx) {
                          final c = widget.comments[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.primaryTint,
                                  child: Text(
                                    c.author[0].toUpperCase(),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.author,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        c.text,
                                        style: const TextStyle(fontSize: 13),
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
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller,
                            decoration: const InputDecoration(
                              hintText: 'Add a framing tip...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.send_rounded,
                            color: AppColors.primary,
                          ),
                          onPressed: () {
                            final text = controller.text.trim();
                            if (text.isNotEmpty) {
                              controller.clear();
                              widget.onAddComment(text);
                              setModalState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final primaryAsset = _showReferencePrimary
        ? post.referenceAsset
        : post.recreationAsset;
    final pipAsset = _showReferencePrimary
        ? post.recreationAsset
        : post.referenceAsset;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryTint,
                backgroundImage: AssetImage(post.authorAvatarAsset),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            post.authorName,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.lavender200,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      post.timeAgo,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              _DoubleLineBurgerButton(
                tooltip: 'Post options',
                semanticLabel: 'Post options for ${post.authorName}',
                iconSize: const Size(20, 10),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _showDemoPostOptionsSheet(context, post);
                },
              ),
            ],
          ),

          const SizedBox(height: AppTheme.space8),

          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        primaryAsset,
                        fit: BoxFit.cover,
                        cacheWidth: 720,
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusFull,
                            ),
                          ),
                          child: Text(
                            _showReferencePrimary ? 'Reference' : 'Recreation',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _showReferencePrimary =
                                  !_showReferencePrimary,
                            );
                          },
                          child: Container(
                            width: 54,
                            height: 68,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                pipAsset,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                              ),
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

          const SizedBox(height: AppTheme.space4),

          _InstagramPostActionRow(
            isLiked: widget.isLiked,
            isBookmarked: widget.isBookmarked,
            likeCount: post.initialLikes + (widget.isLiked ? 1 : 0),
            commentCount: widget.comments.length,
            shareCount: widget.shareCount,
            sendCount: widget.sendCount,
            onLike: widget.onToggleLike,
            onComment: _openDemoCommentsSheet,
            onShare: widget.onShare,
            onSend: widget.onSend,
            onBookmark: widget.onToggleBookmark,
          ),

          const SizedBox(height: AppTheme.space4),

          Text(
            post.caption,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textPrimary),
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
  bool _isBookmarked = false;
  int _shareCount = 0;
  int _sendCount = 0;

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
      margin: const EdgeInsets.only(bottom: AppTheme.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primaryTint,
                radius: 20,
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
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.ownerDisplayName,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _formatTime(post.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Post options',
                icon: const SizedBox(
                  width: 24,
                  height: 24,
                  child: Center(
                    child: CustomPaint(
                      size: Size(20, 10),
                      painter: _DoubleLineMenuPainter(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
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

          if (post.caption != null && post.caption!.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space8),
          ],

          const SizedBox(height: AppTheme.space12),

          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 1.05,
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
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                      ),
                      child: Text(
                        _showReferencePrimary ? 'Reference' : 'Recreation',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _showReferencePrimary = !_showReferencePrimary,
                        );
                      },
                      child: Container(
                        width: 54,
                        height: 68,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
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

          _InstagramPostActionRow(
            isLiked: hasLiked,
            isBookmarked: _isBookmarked,
            likeCount: post.likeCount,
            commentCount: commentCount,
            shareCount: _shareCount,
            sendCount: _sendCount,
            onLike: () {
              if (currentUserId == null) {
                AuthModalSheet.show(context);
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
              setState(() => _shareCount++);
              try {
                await SharePlus.instance.share(
                  ShareParams(
                    text:
                        '${post.ownerDisplayName} on Shotti: ${post.caption ?? 'Recreation pair'}',
                  ),
                );
              } catch (_) {}
            },
            onSend: () {
              HapticFeedback.selectionClick();
              setState(() => _sendCount++);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ready to send to a friend'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            onBookmark: () {
              HapticFeedback.selectionClick();
              setState(() => _isBookmarked = !_isBookmarked);
            },
          ),

          if (post.caption != null && post.caption!.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space4),
            Text(
              post.caption!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textPrimary),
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
        AuthModalSheet.show(context);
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
        AuthModalSheet.show(context);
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

class _ActiveChallengesView extends ConsumerWidget {
  const _ActiveChallengesView({
    super.key,
    required this.currentUserId,
    required this.onRecreateChallenge,
  });

  final String? currentUserId;
  final ValueChanged<DemoChallengeItem> onRecreateChallenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final realFriends = currentUserId != null
        ? ref.watch(acceptedFriendsProvider(currentUserId!))
        : <Friendship>[];
    final onlineDemoFriends = DemoShowcaseCatalog.demoFriends
        .where((f) => f.isOnline)
        .toList();
    final challengesAsync = currentUserId != null
        ? ref.watch(activeChallengesStreamProvider)
        : const AsyncValue<List<RecreationChallenge>>.data([]);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space20,
        AppTheme.space8,
        AppTheme.space20,
        AppTheme.floatingNavBottomClearance,
      ),
      children: [
        // Streak highlight banner
        Container(
          padding: const EdgeInsets.all(AppTheme.space16),
          margin: const EdgeInsets.only(bottom: AppTheme.space20),
          decoration: BoxDecoration(
            color: AppColors.warningTint,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(
              color: AppColors.sunbeam.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.sunbeam.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.warning,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '4-day recreation streak',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Shoot a recreation within 48 hours to keep it going.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Text(
          'Active Now (${onlineDemoFriends.length + realFriends.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.space12),

        ...realFriends.map(
          (f) => _FriendCard(friendship: f, currentUserId: currentUserId!),
        ),
        ...onlineDemoFriends.map(
          (friend) => Container(
            margin: const EdgeInsets.only(bottom: AppTheme.space12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(color: AppColors.divider),
            ),
            child: ListTile(
              leading: Stack(
                children: [
                  CircleAvatar(backgroundImage: AssetImage(friend.avatarAsset)),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              title: Text(
                friend.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                friend.statusText,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Text(
                '${friend.mutualShots} shots',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: AppTheme.space12),

        Row(
          children: [
            Expanded(
              child: Text(
                'Weekly Challenges',
                style: Theme.of(context).textTheme.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (currentUserId != null)
              FilledButton.icon(
                icon: const Icon(Icons.add_task_rounded, size: 17),
                label: const Text('New Challenge'),
                onPressed: () =>
                    _showCreateChallengeDialog(context, ref, currentUserId!),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.space12),

        ...?challengesAsync.value?.map(
          (c) => _ChallengeCard(challenge: c, currentUserId: currentUserId),
        ),

        ...DemoShowcaseCatalog.demoChallenges.map(
          (chal) => _DemoChallengeCard(
            challenge: chal,
            onRecreate: () => onRecreateChallenge(chal),
          ),
        ),
      ],
    );
  }

  void _showCreateChallengeDialog(
    BuildContext context,
    WidgetRef ref,
    String creatorId,
  ) {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    final descController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Propose a Recreation Challenge'),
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
                  hintText: 'https://res.cloudinary.com/...',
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
              if (title.isNotEmpty && url.isNotEmpty) {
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
                        'Challenge created. Invite friends to submit.',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _DemoChallengeCard extends StatelessWidget {
  const _DemoChallengeCard({required this.challenge, required this.onRecreate});

  final DemoChallengeItem challenge;
  final VoidCallback onRecreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space16),
      padding: const EdgeInsets.all(AppTheme.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: AssetImage(challenge.creatorAvatarAsset),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'By ${challenge.creatorName} • ${challenge.participantsCount} joined',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space12),
          Text(
            challenge.tip,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppTheme.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset(
                challenge.imageAsset,
                fit: BoxFit.cover,
                cacheWidth: 640,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              icon: const Icon(Icons.camera_alt_rounded, size: 16),
              label: const Text('Join & Shoot'),
              onPressed: onRecreate,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionsRequestsView extends ConsumerWidget {
  const _SuggestionsRequestsView({
    super.key,
    required this.currentUserId,
    required this.requestedIds,
    required this.onToggleRequest,
    required this.onAddFriendTap,
  });

  final String? currentUserId;
  final Set<String> requestedIds;
  final void Function(String friendId, String name) onToggleRequest;
  final VoidCallback onAddFriendTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = currentUserId != null
        ? ref.watch(pendingRequestsProvider(currentUserId!))
        : <Friendship>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space20,
        AppTheme.space8,
        AppTheme.space20,
        AppTheme.floatingNavBottomClearance,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppTheme.space16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primaryTint,
                child: Icon(Icons.person_add_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite by User ID',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Send a private friend request to start sharing pairs.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              FilledButton(
                onPressed: onAddFriendTap,
                child: const Text('Invite'),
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
          'Suggested Photographers',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.space12),

        ...DemoShowcaseCatalog.demoSuggestions.map((person) {
          final isRequested = requestedIds.contains(person.id);
          return Container(
            margin: const EdgeInsets.only(bottom: AppTheme.space12),
            padding: const EdgeInsets.all(AppTheme.space12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: AssetImage(person.avatarAsset),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${person.handle} • ${person.mutualShots} mutual references',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        person.statusText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                isRequested
                    ? OutlinedButton(
                        onPressed: () =>
                            onToggleRequest(person.id, person.name),
                        child: const Text('Requested'),
                      )
                    : FilledButton(
                        onPressed: () =>
                            onToggleRequest(person.id, person.name),
                        child: const Text('Add'),
                      ),
              ],
            ),
          );
        }),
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

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge, required this.currentUserId});

  final RecreationChallenge challenge;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space16),
      padding: const EdgeInsets.all(AppTheme.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primaryTint,
                radius: 17,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space12),
          if (challenge.description != null &&
              challenge.description!.isNotEmpty) ...[
            Text(
              challenge.description!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppTheme.space12),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: challenge.referenceImageUrl.startsWith('http')
                  ? Image.network(
                      challenge.referenceImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
          ),
          const SizedBox(height: AppTheme.space12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.collections_rounded, size: 16),
              label: const Text('View Submissions'),
              onPressed: () => _ChallengeEntriesSheet.show(context, challenge),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.surfaceSoft,
      child: const Center(
        child: Icon(Icons.image_outlined, color: AppColors.textMuted, size: 36),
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
      height: 520,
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
                      description: 'Be the first photographer to recreate this composition.',
                    );
                  }
                  return GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: entries.length,
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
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
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                color: Colors.black.withValues(alpha: 0.72),
                                child: Text(
                                  entry.participantDisplayName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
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

class _PendingRequestTile extends ConsumerWidget {
  const _PendingRequestTile({required this.request});

  final Friendship request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: AppColors.divider),
      ),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.primaryTint,
          child: Icon(Icons.person_add_rounded, color: AppColors.primary),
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

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.space12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: AppColors.divider),
      ),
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
          'Active friend • Sharing enabled',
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
                      AuthModalSheet.show(context);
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

/// Aesthetic two-line burger menu icon where the bottom line is ~60% of the
/// top line width, right-aligned for a balanced editorial header or post menu.
class _DoubleLineBurgerButton extends StatelessWidget {
  const _DoubleLineBurgerButton({
    required this.onPressed,
    this.tooltip = 'Menu',
    this.semanticLabel = 'Friends and community menu',
    this.iconSize = const Size(22, 12),
  });

  final VoidCallback onPressed;
  final String tooltip;
  final String semanticLabel;
  final Size iconSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: AppTheme.minTouchTarget,
            height: AppTheme.minTouchTarget,
            child: Center(
              child: CustomPaint(
                size: iconSize,
                painter: const _DoubleLineMenuPainter(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DoubleLineMenuPainter extends CustomPainter {
  const _DoubleLineMenuPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    // Top full-width line
    canvas.drawLine(const Offset(0, 2), Offset(size.width, 2), paint);
    // Bottom ~60% width line, right-aligned
    canvas.drawLine(
      Offset(size.width * 0.40, size.height - 2),
      Offset(size.width, size.height - 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DoubleLineMenuPainter oldDelegate) =>
      oldDelegate.color != color;
}

enum _SoftSocialIconKind { heart, comment, share, send, bookmark }

/// Instagram-style single-row icon bar with larger, friendly rounded icons
/// followed closely by tabular numeric counts (Heart, Comment, Circular Repost,
/// Send on the left; clean Bookmark icon without numbers on the far right).
class _InstagramPostActionRow extends StatelessWidget {
  const _InstagramPostActionRow({
    required this.isLiked,
    required this.isBookmarked,
    required this.likeCount,
    required this.commentCount,
    required this.shareCount,
    required this.sendCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onSend,
    required this.onBookmark,
  });

  final bool isLiked;
  final bool isBookmarked;
  final int likeCount;
  final int commentCount;
  final int shareCount;
  final int sendCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onSend;
  final VoidCallback onBookmark;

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
                count: shareCount,
                iconColor: AppColors.textPrimary,
                countColor: AppColors.textSecondary,
                semanticLabel: 'Repost or share, $shareCount',
                onPressed: onShare,
              ),
              _ActionMetricButton(
                kind: _SoftSocialIconKind.send,
                isActive: false,
                count: sendCount,
                iconColor: AppColors.textPrimary,
                countColor: AppColors.textSecondary,
                semanticLabel: 'Send post to friend, $sendCount',
                onPressed: onSend,
              ),
            ],
          ),
        ),
        _ActionMetricButton(
          kind: _SoftSocialIconKind.bookmark,
          isActive: isBookmarked,
          count: null,
          iconColor: isBookmarked ? AppColors.primary : AppColors.textPrimary,
          countColor: AppColors.textSecondary,
          semanticLabel: isBookmarked ? 'Remove bookmark' : 'Bookmark post',
          onPressed: onBookmark,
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
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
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
        // Friendly circular dual-arrow repost icon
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

      case _SoftSocialIconKind.send:
        // Friendly rounded tilted paper plane with blunted curves (less pointed)
        final plane = Path()
          ..moveTo(18.3, 4.8)
          ..quadraticBezierTo(20.2, 4.2, 19.5, 6.2)
          ..lineTo(15.1, 18.2)
          ..quadraticBezierTo(14.3, 20.1, 13.0, 18.4)
          ..lineTo(10.6, 13.8)
          ..quadraticBezierTo(10.3, 13.3, 9.8, 13.0)
          ..lineTo(5.3, 10.7)
          ..quadraticBezierTo(3.6, 9.5, 5.6, 8.7)
          ..close();
        canvas.drawPath(plane, strokePaint);
        canvas.drawLine(
          const Offset(10.6, 13.2),
          const Offset(18.6, 5.5),
          strokePaint,
        );

      case _SoftSocialIconKind.bookmark:
        final ribbon = Path()
          ..moveTo(6.2, 7.3)
          ..quadraticBezierTo(6.2, 4.3, 9.2, 4.3)
          ..lineTo(14.8, 4.3)
          ..quadraticBezierTo(17.8, 4.3, 17.8, 7.3)
          ..lineTo(17.8, 18.1)
          ..quadraticBezierTo(17.8, 19.8, 16.3, 18.8)
          ..quadraticBezierTo(13.8, 17.0, 12.6, 16.2)
          ..quadraticBezierTo(12.0, 15.8, 11.4, 16.2)
          ..quadraticBezierTo(10.2, 17.0, 7.7, 18.8)
          ..quadraticBezierTo(6.2, 19.8, 6.2, 18.1)
          ..close();
        if (isActive) {
          canvas.drawPath(ribbon, fillPaint);
        }
        canvas.drawPath(ribbon, strokePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SoftSocialIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.isActive != isActive;
}
