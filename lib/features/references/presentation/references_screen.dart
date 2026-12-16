import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/app_empty_state.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/core/widgets/studio_page_header.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/references/presentation/reference_preview_page.dart';

/// Option A Reference Book (`/references`):
/// - Sticky `"Discover"` header with search bar and grid/saved actions
/// - Clean photography masonry grid with bookmark & framing recipe sheet
class ReferencesScreen extends ConsumerStatefulWidget {
  const ReferencesScreen({super.key});

  @override
  ConsumerState<ReferencesScreen> createState() => _ReferencesScreenState();
}

class _ReferencesScreenState extends ConsumerState<ReferencesScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _headerScrollBlend = ValueNotifier<double>(0.0);
  final GlobalKey _savedButtonKey = GlobalKey();
  late final AnimationController _savedCatchController;
  Timer? _searchDebounce;
  final Set<String> _exitingIds = <String>{};
  final Set<String> _collapsingIds = <String>{};
  final List<Timer> _pendingTimers = <Timer>[];
  final List<
    ({OverlayEntry entry, AnimationController controller, Timer safetyTimer})
  >
  _activeFlyOverlays = [];
  bool _showSavedOnly = false;
  bool _isCompactGrid = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _savedCatchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final double next = (_scrollController.offset / 24.0).clamp(0.0, 1.0);
    if ((next - _headerScrollBlend.value).abs() > 0.01) {
      _headerScrollBlend.value = next;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _clearAllFlyOverlays();
    }
  }

  @override
  void deactivate() {
    _clearAllFlyOverlays();
    super.deactivate();
  }

  @override
  void dispose() {
    _clearAllFlyOverlays(updateState: false);
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _headerScrollBlend.dispose();
    _searchDebounce?.cancel();
    for (final timer in _pendingTimers) {
      timer.cancel();
    }
    _pendingTimers.clear();
    _searchController.dispose();
    _savedCatchController.dispose();
    super.dispose();
  }

  void _removeFlyOverlay(
    ({OverlayEntry entry, AnimationController controller, Timer safetyTimer})
    record,
  ) {
    if (!_activeFlyOverlays.remove(record)) return;
    record.safetyTimer.cancel();
    if (record.entry.mounted) {
      record.entry.remove();
    }
    record.controller.dispose();
  }

  void _clearAllFlyOverlays({bool updateState = true}) {
    if (_activeFlyOverlays.isNotEmpty) {
      final snapshot = List.of(_activeFlyOverlays);
      for (final record in snapshot) {
        _removeFlyOverlay(record);
      }
    }
    if (updateState &&
        mounted &&
        (_exitingIds.isNotEmpty || _collapsingIds.isNotEmpty)) {
      setState(() {
        _exitingIds.clear();
        _collapsingIds.clear();
      });
    }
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
      final id = item.sample.id;
      if (hiddenIds.contains(id)) return false;

      if (_showSavedOnly) {
        if (!savedIds.contains(id)) return false;
      } else {
        if (savedIds.contains(id) && !_exitingIds.contains(id)) {
          return false;
        }
      }

      if (_searchQuery.isEmpty) return true;
      return item.sample.title.toLowerCase().contains(_searchQuery) ||
          item.sample.category.toLowerCase().contains(_searchQuery) ||
          item.sample.tips.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  void _launchSampleInCamera(SampleReferenceItem sample) {
    HapticFeedback.selectionClick();
    dismissKeyboard();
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
    ShottiToast.show(
      context,
      message: 'Hidden "${item.sample.title}"',
      type: ShottiToastType.info,
      actionLabel: 'Undo',
      onAction: () => ref.read(hiddenExploreProvider.notifier).restore(id),
    );
  }

  void _toggleSaved(
    String id,
    String title, {
    BuildContext? cardContext,
    String? assetPath,
  }) {
    HapticFeedback.selectionClick();
    final notifier = ref.read(savedLookbookProvider.notifier);
    notifier.toggle(id);
    final isNowSaved = notifier.isSaved(id);
    final reduceMotion = AppMotion.reduceMotion(context);

    if (isNowSaved &&
        !_showSavedOnly &&
        cardContext != null &&
        assetPath != null) {
      if (reduceMotion) {
        _savedCatchController.forward(from: 0);
      } else {
        setState(() {
          _exitingIds.add(id);
        });
        _launchFlyToSaved(cardContext, assetPath);
        final Timer collapseTimer = Timer(
          const Duration(milliseconds: 120),
          () {
            if (!mounted) return;
            setState(() => _collapsingIds.add(id));
          },
        );
        final Timer cleanupTimer = Timer(const Duration(milliseconds: 580), () {
          if (!mounted) return;
          setState(() {
            _exitingIds.remove(id);
            _collapsingIds.remove(id);
          });
        });
        _pendingTimers
          ..add(collapseTimer)
          ..add(cleanupTimer);
      }
    } else if (isNowSaved && !reduceMotion) {
      _savedCatchController.forward(from: 0);
    }
    ShottiToast.show(
      context,
      message: isNowSaved
          ? 'Saved "$title" to Vault'
          : 'Removed "$title" from Saved',
      type: isNowSaved ? ShottiToastType.success : ShottiToastType.info,
    );
  }

  void _launchFlyToSaved(BuildContext cardContext, String assetPath) {
    if (AppMotion.reduceMotion(context) ||
        !TickerMode.valuesOf(context).enabled) {
      if (mounted) _savedCatchController.forward(from: 0);
      return;
    }
    final cardBox = cardContext.findRenderObject() as RenderBox?;
    final savedBox =
        _savedButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (cardBox == null ||
        savedBox == null ||
        overlay == null ||
        !cardBox.hasSize ||
        !savedBox.hasSize) {
      _savedCatchController.forward(from: 0);
      return;
    }

    final Offset startCenter =
        cardBox.localToGlobal(Offset.zero) + cardBox.size.center(Offset.zero);
    final Offset targetCenter =
        savedBox.localToGlobal(Offset.zero) + savedBox.size.center(Offset.zero);
    final Size startSize = cardBox.size;

    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    bool catchTriggered = false;
    late OverlayEntry entry;
    late final ({
      OverlayEntry entry,
      AnimationController controller,
      Timer safetyTimer,
    })
    record;

    controller.addListener(() {
      if (!catchTriggered && controller.value >= 0.74) {
        catchTriggered = true;
        if (mounted) _savedCatchController.forward(from: 0);
      }
    });
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        _removeFlyOverlay(record);
      }
    });

    entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final double t = Curves.easeInOutCubic.transform(controller.value);
            final Offset p0 = startCenter;
            final Offset p2 = targetCenter;
            final Offset p1 = Offset(
              ui.lerpDouble(p0.dx, p2.dx, 0.35)!,
              math.min(p0.dy, p2.dy) - 46.0,
            );
            final double oneMinusT = 1.0 - t;
            final Offset pos = Offset(
              oneMinusT * oneMinusT * p0.dx +
                  2 * oneMinusT * t * p1.dx +
                  t * t * p2.dx,
              oneMinusT * oneMinusT * p0.dy +
                  2 * oneMinusT * t * p1.dy +
                  t * t * p2.dy,
            );
            final double scale = t < 0.12
                ? ui.lerpDouble(1.0, 1.035, t / 0.12)!
                : ui.lerpDouble(
                    1.035,
                    0.16,
                    Curves.easeInOutCubic.transform((t - 0.12) / 0.88),
                  )!;
            final double tilt = 0.13 * math.sin(t * math.pi * 0.8);
            final double opacity = t > 0.78
                ? ((1.0 - t) / 0.22).clamp(0.0, 1.0)
                : 1.0;

            return Stack(
              children: [
                Positioned(
                  left: pos.dx - startSize.width / 2,
                  top: pos.dy - startSize.height / 2,
                  width: startSize.width,
                  height: startSize.height,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: Transform.rotate(
                        angle: tilt,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x28171216),
                                blurRadius: 20,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            assetPath,
                            fit: BoxFit.cover,
                            cacheWidth: 320,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    final Timer safetyTimer = Timer(
      const Duration(milliseconds: 900),
      () => _removeFlyOverlay(record),
    );
    record = (entry: entry, controller: controller, safetyTimer: safetyTimer);
    _activeFlyOverlays.add(record);
    overlay.insert(entry);
    controller.forward();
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

    final reduceMotion = AppMotion.reduceMotion(context);
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close reference actions',
      barrierColor: Colors.black.withValues(alpha: 0.14),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 170),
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
                        icon: Icons.bookmark_rounded,
                        iconWidget: ShottiBookmarkIcon(
                          filled: isSaved,
                          size: 20,
                          color: isSaved
                              ? const Color(0xFFD97706)
                              : AppColors.textPrimary,
                        ),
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
        if (reduceMotion) return child;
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
    dismissKeyboard();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.sample(
        item: item,
        heroTag: 'ref_sample_${item.sample.id}',
        sourceBorderRadius: _isCompactGrid ? 14.0 : 20.0,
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

    final Widget headerContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showSavedOnly)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Back to Discover',
                  child: SpringPressable(
                    pressedScale: 0.92,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showSavedOnly = false);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x142E131B),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Saved',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                _buildHeaderActions(savedIds.length),
              ],
            ),
          )
        else
          StudioPageHeader(
            title: 'Discover',
            padding: const EdgeInsets.fromLTRB(24, 10, 20, 12),
            trailing: _buildHeaderActions(savedIds.length),
          ),

        // Sleek borderless frosted search pill
        Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, _showSavedOnly ? 8 : 12),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0E171216),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const ShottiSearchIcon(
                  color: AppColors.inkMutedStrong,
                  size: 21,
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
                    decoration: InputDecoration(
                      hintText: _showSavedOnly
                          ? 'Search saved looks'
                          : 'Search poses, lighting, cafés',
                      hintStyle: const TextStyle(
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
                      size: 20,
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
      ],
    );

    final List<Widget> scrollChildren = [
      if (_showSavedOnly)
        const Padding(
          padding: EdgeInsets.fromLTRB(22, 0, 22, 12),
          child: Row(
            children: [
              ShottiBookmarkIcon(
                filled: true,
                size: 15,
                color: Color(0xFFD97706),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Bookmarked looks · Synced in Vault',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space24,
            vertical: AppTheme.space16,
          ),
          child:
              (!_showSavedOnly && _searchQuery.isEmpty && savedIds.isNotEmpty)
              ? AppEmptyState(
                  icon: Icons.bookmark_added_rounded,
                  title: 'All looks saved',
                  description: 'Every reference here is waiting in your Saved collection.',
                  actionLabel: 'View Saved',
                  onActionPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _showSavedOnly = true);
                  },
                )
              : AppEmptyState(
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
                      _searchQuery = '';
                    });
                  },
                ),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AnimatedSwitcher(
            duration: AppMotion.resolveDuration(
              context,
              const Duration(milliseconds: 240),
            ),
            switchInCurve: AppMotion.easeOutExpo,
            child: KeyedSubtree(
              key: ValueKey<bool>(_isCompactGrid),
              child: _CleanMasonryGrid(
                items: items,
                savedIds: savedIds,
                exitingIds: _exitingIds,
                collapsingIds: _collapsingIds,
                stableColumnSource: (!_showSavedOnly && _searchQuery.isEmpty)
                    ? DemoShowcaseCatalog.exploreItems
                          .where((i) => !hiddenIds.contains(i.sample.id))
                          .toList()
                    : null,
                isCompact: _isCompactGrid,
                onTapItem: (item) => _showRecipeSheet(context, item),
                onToggleBookmark: (cardCtx, item) => _toggleSaved(
                  item.sample.id,
                  item.sample.title,
                  cardContext: cardCtx,
                  assetPath: item.sample.assetPath,
                ),
                onOpenMenu: (btnContext, item) => _showPinPopover(
                  btnContext,
                  item,
                  savedIds.contains(item.sample.id),
                ),
              ),
            ),
          ),
        ),
    ];

    return PopScope(
      canPop: !_showSavedOnly && _searchQuery.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        HapticFeedback.selectionClick();
        if (_searchQuery.isNotEmpty) {
          _searchController.clear();
          setState(() => _searchQuery = '');
        } else if (_showSavedOnly) {
          setState(() => _showSavedOnly = false);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: StudioBackdrop(
          child: SafeArea(
            bottom: false,
            child: StudioContentFrame(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DiscoverStickyHeader(
                    scrollBlend: _headerScrollBlend,
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppTheme.space8),
                      child: headerContent,
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.only(
                        top: AppTheme.space4,
                        bottom: AppTheme.floatingNavBottomClearance,
                      ),
                      children: scrollChildren,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderActions(int savedCount) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          toggled: _isCompactGrid,
          label: _isCompactGrid
              ? 'Switch to 2-column gallery'
              : 'Switch to compact contact sheet',
          child: Tooltip(
            message: 'Switch grid density',
            child: SpringPressable(
              key: const Key('references_density_toggle_button'),
              pressedScale: 0.92,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _isCompactGrid = !_isCompactGrid);
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x142E131B),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  _isCompactGrid ? Icons.grid_view_rounded : Icons.apps_rounded,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          selected: _showSavedOnly,
          label: savedCount > 0
              ? 'Saved references ($savedCount)'
              : 'Saved references',
          child: Tooltip(
            message: _showSavedOnly ? 'Back to Discover' : 'Saved looks',
            child: AnimatedBuilder(
              animation: _savedCatchController,
              builder: (context, child) {
                final double catchScale =
                    1.0 +
                    0.10 * math.sin(_savedCatchController.value * math.pi);
                return Transform.scale(scale: catchScale, child: child);
              },
              child: SpringPressable(
                key: const Key('references_saved_filter_button'),
                pressedScale: 0.92,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showSavedOnly = !_showSavedOnly);
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      key: _savedButtonKey,
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.state,
                      ),
                      curve: AppMotion.easeOutExpo,
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _showSavedOnly
                            ? AppColors.obsidian
                            : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x142E131B),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: ShottiBookmarkIcon(
                        filled: _showSavedOnly,
                        size: 21,
                        color: _showSavedOnly
                            ? AppColors.sunbeam
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (savedCount > 0)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 19,
                            minHeight: 19,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white, width: 1.6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            savedCount > 99 ? '99+' : '$savedCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PopoverMenuRow extends StatelessWidget {
  const _PopoverMenuRow({
    required this.icon,
    this.iconWidget,
    required this.label,
    required this.onTap,
    this.isHighlighted = false,
    this.isLast = false,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback onTap;
  final bool isHighlighted;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final fg = isHighlighted ? AppColors.obsidian : AppColors.textPrimary;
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
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              iconWidget ?? Icon(icon, size: 20, color: fg),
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
    required this.exitingIds,
    required this.collapsingIds,
    required this.stableColumnSource,
    required this.isCompact,
    required this.onTapItem,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final List<DemoShowcaseItem> items;
  final Set<String> savedIds;
  final Set<String> exitingIds;
  final Set<String> collapsingIds;
  final List<DemoShowcaseItem>? stableColumnSource;
  final bool isCompact;
  final ValueChanged<DemoShowcaseItem> onTapItem;
  final void Function(BuildContext cardContext, DemoShowcaseItem item)
  onToggleBookmark;
  final void Function(BuildContext triggerContext, DemoShowcaseItem item)
  onOpenMenu;

  @override
  Widget build(BuildContext context) {
    Widget buildTile(DemoShowcaseItem item) {
      final id = item.sample.id;
      return _AnimatedMasonrySlot(
        key: ValueKey<String>(id),
        isExiting: exitingIds.contains(id),
        isCollapsed: collapsingIds.contains(id),
        child: _MasonryPhotoTile(
          item: item,
          isSaved: savedIds.contains(id),
          isCompact: isCompact,
          onTap: () => onTapItem(item),
          onToggleBookmark: (cardCtx) => onToggleBookmark(cardCtx, item),
          onOpenMenu: (btnCtx) => onOpenMenu(btnCtx, item),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final int baseCols = StudioLayoutMetrics.columnsForWidth(
          constraints.maxWidth,
          maxColumns: 3,
          targetItemWidth: 230,
        );
        final int colCount = isCompact
            ? (baseCols < 3 ? 3 : baseCols)
            : baseCols;
        final columns = List.generate(colCount, (_) => <DemoShowcaseItem>[]);

        if (stableColumnSource != null) {
          final Map<String, int> colById = <String, int>{};
          final weights = List<double>.filled(colCount, 0.0);
          for (final item in stableColumnSource!) {
            var shortest = 0;
            for (var c = 1; c < colCount; c++) {
              if (weights[c] < weights[shortest]) shortest = c;
            }
            colById[item.sample.id] = shortest;
            weights[shortest] += 1.0 / item.masonryAspectRatio;
          }
          for (final item in items) {
            final int col = colById[item.sample.id] ?? 0;
            columns[col.clamp(0, colCount - 1)].add(item);
          }
        } else {
          final weights = List<double>.filled(colCount, 0.0);
          for (final item in items) {
            var shortest = 0;
            for (var c = 1; c < colCount; c++) {
              if (weights[c] < weights[shortest]) shortest = c;
            }
            columns[shortest].add(item);
            weights[shortest] += 1.0 / item.masonryAspectRatio;
          }
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var c = 0; c < colCount; c++) ...[
              if (c > 0) SizedBox(width: isCompact ? 8 : 10),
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

class _AnimatedMasonrySlot extends StatelessWidget {
  const _AnimatedMasonrySlot({
    super.key,
    required this.isExiting,
    required this.isCollapsed,
    required this.child,
  });

  final bool isExiting;
  final bool isCollapsed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isExiting && !isCollapsed) {
      return child;
    }
    return AnimatedSize(
      duration: AppMotion.resolveDuration(
        context,
        const Duration(milliseconds: 420),
      ),
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      alignment: Alignment.topCenter,
      child: isCollapsed
          ? const SizedBox(width: double.infinity, height: 0)
          : IgnorePointer(
              ignoring: isExiting,
              child: Opacity(opacity: isExiting ? 0.0 : 1.0, child: child),
            ),
    );
  }
}

class _MasonryPhotoTile extends StatelessWidget {
  const _MasonryPhotoTile({
    required this.item,
    required this.isSaved,
    required this.isCompact,
    required this.onTap,
    required this.onToggleBookmark,
    required this.onOpenMenu,
  });

  final DemoShowcaseItem item;
  final bool isSaved;
  final bool isCompact;
  final VoidCallback onTap;
  final ValueChanged<BuildContext> onToggleBookmark;
  final ValueChanged<BuildContext> onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final double radius = isCompact ? 14 : 20;
    return Padding(
      padding: EdgeInsets.only(bottom: isCompact ? 8 : 10),
      child: Builder(
        builder: (tileContext) => GestureDetector(
          key: Key('references_pin_more_${item.sample.id}'),
          onLongPress: () => onOpenMenu(tileContext),
          child: SpringPressable(
            pressedScale: 0.97,
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: AspectRatio(
                aspectRatio: item.masonryAspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xFFE9EAEE)),
                    Hero(
                      tag: 'ref_sample_${item.sample.id}',
                      createRectTween: (begin, end) =>
                          RectTween(begin: begin, end: end),
                      child: Image.asset(
                        item.sample.assetPath,
                        fit: BoxFit.cover,
                        cacheWidth: isCompact ? 320 : 460,
                        gaplessPlayback: true,
                        frameBuilder:
                            (context, child, frame, wasSynchronouslyLoaded) {
                              if (wasSynchronouslyLoaded) return child;
                              return AnimatedOpacity(
                                opacity: frame == null ? 0.0 : 1.0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                child: child,
                              );
                            },
                      ),
                    ),
                    if (!isCompact) ...[
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 30, 12, 11),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  AppColors.obsidian.withValues(alpha: 0.78),
                                ],
                              ),
                            ),
                            child: Text(
                              item.sample.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                                height: 1.25,
                              ),
                            ),
                          ),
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
                            onTap: () => onToggleBookmark(tileContext),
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
                                  child: ShottiBookmarkIcon(
                                    filled: isSaved,
                                    color: isSaved
                                        ? AppColors.sunbeam
                                        : Colors.white,
                                    size: 23,
                                    shadowColor: const Color(0x880E0B0D),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else if (isSaved)
                      const Positioned(
                        right: 7,
                        top: 7,
                        child: ShottiBookmarkIcon(
                          filled: true,
                          color: AppColors.sunbeam,
                          size: 17,
                          shadowColor: Color(0x990E0B0D),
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

/// Sticky header container with a solid canvas fill and clean subtle bottom
/// divider line that appears when scrolled.
class _DiscoverStickyHeader extends StatelessWidget {
  const _DiscoverStickyHeader({required this.scrollBlend, required this.child});

  final ValueListenable<double> scrollBlend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: scrollBlend,
      child: child,
      builder: (context, blend, content) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border(
              bottom: BorderSide(
                color: const Color(0x14171216).withValues(alpha: 0.08 * blend),
                width: 1.0,
              ),
            ),
          ),
          child: content,
        );
      },
    );
  }
}
