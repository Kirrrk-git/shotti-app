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
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';

/// Pinterest-style Explore screen matching the reference layout:
/// bold "Explore" header with search toggle, pill category chips
/// (All, Portrait, Aesthetic, Looks, Saved), and a balanced 2-column staggered
/// photo masonry grid with lower-right heart + count pills.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  static const List<String> _categories = [
    'All',
    'Portrait',
    'Aesthetic',
    'Looks',
    'Saved',
  ];

  int _selectedCategoryIndex = 0;
  bool _isSearchExpanded = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DemoShowcaseItem> _getFilteredItems(Set<String> savedIds) {
    final allItems = DemoShowcaseCatalog.exploreItems;
    final category = _categories[_selectedCategoryIndex];

    return allItems.where((item) {
      final matchesCategory = switch (category) {
        'All' => true,
        'Saved' => savedIds.contains(item.sample.id),
        _ => item.displayCategory.toLowerCase() == category.toLowerCase(),
      };
      final q = _searchQuery.toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          item.sample.title.toLowerCase().contains(q) ||
          item.sample.description.toLowerCase().contains(q) ||
          item.displayCategory.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Future<void> _useSample(SampleReferenceItem sample) async {
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.selectionClick();
    try {
      await ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample);
      if (mounted) {
        context.push('/capture');
        messenger.showSnackBar(
          SnackBar(
            content: Text('Loaded guide: ${sample.title}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not load reference guide.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _importFromLibrary() async {
    HapticFeedback.selectionClick();
    final imported = await ref
        .read(cameraControllerProvider.notifier)
        .importReferenceFromGallery();
    if (imported && mounted) {
      context.push('/capture');
    }
  }

  void _toggleFavorite(String id) {
    HapticFeedback.selectionClick();
    ref.read(savedLookbookProvider.notifier).toggle(id);
  }

  void _openLookbookPreview(DemoShowcaseItem item) {
    final sample = item.sample;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, modalRef, _) {
            final isFav = modalRef
                .watch(savedLookbookProvider)
                .contains(sample.id);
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
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Image.asset(
                          sample.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 720,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusFull,
                            ),
                          ),
                          child: Text(
                            item.displayCategory,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        AppIconButton(
                          icon: isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          semanticLabel: isFav
                              ? 'Remove from saved'
                              : 'Save lookbook shot',
                          foregroundColor: isFav
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          onPressed: () => _toggleFavorite(sample.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space4),
                    Text(
                      sample.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Text(
                      sample.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppTheme.space12),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.space12),
                      decoration: BoxDecoration(
                        color: AppColors.successTint,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: Text(
                              sample.tips,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.space20),
                    AppButton(
                      label: 'Load into camera',
                      icon: Icons.camera_alt_rounded,
                      isFullWidth: true,
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _useSample(sample);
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
    final filtered = _getFilteredItems(savedIds);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(
              bottom: AppTheme.floatingNavBottomClearance,
            ),
            children: [
              // Clean Explore Header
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
                        'Explore',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.add_photo_alternate_outlined,
                      semanticLabel: 'Import custom reference from photos',
                      tooltip: 'Import photo',
                      onPressed: _importFromLibrary,
                    ),
                    AppIconButton(
                      icon: _isSearchExpanded
                          ? Icons.close_rounded
                          : Icons.search_rounded,
                      semanticLabel: _isSearchExpanded
                          ? 'Close search'
                          : 'Search references',
                      tooltip: _isSearchExpanded ? 'Close search' : 'Search',
                      onPressed: () {
                        setState(() {
                          _isSearchExpanded = !_isSearchExpanded;
                          if (!_isSearchExpanded) {
                            _searchController.clear();
                            _searchQuery = '';
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

              // Expandable Search Bar
              AnimatedSize(
                duration: AppMotion.resolveDuration(context, AppMotion.state),
                curve: AppMotion.easeOutExpo,
                child: _isSearchExpanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTheme.space20,
                          0,
                          AppTheme.space20,
                          AppTheme.space12,
                        ),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusFull,
                            ),
                            border: Border.all(color: AppColors.divider),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.space16,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                              const SizedBox(width: AppTheme.space8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  autofocus: true,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Search portraits, coffee, dusk...',
                                    hintStyle: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 14,
                                    ),
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onChanged: (val) {
                                    setState(() => _searchQuery = val.trim());
                                  },
                                ),
                              ),
                              if (_searchQuery.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  child: const Icon(
                                    Icons.clear_rounded,
                                    color: AppColors.textSecondary,
                                    size: 18,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // Category Filter Chips
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
                  ),
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppTheme.space8),
                  itemBuilder: (context, index) {
                    final isSelected = index == _selectedCategoryIndex;
                    return ChoiceChip(
                      label: Text(_categories[index]),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategoryIndex = index);
                        }
                      },
                      selectedColor: AppColors.textPrimary,
                      backgroundColor: Colors.white.withValues(alpha: 0.90),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.divider,
                        ),
                      ),
                      showCheckmark: false,
                    );
                  },
                ),
              ),

              const SizedBox(height: AppTheme.space16),

              if (filtered.isEmpty)
                AppEmptyState(
                  icon: Icons.photo_library_outlined,
                  title: _categories[_selectedCategoryIndex] == 'Saved'
                      ? 'No saved references yet'
                      : 'No matching references',
                  description: _categories[_selectedCategoryIndex] == 'Saved'
                      ? 'Tap the heart pill on any shot to save it here.'
                      : 'Try another search keyword or switch back to All.',
                  actionLabel: 'Show all references',
                  onActionPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _selectedCategoryIndex = 0;
                    });
                  },
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space16,
                  ),
                  child: _PinterestMasonryGrid(
                    items: filtered,
                    savedIds: savedIds,
                    onToggleSave: _toggleFavorite,
                    onTapItem: _openLookbookPreview,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Balances items dynamically across two columns by accumulated inverse
/// aspect-ratio height so the Pinterest grid utilizes space evenly with crisp gaps.
class _PinterestMasonryGrid extends StatelessWidget {
  const _PinterestMasonryGrid({
    required this.items,
    required this.savedIds,
    required this.onToggleSave,
    required this.onTapItem,
  });

  final List<DemoShowcaseItem> items;
  final Set<String> savedIds;
  final ValueChanged<String> onToggleSave;
  final ValueChanged<DemoShowcaseItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    final leftItems = <DemoShowcaseItem>[];
    final rightItems = <DemoShowcaseItem>[];
    double leftWeight = 0.0;
    double rightWeight = 0.0;

    for (final item in items) {
      final invRatio = 1.0 / item.masonryAspectRatio;
      if (leftWeight <= rightWeight) {
        leftItems.add(item);
        leftWeight += invRatio;
      } else {
        rightItems.add(item);
        rightWeight += invRatio;
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: leftItems
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTheme.space12),
                    child: _PinterestPinTile(
                      item: item,
                      isSaved: savedIds.contains(item.sample.id),
                      onToggleSave: () => onToggleSave(item.sample.id),
                      onTap: () => onTapItem(item),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (rightItems.isNotEmpty) ...[
          const SizedBox(width: AppTheme.space12),
          Expanded(
            child: Column(
              children: rightItems
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.space12),
                      child: _PinterestPinTile(
                        item: item,
                        isSaved: savedIds.contains(item.sample.id),
                        onToggleSave: () => onToggleSave(item.sample.id),
                        onTap: () => onTapItem(item),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }
}

class _PinterestPinTile extends StatelessWidget {
  const _PinterestPinTile({
    required this.item,
    required this.isSaved,
    required this.onToggleSave,
    required this.onTap,
  });

  final DemoShowcaseItem item;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sample = item.sample;
    return SpringPressable(
      pressedScale: 0.97,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: '${sample.title}, ${item.displayCategory} reference photo',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surfaceSoft,
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: item.masonryAspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  sample.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 460,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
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
                      stops: [0.68, 1.0],
                      colors: [Colors.transparent, Color(0x6E14111E)],
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Semantics(
                    button: true,
                    label: isSaved
                        ? 'Unsave ${sample.title}'
                        : 'Save ${sample.title}',
                    child: GestureDetector(
                      onTap: onToggleSave,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x8814111E),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 13,
                              color: isSaved
                                  ? AppColors.coralVibrant
                                  : Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.formattedLikes,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTypography.tabularFigures,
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
        ),
      ),
    );
  }
}
