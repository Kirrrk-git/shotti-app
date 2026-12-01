import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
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

/// Profile & Gallery screen faithfully matching the reference layout:
/// top-right settings gear, centered avatar with purple badge, name/handle/bio,
/// 3-column stats row, full-width pill "Edit Profile" button, underline tabs
/// ("Creations", "Saved", "Collections"), and populated 3-column staggered grids.
class ProfileGalleryScreen extends ConsumerStatefulWidget {
  const ProfileGalleryScreen({super.key});

  @override
  ConsumerState<ProfileGalleryScreen> createState() =>
      _ProfileGalleryScreenState();
}

class _ProfileGalleryScreenState extends ConsumerState<ProfileGalleryScreen> {
  static const List<String> _tabs = ['Creations', 'Saved', 'Collections'];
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
              : 'Shoot. Recreate. Repeat.');

    final savedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final demoCreations = DemoShowcaseCatalog.demoProfileCreations;
    final totalShotsCount = pairs.length + demoCreations.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(
              top: AppTheme.space8,
              bottom: AppTheme.floatingNavBottomClearance,
            ),
            children: [
              // Top bar with Settings gear icon
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppIconButton(
                      icon: Icons.settings_outlined,
                      semanticLabel: 'Studio settings and privacy',
                      tooltip: 'Settings & privacy',
                      onPressed: () => _showSettingsSheet(context, isConnected),
                    ),
                  ],
                ),
              ),

              // Centered Profile Avatar with purple corner badge
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 98,
                      height: 98,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.lavender50,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child:
                            isConnected &&
                                user.avatarUrl != null &&
                                user.avatarUrl!.startsWith('http')
                            ? Image.network(
                                user.avatarUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const ShottiMascot.avatar(size: 92),
                              )
                            : const ShottiMascot.avatar(size: 92),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 2,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF8360FF), AppColors.primary],
                          ),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space12),

              // Display Name, Handle & Bio
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space24,
                ),
                child: Column(
                  children: [
                    Text(
                      displayName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      handle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            bio,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space20),

              // 3-Column Stats Row
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space24,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ProfileStatColumn(
                      value: '$totalShotsCount',
                      label: 'Shots',
                    ),
                    _ProfileStatColumn(
                      value: '$friendsCount',
                      label: 'Friends',
                    ),
                    _ProfileStatColumn(
                      value: '${savedItems.length}',
                      label: 'Saved',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space20),

              // Full-Width Pill "Edit Profile" Button
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space24,
                ),
                child: Semantics(
                  button: true,
                  label: 'Edit Profile',
                  child: SpringPressable(
                    pressedScale: 0.98,
                    onTap: () => _showEditProfileSheet(
                      context,
                      displayName: displayName,
                      bio: bio,
                      isConnected: isConnected,
                    ),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                        border: Border.all(
                          color: AppColors.lavender200.withValues(alpha: 0.7),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.05,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'Edit Profile',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppTheme.space24),

              // 3-Tab Underline Switcher
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space20,
                ),
                child: Column(
                  children: [
                    Row(
                      children: List.generate(_tabs.length, (index) {
                        final active = index == _selectedTab;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedTab = index);
                            },
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    _tabs[index],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: active
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.state,
                                  ),
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    const Divider(height: 1),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space16),

              // Tab Content Grid
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space20,
                ),
                child: switch (_selectedTab) {
                  0 => _buildCreationsGrid(context, pairs, demoCreations),
                  1 => _buildSavedGrid(savedItems),
                  _ => _buildCollectionsGrid(
                    DemoShowcaseCatalog.demoCollections,
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreationsGrid(
    BuildContext context,
    List<RecreationPair> realPairs,
    List<DemoShowcaseItem> demoCreations,
  ) {
    final totalCount = realPairs.length + demoCreations.length;
    return _ThreeColumnStaggeredGrid(
      itemCount: totalCount,
      itemBuilder: (index, aspectRatio) {
        if (index < realPairs.length) {
          final pair = realPairs[index];
          return _LocalPairGridTile(
            pair: pair,
            aspectRatio: aspectRatio,
            onTap: () => RecreationDetailSheet.show(context, pair),
          );
        }
        final demoItem = demoCreations[index - realPairs.length];
        return _SampleGridTile(
          sample: demoItem.sample,
          aspectRatio: aspectRatio,
          onTap: () => _openSampleInCamera(demoItem.sample),
        );
      },
    );
  }

  Widget _buildSavedGrid(List<DemoShowcaseItem> savedItems) {
    if (savedItems.isEmpty) {
      return AppEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'No saved references',
        description: 'Bookmark references from Explore to keep your favorite inspirations handy.',
        actionLabel: 'Browse Explore',
        onActionPressed: () => context.go('/explore'),
      );
    }

    return _ThreeColumnStaggeredGrid(
      itemCount: savedItems.length,
      itemBuilder: (index, aspectRatio) {
        final item = savedItems[index];
        return _SampleGridTile(
          sample: item.sample,
          aspectRatio: aspectRatio,
          badgeLabel: item.formattedLikes,
          onTap: () => _openSampleInCamera(item.sample),
        );
      },
    );
  }

  Widget _buildCollectionsGrid(List<DemoCollectionPack> collections) {
    return _ThreeColumnStaggeredGrid(
      itemCount: collections.length,
      itemBuilder: (index, aspectRatio) {
        final pack = collections[index];
        return _CollectionPackTile(
          pack: pack,
          aspectRatio: aspectRatio,
          onTap: () => _openSampleInCamera(pack.sample),
        );
      },
    );
  }

  void _showEditProfileSheet(
    BuildContext context, {
    required String displayName,
    required String bio,
    required bool isConnected,
  }) {
    final nameController = TextEditingController(text: displayName);
    final bioController = TextEditingController(text: bio);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            bottomInset + AppTheme.space24,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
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
                  'Edit Profile',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.space16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Display name'),
                ),
                const SizedBox(height: AppTheme.space12),
                TextField(
                  controller: bioController,
                  decoration: const InputDecoration(
                    labelText: 'Studio tagline',
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                AppButton(
                  label: 'Save changes',
                  isFullWidth: true,
                  onPressed: () {
                    setState(() {
                      _customName = nameController.text.trim();
                      _customBio = bioController.text.trim();
                    });
                    Navigator.of(sheetCtx).pop();
                  },
                ),
                const SizedBox(height: AppTheme.space8),
                if (!isConnected)
                  AppButton(
                    label: 'Sign in / Sync account',
                    icon: Icons.cloud_sync_rounded,
                    variant: AppButtonVariant.secondary,
                    isFullWidth: true,
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      AuthModalSheet.show(context);
                    },
                  )
                else
                  AppButton(
                    label: 'Sign out',
                    icon: Icons.logout_rounded,
                    variant: AppButtonVariant.secondary,
                    isFullWidth: true,
                    onPressed: () async {
                      Navigator.of(sheetCtx).pop();
                      await ref.read(authNotifierProvider.notifier).signOut();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Signed out.')),
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsSheet(BuildContext context, bool isConnected) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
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
                  'Studio Settings & Privacy',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.space12),
                ListTile(
                  leading: Icon(
                    isConnected
                        ? Icons.verified_user_outlined
                        : Icons.cloud_sync_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    isConnected
                        ? 'Account connected'
                        : 'Sign in / Sync account',
                  ),
                  subtitle: Text(
                    isConnected
                        ? 'Manage account or sign out'
                        : 'Optional cloud sync and friend sharing',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    AuthModalSheet.show(context);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.shield_outlined,
                    color: AppColors.success,
                  ),
                  title: const Text('Privacy & camera data'),
                  subtitle: const Text(
                    'No silent uploads; overlays never burn into saved photos',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _showPrivacyInfo(context);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.school_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Replay studio walkthrough'),
                  subtitle: const Text(
                    'Practice the Ghost Fader and horizon tools anytime',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    context.push('/onboarding');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.textSecondary,
                  ),
                  title: const Text('Open-source licenses & about'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    showLicensePage(
                      context: context,
                      applicationName: 'Shotti',
                      applicationVersion: '1.0.0',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrivacyInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Commitments'),
        content: const Text(
          '1. Camera First: captures stay privately on your device.\n\n'
          '2. No Silent Uploads: live camera frames and imported references remain local unless you explicitly back up or share.\n\n'
          '3. Clean Captures: translucent overlays guide your shot and are never saved into the captured image.\n\n'
          '4. Explicit Comparison Exports: side-by-side cards are created only when you tap Export comparison.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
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
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ThreeColumnStaggeredGrid extends StatelessWidget {
  const _ThreeColumnStaggeredGrid({
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(int index, double aspectRatio) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final col0 = <int>[];
    final col1 = <int>[];
    final col2 = <int>[];
    for (int i = 0; i < itemCount; i++) {
      switch (i % 3) {
        case 0:
          col0.add(i);
          break;
        case 1:
          col1.add(i);
          break;
        default:
          col2.add(i);
          break;
      }
    }

    const col0Ratios = [0.60, 0.85];
    const col1Ratios = [0.60, 0.82];
    const col2Ratios = [0.76, 0.64];

    Widget buildColumn(List<int> indices, List<double> ratios) {
      return Expanded(
        child: Column(
          children: List.generate(indices.length, (idx) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: itemBuilder(indices[idx], ratios[idx % ratios.length]),
            );
          }),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildColumn(col0, col0Ratios),
        const SizedBox(width: 8),
        buildColumn(col1, col1Ratios),
        const SizedBox(width: 8),
        buildColumn(col2, col2Ratios),
      ],
    );
  }
}

class _LocalPairGridTile extends StatelessWidget {
  const _LocalPairGridTile({
    required this.pair,
    required this.aspectRatio,
    required this.onTap,
  });

  final RecreationPair pair;
  final double aspectRatio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final path = pair.recreationImagePath;
    final image = path.startsWith('assets/')
        ? Image.asset(
            path,
            fit: BoxFit.cover,
            cacheWidth: 320,
            errorBuilder: (_, _, _) => _brokenTile(),
          )
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            cacheWidth: 320,
            errorBuilder: (_, _, _) => _brokenTile(),
          );

    return SpringPressable(
      pressedScale: 0.96,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Container(color: AppColors.surfaceSoft, child: image),
        ),
      ),
    );
  }

  Widget _brokenTile() {
    return const Center(
      child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
    );
  }
}

class _SampleGridTile extends StatelessWidget {
  const _SampleGridTile({
    required this.sample,
    required this.aspectRatio,
    required this.onTap,
    this.badgeLabel,
  });

  final SampleReferenceItem sample;
  final double aspectRatio;
  final VoidCallback onTap;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.96,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                sample.assetPath,
                fit: BoxFit.cover,
                cacheWidth: 320,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.surfaceSoft,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (badgeLabel != null)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x8A14111E),
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          size: 10,
                          color: AppColors.coralVibrant,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          badgeLabel!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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

class _CollectionPackTile extends StatelessWidget {
  const _CollectionPackTile({
    required this.pack,
    required this.aspectRatio,
    required this.onTap,
  });

  final DemoCollectionPack pack;
  final double aspectRatio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.96,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                pack.coverAsset,
                fit: BoxFit.cover,
                cacheWidth: 320,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.surfaceSoft,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.45, 1.0],
                    colors: [Colors.transparent, Color(0xBD14111E)],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      pack.countLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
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
