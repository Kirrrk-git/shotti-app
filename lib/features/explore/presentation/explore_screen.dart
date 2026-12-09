import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_action_icons.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';

/// Editorial Explore screen matching the Shotti Figma concept:
/// crisp "Explore" + dark "+ Import" pill header, always-accessible rounded
/// search field, single-row borderless category pills, and edge-to-edge
/// staggered photography masonry with 3-stop bottom gradient contrast.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  static const List<String> _baseCategories = [
    'All',
    'Portrait',
    'Aesthetic',
    'Looks',
    'Saved',
  ];

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _selectedCategory = 'All';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 160), () {
      if (mounted) {
        setState(() => _searchQuery = value.trim().toLowerCase());
      }
    });
  }

  List<DemoShowcaseItem> _filteredItems(
    Set<String> savedIds,
    Set<String> hiddenIds,
  ) {
    return DemoShowcaseCatalog.exploreItems.where((item) {
      if (hiddenIds.contains(item.sample.id)) return false;

      if (_selectedCategory == 'Saved') {
        if (!savedIds.contains(item.sample.id)) return false;
      } else if (_selectedCategory != 'All' &&
          item.displayCategory != _selectedCategory) {
        return false;
      }

      if (_searchQuery.isEmpty) return true;
      return item.sample.title.toLowerCase().contains(_searchQuery) ||
          item.sample.category.toLowerCase().contains(_searchQuery) ||
          item.sample.tips.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  void _showSearchMenuSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Material(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                    'Search & Studio Menu',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.bookmark_outline_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text('Saved Lookbook'),
                    subtitle: const Text('Filter references you bookmarked'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      setState(() => _selectedCategory = 'Saved');
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.people_outline_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text('Friends & Community'),
                    subtitle: const Text('See friend shots and suggestions'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      context.push('/friends');
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text('Open Camera Studio'),
                    subtitle: const Text('Start shooting with live guides'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      context.push('/capture');
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textPrimary,
                    ),
                    title: const Text('Reset Search & Filters'),
                    subtitle: const Text('Show all categories and clear query'),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      _searchController.clear();
                      setState(() {
                        _selectedCategory = 'All';
                        _searchQuery = '';
                      });
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.textPrimary,
                    ),
                    title: const Text('Account & Cloud Sync'),
                    subtitle: const Text('Manage Shotti profile and backup'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      AuthModalSheet.show(context);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _launchSampleInCamera(SampleReferenceItem sample) {
    HapticFeedback.selectionClick();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample)
          .catchError((_) {}),
    );
    context.push('/capture');
  }

  static const Set<String> _initiallyLikedIds = <String>{};

  void _toggleLiked(String id) {
    HapticFeedback.selectionClick();
    ref.read(likedExploreProvider.notifier).toggle(id);
  }

  String _formatLikes(DemoShowcaseItem item, bool isLiked) {
    final wasInitiallyLiked = _initiallyLikedIds.contains(item.sample.id);
    final delta = (isLiked ? 1 : 0) - (wasInitiallyLiked ? 1 : 0);
    final total = item.likeCount + delta;
    if (total >= 1000) {
      return '${(total / 1000).toStringAsFixed(1)}K';
    }
    return '$total';
  }

  void _hideSimilarReference(DemoShowcaseItem item) {
    HapticFeedback.selectionClick();
    final id = item.sample.id;
    ref.read(hiddenExploreProvider.notifier).hide(id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Showing less like "${item.sample.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: AppColors.coralVibrant,
            onPressed: () {
              ref.read(hiddenExploreProvider.notifier).restore(id);
            },
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _downloadReferenceCopy(DemoShowcaseItem item) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved "${item.sample.title}" to offline references'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _reportReference(DemoShowcaseItem item) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Thanks — we will review this reference.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  void _showPinPopover(
    BuildContext triggerContext,
    DemoShowcaseItem item,
    bool isSaved,
  ) {
    HapticFeedback.selectionClick();
    final renderBox = triggerContext.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final offset = renderBox.localToGlobal(Offset.zero);
    final anchorRect = offset & renderBox.size;

    final screenSize = MediaQuery.sizeOf(context);
    const double menuWidth = 244;
    const double estimatedHeight = 296;
    final double left = (anchorRect.right - menuWidth).clamp(
      16.0,
      screenSize.width - menuWidth - 16.0,
    );
    final bool openUpward =
        anchorRect.bottom + estimatedHeight + 16 > screenSize.height;
    final double top = openUpward
        ? (anchorRect.top - estimatedHeight - 6).clamp(
            24.0,
            screenSize.height - estimatedHeight - 24.0,
          )
        : (anchorRect.bottom + 6).clamp(
            24.0,
            screenSize.height - estimatedHeight - 24.0,
          );

    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close reference actions',
      barrierColor: Colors.black.withValues(alpha: 0.14),
      transitionDuration: const Duration(milliseconds: 170),
      pageBuilder: (dialogCtx, _, _) {
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: menuWidth,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Text(
                          'Inspired by ${item.displayCategory.toLowerCase()} references',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                      _PopoverMenuRow(
                        icon: Icons.camera_alt_outlined,
                        label: 'Open in Camera',
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _launchSampleInCamera(item.sample);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_outline_rounded,
                        label: isSaved ? 'Remove from Saved' : 'Save reference',
                        isHighlighted: isSaved,
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _toggleSaved(item.sample.id, item.sample.title);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: Icons.download_rounded,
                        label: 'Download image',
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _downloadReferenceCopy(item);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: Icons.visibility_off_outlined,
                        label: 'See less',
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _hideSimilarReference(item);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: Icons.flag_outlined,
                        label: 'Report image',
                        isLast: true,
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _reportReference(item);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.easeOutExpo,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            alignment: openUpward ? Alignment.bottomRight : Alignment.topRight,
            child: child,
          ),
        );
      },
    );
  }

  void _toggleSaved(String id, String title) {
    HapticFeedback.selectionClick();
    final notifier = ref.read(savedLookbookProvider.notifier);
    notifier.toggle(id);
    final isNowSaved = notifier.isSaved(id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isNowSaved ? 'Saved "$title"' : 'Removed "$title" from Saved',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _showStudySheet(BuildContext context, DemoShowcaseItem item) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final isSaved = ref
                .watch(savedLookbookProvider)
                .contains(item.sample.id);
            final isLiked = ref
                .watch(likedExploreProvider)
                .contains(item.sample.id);
            final likesLabel = _formatLikes(item, isLiked);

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
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.sample.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                item.displayCategory,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: isLiked
                              ? 'Unlike ${item.sample.title} ($likesLabel)'
                              : 'Like ${item.sample.title} ($likesLabel)',
                          child: SpringPressable(
                            pressedScale: 0.95,
                            onTap: () => _toggleLiked(item.sample.id),
                            child: AnimatedContainer(
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.press,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 68,
                                minHeight: 40,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isLiked
                                    ? AppColors.primary
                                    : AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLiked
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    size: 16,
                                    color: isLiked
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    likesLabel,
                                    style: AppTypography.monoTelemetry(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isLiked
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          label: isSaved ? 'Remove bookmark' : 'Save reference',
                          child: SpringPressable(
                            pressedScale: 0.94,
                            onTap: () =>
                                _toggleSaved(item.sample.id, item.sample.title),
                            child: AnimatedContainer(
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.press,
                              ),
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isSaved
                                    ? AppColors.primary
                                    : AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_outline_rounded,
                                size: 19,
                                color: isSaved
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        height: 270,
                        child: Image.asset(
                          item.sample.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 640,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    Text(
                      item.sample.tips,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    AppButton(
                      label: 'Use Reference in Camera',
                      icon: Icons.camera_alt_rounded,
                      isFullWidth: true,
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _launchSampleInCamera(item.sample);
                      },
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
    final savedIds = ref.watch(savedLookbookProvider);
    final likedIds = ref.watch(likedExploreProvider);
    final hiddenIds = ref.watch(hiddenExploreProvider);
    final items = _filteredItems(savedIds, hiddenIds);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: ListView(
              padding: const EdgeInsets.only(
                top: AppTheme.space8,
                bottom: AppTheme.floatingNavBottomClearance,
              ),
              children: [
                // Search Header: Back button, "Search", and soft-edged burger menu
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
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
                        child: Text(
                          'Search',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Open search and studio menu',
                        child: SpringPressable(
                          key: const Key('search_burger_menu_button'),
                          pressedScale: 0.93,
                          onTap: _showSearchMenuSheet,
                          child: SizedBox(
                            width: AppTheme.minTouchTarget,
                            height: AppTheme.minTouchTarget,
                            child: Center(
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.studioBorder.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
                                ),
                                child: const Center(
                                  child: StudioActionIcon(
                                    type: StudioActionIconType.burgerMenu,
                                    color: AppColors.textPrimary,
                                    size: 21,
                                    strokeWidth: 1.85,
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

                const SizedBox(height: 12),

                // Warm Sand Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWarm,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: AppColors.inkMutedStrong,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13.5,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search poses, lighting, cafés...',
                              hintStyle: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13.5,
                              ),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isCollapsed: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear search',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: AppTheme.minTouchTarget,
                              minHeight: AppTheme.minTouchTarget,
                            ),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: AppColors.inkMutedStrong,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Editorial Underline Category Tabs (no pill strip clutter)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Row(
                          children: List.generate(_baseCategories.length, (
                            index,
                          ) {
                            final category = _baseCategories[index];
                            final isSelected = _selectedCategory == category;
                            final label = category == 'Saved'
                                ? 'Saved (${savedIds.length})'
                                : category;
                            return Padding(
                              padding: EdgeInsets.only(
                                right: index == _baseCategories.length - 1
                                    ? 0
                                    : 20,
                              ),
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: '$label category',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(
                                      () => _selectedCategory = category,
                                    );
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: AppTheme.minTouchTarget,
                                    ),
                                    child: IntrinsicWidth(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                            child: Text(
                                              label,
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
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space20,
                      vertical: AppTheme.space16,
                    ),
                    child: AppEmptyState(
                      icon: Icons.collections_outlined,
                      title: _selectedCategory == 'Saved'
                          ? 'No saved references yet'
                          : 'No matching references',
                      description: _selectedCategory == 'Saved'
                          ? 'Save any shot from Explore to build your lookbook.'
                          : 'Try another category or clear your search.',
                      actionLabel: 'Show All',
                      onActionPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedCategory = 'All';
                          _searchQuery = '';
                        });
                      },
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space20,
                    ),
                    child: _CleanMasonryGrid(
                      items: items,
                      savedIds: savedIds,
                      likedIds: likedIds,
                      formatLikes: _formatLikes,
                      onTapItem: (item) => _showStudySheet(context, item),
                      onToggleLike: (item) => _toggleLiked(item.sample.id),
                      onToggleBookmark: (item) =>
                          _toggleSaved(item.sample.id, item.sample.title),
                      onOpenMenu: (btnContext, item) => _showPinPopover(
                        btnContext,
                        item,
                        savedIds.contains(item.sample.id),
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

class _PopoverMenuRow extends StatelessWidget {
  const _PopoverMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isHighlighted = false,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isHighlighted;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final fg = isHighlighted ? AppColors.primary : AppColors.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.surfaceSoft,
        splashColor: Colors.transparent,
        borderRadius: isLast
            ? const BorderRadius.vertical(bottom: Radius.circular(20))
            : BorderRadius.zero,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    letterSpacing: -0.1,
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

class _CleanMasonryGrid extends StatelessWidget {
  const _CleanMasonryGrid({
    required this.items,
    required this.savedIds,
    required this.likedIds,
    required this.formatLikes,
    required this.onTapItem,
    required this.onToggleLike,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final List<DemoShowcaseItem> items;
  final Set<String> savedIds;
  final Set<String> likedIds;
  final String Function(DemoShowcaseItem item, bool isLiked) formatLikes;
  final ValueChanged<DemoShowcaseItem> onTapItem;
  final ValueChanged<DemoShowcaseItem> onToggleLike;
  final ValueChanged<DemoShowcaseItem> onToggleBookmark;
  final void Function(BuildContext triggerContext, DemoShowcaseItem item)
  onOpenMenu;

  @override
  Widget build(BuildContext context) {
    Widget buildTile(DemoShowcaseItem item) {
      final isLiked = likedIds.contains(item.sample.id);
      return _MasonryPhotoTile(
        item: item,
        isSaved: savedIds.contains(item.sample.id),
        isLiked: isLiked,
        likesLabel: formatLikes(item, isLiked),
        onTap: () => onTapItem(item),
        onToggleLike: () => onToggleLike(item),
        onToggleBookmark: () => onToggleBookmark(item),
        onOpenMenu: (btnCtx) => onOpenMenu(btnCtx, item),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount = StudioLayoutMetrics.columnsForWidth(
          constraints.maxWidth,
          maxColumns: 3,
          targetItemWidth: 230,
        );
        final columns = List.generate(colCount, (_) => <DemoShowcaseItem>[]);
        final weights = List<double>.filled(colCount, 0.0);

        for (final item in items) {
          var shortest = 0;
          for (var c = 1; c < colCount; c++) {
            if (weights[c] < weights[shortest]) shortest = c;
          }
          columns[shortest].add(item);
          weights[shortest] += 1.0 / item.masonryAspectRatio;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var c = 0; c < colCount; c++) ...[
              if (c > 0) const SizedBox(width: 12),
              Expanded(
                child: Column(children: columns[c].map(buildTile).toList()),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MasonryPhotoTile extends StatelessWidget {
  const _MasonryPhotoTile({
    required this.item,
    required this.isSaved,
    required this.isLiked,
    required this.likesLabel,
    required this.onTap,
    required this.onToggleLike,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final DemoShowcaseItem item;
  final bool isSaved;
  final bool isLiked;
  final String likesLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleBookmark;
  final ValueChanged<BuildContext> onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpringPressable(
            pressedScale: 0.97,
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: item.masonryAspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      item.sample.assetPath,
                      fit: BoxFit.cover,
                      cacheWidth: 460,
                    ),
                    // Top-left interactive heart-react count (solid fill when liked, no outline border)
                    Positioned(
                      left: 4,
                      top: 4,
                      child: Semantics(
                        button: true,
                        label: isLiked
                            ? 'Unlike ${item.sample.title} ($likesLabel)'
                            : 'Like ${item.sample.title} ($likesLabel)',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onToggleLike,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: AppTheme.minTouchTarget,
                              minHeight: AppTheme.minTouchTarget,
                            ),
                            child: Center(
                              child: AnimatedScale(
                                scale: isLiked ? 1.04 : 1.0,
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.press,
                                ),
                                curve: AppMotion.easeOutExpo,
                                child: AnimatedContainer(
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.press,
                                  ),
                                  height: 28,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isLiked
                                        ? AppColors.primary
                                        : AppColors.cameraBackground.withValues(
                                            alpha: 0.48,
                                          ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        likesLabel,
                                        style: AppTypography.monoTelemetry(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                          letterSpacing: 0.1,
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
                    ),
                    // Top-right bookmark toggle (solid fill when saved, no outline border)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Semantics(
                        button: true,
                        label: isSaved
                            ? 'Remove ${item.sample.title} bookmark'
                            : 'Save ${item.sample.title}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onToggleBookmark,
                          child: SizedBox(
                            width: AppTheme.minTouchTarget,
                            height: AppTheme.minTouchTarget,
                            child: Center(
                              child: AnimatedContainer(
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.press,
                                ),
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: isSaved
                                      ? AppColors.primary
                                      : AppColors.cameraBackground.withValues(
                                          alpha: 0.48,
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isSaved
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_outline_rounded,
                                  color: Colors.white,
                                  size: 16,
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
          ),
          // Pinterest-style subtle footer directly below image: 1-line title + 3-dot actions
          Padding(
            padding: const EdgeInsets.only(top: 5, left: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTap,
                    child: Text(
                      item.sample.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.05,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Builder(
                  builder: (menuBtnContext) {
                    return Semantics(
                      button: true,
                      label: 'More actions for ${item.sample.title}',
                      child: GestureDetector(
                        key: Key('explore_pin_more_${item.sample.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onOpenMenu(menuBtnContext),
                        child: const SizedBox(
                          width: AppTheme.minTouchTarget,
                          height: AppTheme.minTouchTarget,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Icon(
                              Icons.more_horiz_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
