import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/references/presentation/reference_preview_page.dart';

/// Option A Reference Book (`/references`):
/// - `"References"` header with direct `+ Import` action from Photos
/// - Rounded search bar + category filter tabs (`All · Portrait · Aesthetic · Looks · Saved`)
/// - Clean photography masonry grid with bookmark & framing recipe sheet
class ReferencesScreen extends ConsumerStatefulWidget {
  const ReferencesScreen({super.key});

  @override
  ConsumerState<ReferencesScreen> createState() => _ReferencesScreenState();
}

class _ReferencesScreenState extends ConsumerState<ReferencesScreen> {
  static const List<String> _baseCategories = [
    'All',
    'Portrait',
    'Aesthetic',
    'Looks',
  ];

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _selectedCategory = 'All';
  bool _showSavedOnly = false;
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

      if (_showSavedOnly) {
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

  void _hideSimilarReference(DemoShowcaseItem item) {
    HapticFeedback.selectionClick();
    final id = item.sample.id;
    ref.read(hiddenExploreProvider.notifier).hide(id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Hidden "${item.sample.title}"'),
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

  void _toggleSaved(String id, String title) {
    HapticFeedback.selectionClick();
    final notifier = ref.read(savedLookbookProvider.notifier);
    notifier.toggle(id);
    final isNowSaved = notifier.isSaved(id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(isNowSaved ? 'Saved "$title"' : 'Removed "$title"'),
          duration: const Duration(seconds: 2),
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
    const double menuWidth = 248;
    const double estimatedHeight = 260;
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
                          item.displayCategory,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      _PopoverMenuRow(
                        icon: Icons.camera_alt_outlined,
                        label: 'Recreate',
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _launchSampleInCamera(item.sample);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_outline_rounded,
                        label: isSaved ? 'Unsave' : 'Save for later',
                        isHighlighted: isSaved,
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _toggleSaved(item.sample.id, item.sample.title);
                        },
                      ),
                      _PopoverMenuRow(
                        icon: Icons.visibility_off_outlined,
                        label: 'Hide',
                        isLast: true,
                        onTap: () {
                          Navigator.of(dialogCtx).pop();
                          _hideSimilarReference(item);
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

  void _showRecipeSheet(BuildContext context, DemoShowcaseItem item) {
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.sample(
        item: item,
        heroTag: 'ref_sample_${item.sample.id}',
        onRecreate: () => _launchSampleInCamera(item.sample),
        onToggleSaved: () => _toggleSaved(item.sample.id, item.sample.title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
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
                // Compact Pinterest-style top bar with pinned Saved filter
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space24,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'References',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        selected: _showSavedOnly,
                        label: 'Saved references',
                        child: SpringPressable(
                          key: const Key('references_saved_filter_button'),
                          pressedScale: 0.94,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showSavedOnly = !_showSavedOnly);
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppTheme.minTouchTarget,
                            ),
                            child: Center(
                              widthFactor: 1.0,
                              child: AnimatedContainer(
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.state,
                                ),
                                curve: AppMotion.easeOutExpo,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: _showSavedOnly
                                      ? AppColors.textPrimary
                                      : AppColors.surfaceWarm,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _showSavedOnly
                                          ? Icons.bookmark_rounded
                                          : Icons.bookmark_border_rounded,
                                      size: 16,
                                      color: _showSavedOnly
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      savedIds.isNotEmpty
                                          ? 'Saved (${savedIds.length})'
                                          : 'Saved',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _showSavedOnly
                                            ? Colors.white
                                            : AppColors.textPrimary,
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

                const SizedBox(height: 12),

                // Pinterest-style full-pill search bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space24,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWarm,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: AppColors.inkMutedStrong,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search poses, lighting, cafés',
                              hintStyle: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 14,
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
                              size: 18,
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

                const SizedBox(height: 12),

                // Pinterest-style minimal text tabs (no pill boxes, short active bar)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space24,
                  ),
                  physics: const ClampingScrollPhysics(),
                  child: Row(
                    children: List.generate(_baseCategories.length, (index) {
                      final category = _baseCategories[index];
                      final isSelected =
                          !_showSavedOnly && _selectedCategory == category;
                      return Padding(
                        padding: EdgeInsets.only(
                          right: index == _baseCategories.length - 1 ? 0 : 24,
                        ),
                        child: Semantics(
                          button: true,
                          selected: isSelected,
                          label: '$category category',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _showSavedOnly = false;
                                _selectedCategory = category;
                              });
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppTheme.minTouchTarget,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    category,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.textPrimary
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  AnimatedContainer(
                                    duration: AppMotion.resolveDuration(
                                      context,
                                      AppMotion.state,
                                    ),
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
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 12),

                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space24,
                      vertical: AppTheme.space16,
                    ),
                    child: AppEmptyState(
                      icon: _showSavedOnly
                          ? Icons.bookmark_border_rounded
                          : Icons.collections_outlined,
                      title: _showSavedOnly
                          ? 'No saved looks yet'
                          : 'No matching looks',
                      description: _showSavedOnly
                          ? 'Bookmark any reference photo to keep it ready here.'
                          : 'Try another filter or clear your search.',
                      actionLabel: 'Browse All',
                      onActionPressed: () {
                        _searchController.clear();
                        setState(() {
                          _showSavedOnly = false;
                          _selectedCategory = 'All';
                          _searchQuery = '';
                        });
                      },
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space24,
                    ),
                    child: _CleanMasonryGrid(
                      items: items,
                      savedIds: savedIds,
                      onTapItem: (item) => _showRecipeSheet(context, item),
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
    required this.onTapItem,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final List<DemoShowcaseItem> items;
  final Set<String> savedIds;
  final ValueChanged<DemoShowcaseItem> onTapItem;
  final ValueChanged<DemoShowcaseItem> onToggleBookmark;
  final void Function(BuildContext triggerContext, DemoShowcaseItem item)
  onOpenMenu;

  @override
  Widget build(BuildContext context) {
    Widget buildTile(DemoShowcaseItem item) {
      return _MasonryPhotoTile(
        item: item,
        isSaved: savedIds.contains(item.sample.id),
        onTap: () => onTapItem(item),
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
              if (c > 0) const SizedBox(width: 16),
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
    required this.onTap,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final DemoShowcaseItem item;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final ValueChanged<BuildContext> onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Builder(
        builder: (tileContext) => GestureDetector(
          key: Key('references_pin_more_${item.sample.id}'),
          onLongPress: () => onOpenMenu(tileContext),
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
                        Hero(
                          tag: 'ref_sample_${item.sample.id}',
                          child: Image.asset(
                            item.sample.assetPath,
                            fit: BoxFit.cover,
                            cacheWidth: 460,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Semantics(
                            button: true,
                            label: isSaved
                                ? 'Remove ${item.sample.title} bookmark'
                                : 'Save ${item.sample.title}',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onToggleBookmark,
                              child: Container(
                                width: AppTheme.minTouchTarget,
                                height: AppTheme.minTouchTarget,
                                decoration: const BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(0.2, -0.2),
                                    radius: 0.65,
                                    stops: [0.0, 0.45, 1.0],
                                    colors: [
                                      Color(0x520E0B0D),
                                      Color(0x1E0E0B0D),
                                      Color(0x000E0B0D),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: AnimatedScale(
                                    scale: isSaved ? 1.1 : 1.0,
                                    duration: AppMotion.resolveDuration(
                                      context,
                                      AppMotion.press,
                                    ),
                                    child: Icon(
                                      isSaved
                                          ? Icons.bookmark_rounded
                                          : Icons.bookmark_border_rounded,
                                      color: isSaved
                                          ? AppColors.clayHighlight
                                          : Colors.white,
                                      size: 24,
                                      shadows: const [
                                        Shadow(
                                          color: Color(0x880E0B0D),
                                          blurRadius: 8,
                                          offset: Offset(0, 1.5),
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
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Text(
                    item.sample.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                      height: 1.25,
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
