import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';
import 'package:shotti_app/features/friends/presentation/friendship_controller.dart';
import 'package:shotti_app/features/social/domain/cloud_post.dart';
import 'package:shotti_app/features/social/presentation/social_controller.dart';

/// Friends camera circle screen surfacing open friend requests, active story
/// recreations, reference-pair feed cards, and people discovery without hiding
/// actions behind a burger menu.
class FriendsChallengesScreen extends ConsumerStatefulWidget {
  const FriendsChallengesScreen({super.key});

  @override
  ConsumerState<FriendsChallengesScreen> createState() =>
      _FriendsChallengesScreenState();
}

class _FriendsChallengesScreenState
    extends ConsumerState<FriendsChallengesScreen> {
  static const List<String> _segments = ['Feed', 'People'];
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
              children: [
                // Open Friends Header: Challenges pill & + Add pill (no burger menu)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space20,
                    AppTheme.space12,
                    AppTheme.space20,
                    AppTheme.space8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Friends',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Open weekly challenges',
                        child: SpringPressable(
                          pressedScale: 0.96,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            context.push('/challenges');
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppTheme.minTouchTarget,
                            ),
                            child: Center(
                              widthFactor: 1.0,
                              child: Container(
                                key: const Key('friends_challenges_shortcut'),
                                constraints: const BoxConstraints(
                                  minHeight: 38,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.emoji_events_outlined,
                                      size: 15,
                                      color: AppColors.warning,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Challenges',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Semantics(
                        button: true,
                        label: 'Add friend by user ID',
                        child: Tooltip(
                          message: pendingCount > 0
                              ? 'Add friend ($pendingCount pending)'
                              : 'Add friend',
                          child: SpringPressable(
                            pressedScale: 0.95,
                            onTap: () => _onAddFriendTap(effectiveUserId),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppTheme.minTouchTarget,
                              ),
                              child: Center(
                                widthFactor: 1.0,
                                child: Container(
                                  key: const Key('friends_add_button'),
                                  constraints: const BoxConstraints(
                                    minHeight: 38,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.textPrimary,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.add_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        pendingCount > 0
                                            ? 'Add ($pendingCount)'
                                            : 'Add',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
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

                // Editorial Underline Tab Bar (Feed | People)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space20,
                    AppTheme.space4,
                    AppTheme.space20,
                    AppTheme.space12,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: List.generate(_segments.length, (i) {
                          final active = i == _selectedSegment;
                          final label = i == 1 && pendingCount > 0
                              ? '${_segments[i]} ($pendingCount)'
                              : _segments[i];
                          return Expanded(
                            child: Semantics(
                              button: true,
                              selected: active,
                              label: label,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedSegment = i);
                                },
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: AppTheme.minTouchTarget,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: Text(
                                          label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: active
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
                                          color: active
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
                        }),
                      ),
                      const Divider(height: 1),
                    ],
                  ),
                ),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.state,
                    ),
                    switchInCurve: AppMotion.easeOutExpo,
                    child: switch (_selectedSegment) {
                      0 => _AllFriendsFeedView(
                        key: const ValueKey('tab_feed'),
                        currentUserId: effectiveUserId,
                        likedDemoPostIds: _likedDemoPostIds,
                        bookmarkedDemoPostIds: _bookmarkedDemoPostIds,
                        demoShareIncrements: _demoShareIncrements,
                        demoSendIncrements: _demoSendIncrements,
                        demoPostComments: _demoPostComments,
                        onToggleDemoLike: _toggleDemoLike,
                        onToggleDemoBookmark: _toggleDemoBookmark,
                        onRecreateDemoPost: (post) => _recreateAssetInCamera(
                          '${post.id}_ref',
                          '${post.authorName}\'s Frame',
                          post.referenceAsset,
                          post.caption,
                        ),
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
                      _ => _PeopleCircleView(
                        key: const ValueKey('tab_people'),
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
    required this.onRecreateDemoPost,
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
  final ValueChanged<DemoFriendPost> onRecreateDemoPost;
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
          bottom: AppTheme.floatingNavBottomClearance + 28,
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
                      onRecreateShot: () => onRecreateDemoPost(demoPost),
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
        physics: const ClampingScrollPhysics(),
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
          width: 60,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.background,
                      border: Border.all(
                        color: AppColors.primaryVibrant,
                        width: 2,
                      ),
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primaryVibrant, AppColors.primary],
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.studioBorder,
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Add Story',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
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
      width: 60,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.background,
              border: Border.all(
                color: isOnline
                    ? AppColors.primaryVibrant
                    : AppColors.studioBorder,
                width: isOnline ? 2 : 1,
              ),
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
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isOnline ? FontWeight.w600 : FontWeight.w400,
              color: isOnline ? AppColors.textPrimary : AppColors.navInactive,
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
    required this.onRecreateShot,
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
  final VoidCallback onRecreateShot;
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
    final int likeCount = post.initialLikes + (widget.isLiked ? 1 : 0);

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
                  radius: 17,
                  backgroundColor: AppColors.primaryTint,
                  backgroundImage: AssetImage(post.authorAvatarAsset),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${post.timeAgo} · Recreation study',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.navInactive,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Post options',
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minTouchTarget,
                    minHeight: AppTheme.minTouchTarget,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _showDemoPostOptionsSheet(context, post);
                  },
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
                  Image.asset(primaryAsset, fit: BoxFit.cover, cacheWidth: 720),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Semantics(
                      button: true,
                      label: 'Swap reference and recreation view',
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () =>
                                _showReferencePrimary = !_showReferencePrimary,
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
                            child: Image.asset(
                              pipAsset,
                              fit: BoxFit.cover,
                              cacheWidth: 240,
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

          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              button: true,
                              label: 'Like post ($likeCount)',
                              child: SpringPressable(
                                pressedScale: 0.94,
                                onTap: widget.onToggleLike,
                                child: AnimatedContainer(
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.press,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.isLiked
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        widget.isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        size: 19,
                                        color: widget.isLiked
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$likeCount',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: widget.isLiked
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Semantics(
                              button: true,
                              label: 'Comments (${widget.comments.length})',
                              child: SpringPressable(
                                pressedScale: 0.94,
                                onTap: _openDemoCommentsSheet,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${widget.comments.length}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Semantics(
                              button: true,
                              label: widget.isBookmarked
                                  ? 'Remove bookmark'
                                  : 'Bookmark post',
                              child: SpringPressable(
                                pressedScale: 0.94,
                                onTap: widget.onToggleBookmark,
                                child: SizedBox(
                                  width: AppTheme.minTouchTarget,
                                  height: AppTheme.minTouchTarget,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: AppMotion.resolveDuration(
                                        context,
                                        AppMotion.press,
                                      ),
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: widget.isBookmarked
                                            ? AppColors.primary
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        widget.isBookmarked
                                            ? Icons.bookmark_rounded
                                            : Icons.bookmark_outline_rounded,
                                        size: 19,
                                        color: widget.isBookmarked
                                            ? Colors.white
                                            : AppColors.textSecondary,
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
                    const SizedBox(width: 8),
                    SpringPressable(
                      pressedScale: 0.95,
                      onTap: widget.onRecreateShot,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.camera_alt_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Try Ref',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  post.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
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

class _PeopleCircleView extends ConsumerWidget {
  const _PeopleCircleView({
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
    final realFriends = currentUserId != null
        ? ref.watch(acceptedFriendsProvider(currentUserId!))
        : <Friendship>[];
    final pending = currentUserId != null
        ? ref.watch(pendingRequestsProvider(currentUserId!))
        : <Friendship>[];
    final onlineDemoFriends = DemoShowcaseCatalog.demoFriends
        .where((f) => f.isOnline)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space20,
        AppTheme.space8,
        AppTheme.space20,
        AppTheme.floatingNavBottomClearance + 28,
      ),
      children: [
        // Direct Invite Card
        Container(
          padding: const EdgeInsets.all(AppTheme.space16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.studioBorder),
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
          'Your Circle (${onlineDemoFriends.length + realFriends.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.space12),

        ...realFriends.map(
          (f) => _FriendCard(friendship: f, currentUserId: currentUserId!),
        ),
        ...onlineDemoFriends.map(
          (friend) => Container(
            margin: const EdgeInsets.only(bottom: AppTheme.space8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(color: AppColors.studioBorder),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 2,
              ),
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
                        color: AppColors.onlineIndicator,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
              border: Border.all(color: AppColors.studioBorder),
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
                SpringPressable(
                  pressedScale: 0.95,
                  onTap: () => onToggleRequest(person.id, person.name),
                  child: AnimatedContainer(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.press,
                    ),
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isRequested
                          ? AppColors.surfaceSoft
                          : AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isRequested) ...[
                          const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          isRequested ? 'Requested' : 'Add',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isRequested
                                ? AppColors.textSecondary
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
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
