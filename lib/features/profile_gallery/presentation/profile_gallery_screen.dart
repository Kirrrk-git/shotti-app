import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/friends/presentation/friendship_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_detail_sheet.dart';

/// Editorial Profile screen modeled on the reference profile layout:
/// top cover banner with overlapping centered circular avatar, centered name
/// and handle, 3-column stats strip, two pill CTA buttons, 3-tab underline
/// switcher (Creations, Collections, Saved), and a 2-column rounded media grid.
class ProfileGalleryScreen extends ConsumerStatefulWidget {
  const ProfileGalleryScreen({super.key});

  @override
  ConsumerState<ProfileGalleryScreen> createState() =>
      _ProfileGalleryScreenState();
}

class _ProfileGalleryScreenState extends ConsumerState<ProfileGalleryScreen> {
  static const List<String> _tabs = ['Creations', 'Collections', 'Saved'];
  static const List<String> _demoViewCounts = [
    '2.2K',
    '2.28K',
    '1.9K',
    '3.4K',
    '1.4K',
    '4.1K',
  ];

  int _selectedTab = 0;
  String? _customName;
  String? _customBio;

  Future<void> _openSampleInCamera(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    await ref
        .read(cameraControllerProvider.notifier)
        .selectSampleReference(sample);
    if (mounted) {
      context.push('/capture');
    }
  }

  void _showEditProfileSheet(
    BuildContext context, {
    required String displayName,
    required String bio,
    required bool isConnected,
  }) {
    HapticFeedback.selectionClick();
    final nameController = TextEditingController(text: displayName);
    final bioController = TextEditingController(text: bio);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppTheme.radiusLarge),
              ),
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
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Edit Studio Profile',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bioController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Bio'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (!isConnected)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              AuthModalSheet.show(context);
                            },
                            child: const Text('Sign In'),
                          ),
                        ),
                      if (!isConnected) const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              final nextName = nameController.text.trim();
                              final nextBio = bioController.text.trim();
                              if (nextName.isNotEmpty) _customName = nextName;
                              if (nextBio.isNotEmpty) _customBio = nextBio;
                            });
                            Navigator.of(sheetCtx).pop();
                          },
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      bioController.dispose();
    });
  }

  void _shareProfile(String handle) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: 'shotti.app/$handle'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied profile link for $handle'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final authState = ref.watch(authNotifierProvider);
    final savedIds = ref.watch(savedLookbookProvider);
    final user = authState.value;
    final isConnected = user != null && !user.isAnonymous;

    final pairs = recreationsAsync.value ?? const <RecreationPair>[];
    final friendsCount = isConnected
        ? ref.watch(acceptedFriendsProvider(user.uid)).length
        : DemoShowcaseCatalog.demoFriends.length;

    final displayName = _customName?.isNotEmpty == true
        ? _customName!
        : (isConnected ? user.effectiveName : 'Local Guest');
    final handle = isConnected
        ? '@${(user.email?.split('@').first ?? user.effectiveName).toLowerCase().replaceAll(' ', '')}'
        : '@local_studio';
    final bio = _customBio?.isNotEmpty == true
        ? _customBio!
        : (user?.bio?.isNotEmpty == true
              ? user!.bio!
              : 'Golden hour studies & café flatlays');

    final demoPairs = DemoShowcaseCatalog.demoProfilePairs;
    final totalPosts = pairs.length + demoPairs.length;
    final savedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: StudioContentFrame(
        child: ListView(
          padding: const EdgeInsets.only(
            bottom: AppTheme.floatingNavBottomClearance + 28,
          ),
          children: [
            // Full-bleed top cover banner + overlapping centered avatar.
            _ProfileCoverHeader(
              isConnected: isConnected,
              avatarUrl: user?.avatarUrl,
              onAccountTap: () {
                HapticFeedback.selectionClick();
                AuthModalSheet.show(context);
              },
            ),

            const SizedBox(height: 12),

            // Centered Display Name + @handle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    handle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3-column stats row (Posts | Followers | Following)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: _ProfileStatColumn(
                      value: '$totalPosts',
                      label: 'Posts',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppColors.studioBorder.withValues(alpha: 0.7),
                  ),
                  Expanded(
                    child: _ProfileStatColumn(
                      value: '${friendsCount * 12}',
                      label: 'Followers',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppColors.studioBorder.withValues(alpha: 0.7),
                  ),
                  Expanded(
                    child: _ProfileStatColumn(
                      value: '${savedItems.length + 18}',
                      label: 'Following',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Two centered pill CTA buttons matching Image 1 right screen.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Edit profile',
                      child: SpringPressable(
                        key: const Key('profile_edit_button'),
                        pressedScale: 0.96,
                        onTap: () => _showEditProfileSheet(
                          context,
                          displayName: displayName,
                          bio: bio,
                          isConnected: isConnected,
                        ),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Center(
                            child: Text(
                              'Edit Profile',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Share profile link',
                      child: SpringPressable(
                        pressedScale: 0.96,
                        onTap: () => _shareProfile(handle),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Center(
                            child: Text(
                              'Share',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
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

            const SizedBox(height: 22),

            // 3-tab underline bar: Creations | Collections | Saved
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: List.generate(_tabs.length, (index) {
                      final bool isSelected = _selectedTab == index;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedTab = index);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Text(
                                  _tabs[index],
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
                                height: 2.2,
                                width: isSelected ? 74 : 0,
                                decoration: BoxDecoration(
                                  color: AppColors.textPrimary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Divider(
                  height: 1,
                  color: AppColors.studioBorder.withValues(alpha: 0.75),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 2-column rounded-corner media grid for the selected tab.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: switch (_selectedTab) {
                0 => _buildCreationsGrid(context, pairs, demoPairs),
                1 => _buildCollectionsGrid(context),
                _ => _buildSavedGrid(context, savedItems),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreationsGrid(
    BuildContext context,
    List<RecreationPair> localPairs,
    List<DemoProfilePair> demoPairs,
  ) {
    final int totalCount = localPairs.length + demoPairs.length;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        final String views = _demoViewCounts[index % _demoViewCounts.length];
        if (index < localPairs.length) {
          final pair = localPairs[index];
          return _ProfileMediaTile(
            imageWidget: Image.file(
              File(pair.recreationImagePath),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Container(color: AppColors.surfaceSoft),
            ),
            metricLabel: views,
            onTap: () => RecreationDetailSheet.show(context, pair),
          );
        }
        final demo = demoPairs[index - localPairs.length];
        return _ProfileMediaTile(
          imageWidget: Image.asset(
            demo.recreationAsset,
            fit: BoxFit.cover,
            cacheWidth: 480,
          ),
          metricLabel: views,
          onTap: () => _openSampleInCamera(demo.sample),
        );
      },
    );
  }

  Widget _buildCollectionsGrid(BuildContext context) {
    final collections = DemoShowcaseCatalog.demoCollections;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemCount: collections.length,
      itemBuilder: (context, index) {
        final pack = collections[index];
        return _ProfileMediaTile(
          imageWidget: Image.asset(
            pack.coverAsset,
            fit: BoxFit.cover,
            cacheWidth: 480,
          ),
          metricLabel: '${pack.title} · ${pack.countLabel}',
          showEyeIcon: false,
          onTap: () => _openSampleInCamera(pack.sample),
        );
      },
    );
  }

  Widget _buildSavedGrid(
    BuildContext context,
    List<DemoShowcaseItem> savedItems,
  ) {
    if (savedItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        child: Column(
          children: [
            Icon(
              Icons.bookmark_outline_rounded,
              size: 34,
              color: AppColors.textMuted.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 10),
            const Text(
              'No saved references yet',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Bookmark shots in Discover or Search to collect them here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemCount: savedItems.length,
      itemBuilder: (context, index) {
        final item = savedItems[index];
        return _ProfileMediaTile(
          imageWidget: Image.asset(
            item.sample.assetPath,
            fit: BoxFit.cover,
            cacheWidth: 480,
          ),
          metricLabel: item.formattedLikes,
          onTap: () => _openSampleInCamera(item.sample),
        );
      },
    );
  }
}

class _ProfileCoverHeader extends StatelessWidget {
  const _ProfileCoverHeader({
    required this.isConnected,
    required this.avatarUrl,
    required this.onAccountTap,
  });

  final bool isConnected;
  final String? avatarUrl;
  final VoidCallback onAccountTap;

  static const double _bannerHeight = 168.0;
  static const double _avatarSize = 90.0;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;
    final double coverTotalHeight = _bannerHeight + topInset;

    return SizedBox(
      height: coverTotalHeight + (_avatarSize / 2),
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          // Top full-bleed cover photo.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: coverTotalHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/demo_gallery/demo_floral_portrait.jpg',
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.28),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Top-right account/settings circle button.
          Positioned(
            top: topInset + 10,
            right: 16,
            child: Semantics(
              button: true,
              label: 'Account settings',
              child: SpringPressable(
                pressedScale: 0.92,
                onTap: onAccountTap,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.90),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.settings_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),

          // Centered circular user avatar overlapping the banner bottom edge.
          Positioned(
            top: coverTotalHeight - (_avatarSize / 2),
            child: Container(
              width: _avatarSize,
              height: _avatarSize,
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipOval(
                child: isConnected && avatarUrl != null && avatarUrl!.isNotEmpty
                    ? Image.network(
                        avatarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ShottiMascot.avatar(size: _avatarSize - 7),
                      )
                    : const ShottiMascot.avatar(size: _avatarSize - 7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatColumn extends StatelessWidget {
  const _ProfileStatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ProfileMediaTile extends StatelessWidget {
  const _ProfileMediaTile({
    required this.imageWidget,
    required this.metricLabel,
    required this.onTap,
    this.showEyeIcon = true,
  });

  final Widget imageWidget;
  final String metricLabel;
  final VoidCallback onTap;
  final bool showEyeIcon;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.97,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                    stops: const [0.58, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              bottom: 10,
              right: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showEyeIcon) ...[
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      size: 13.5,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      metricLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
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
