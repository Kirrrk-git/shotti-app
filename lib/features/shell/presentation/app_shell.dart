import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';

/// Adaptive Option A navigation shell for Shotti (`Studio · References · Together` + Camera orb).
///
/// Mobile renders a Floating Blush Studio Pill containing the 3 symmetric
/// navigation tabs paired beside a detached `58dp` satin-pink Camera orb.
/// Wide screens (`>= 720px`) render a Material 3 NavigationRail.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final ValueNotifier<double> _pageProgress;
  final List<int> _tabHistory = <int>[];
  late int _lastObservedBranchIndex;
  bool _isPoppingHistory = false;

  @override
  void initState() {
    super.initState();
    _lastObservedBranchIndex = widget.navigationShell.currentIndex;
    _pageProgress = ValueNotifier<double>(
      _lastObservedBranchIndex.clamp(0, 2).toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.navigationShell.currentIndex;
    if (nextIndex != _lastObservedBranchIndex) {
      if (!_isPoppingHistory) {
        if (_tabHistory.isEmpty ||
            _tabHistory.last != _lastObservedBranchIndex) {
          _tabHistory.add(_lastObservedBranchIndex);
          if (_tabHistory.length > 16) {
            _tabHistory.removeAt(0);
          }
        }
      }
      _lastObservedBranchIndex = nextIndex;
    }
  }

  @override
  void dispose() {
    _pageProgress.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    final int current = widget.navigationShell.currentIndex;
    if (index != current && !_isPoppingHistory) {
      if (_tabHistory.isEmpty || _tabHistory.last != current) {
        _tabHistory.add(current);
        if (_tabHistory.length > 16) {
          _tabHistory.removeAt(0);
        }
      }
      _lastObservedBranchIndex = index;
    }
    widget.navigationShell.goBranch(index, initialLocation: index == current);
  }

  Future<void> _handleSystemBack() async {
    // 1. Dismiss an active software keyboard / text editor first.
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null &&
        primaryFocus.context?.findAncestorStateOfType<EditableTextState>() !=
            null) {
      primaryFocus.unfocus();
      return;
    }

    // 2. Pop nested screens, subsection views, or screen-level PopScopes inside
    // the active branch before stepping across main navigation tabs.
    final int currentIndex = widget.navigationShell.currentIndex;
    final branches = widget.navigationShell.route.branches;
    if (currentIndex >= 0 && currentIndex < branches.length) {
      final branchNav = branches[currentIndex].navigatorKey.currentState;
      if (branchNav != null) {
        final bool handledByBranch = await branchNav.maybePop();
        if (handledByBranch || !mounted) {
          return;
        }
      }
    }

    // 3. Return to the previously visited main destination in session history.
    while (_tabHistory.isNotEmpty) {
      final int previous = _tabHistory.removeLast();
      if (previous != currentIndex &&
          previous >= 0 &&
          previous < branches.length) {
        _isPoppingHistory = true;
        _lastObservedBranchIndex = previous;
        HapticFeedback.selectionClick();
        widget.navigationShell.goBranch(previous);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _isPoppingHistory = false;
        });
        return;
      }
    }

    // 4. At the true application root with empty back history, allow exit.
    await SystemNavigator.pop();
  }

  void _onCapturePressed(BuildContext context) {
    HapticFeedback.mediumImpact();
    dismissKeyboard();
    context.push('/capture');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_handleSystemBack());
        }
      },
      child: _ShellPagerScope(
        pageProgress: _pageProgress,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWideScreen = constraints.maxWidth >= 720;

            if (isWideScreen) {
              return _WideScreenShell(
                navigationShell: widget.navigationShell,
                onDestinationSelected: _onDestinationSelected,
                onCapturePressed: () => _onCapturePressed(context),
              );
            }

            return _MobileScreenShell(
              navigationShell: widget.navigationShell,
              onDestinationSelected: _onDestinationSelected,
              onCapturePressed: () => _onCapturePressed(context),
            );
          },
        ),
      ),
    );
  }
}

class _ShellPagerScope extends InheritedWidget {
  const _ShellPagerScope({required this.pageProgress, required super.child});

  final ValueNotifier<double> pageProgress;

  static ValueNotifier<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ShellPagerScope>()
        ?.pageProgress;
  }

  @override
  bool updateShouldNotify(covariant _ShellPagerScope oldWidget) {
    return pageProgress != oldWidget.pageProgress;
  }
}

class _MobileScreenShell extends StatelessWidget {
  const _MobileScreenShell({
    required this.navigationShell,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final StatefulNavigationShell navigationShell;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _StudioBottomDock(
        currentIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        onCapturePressed: onCapturePressed,
      ),
    );
  }
}

class _StudioBottomDock extends StatefulWidget {
  const _StudioBottomDock({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  @override
  State<_StudioBottomDock> createState() => _StudioBottomDockState();
}

class _StudioBottomDockState extends State<_StudioBottomDock>
    with SingleTickerProviderStateMixin {
  static const double _lobeDiameter = 56.0;
  static const double _lobeStep = 64.0;
  static const double _dockWidth = _lobeDiameter + (_lobeStep * 2);
  static const double _blobMargin = 5.0;

  late final AnimationController _posController;
  late double _startPos;
  late double _targetPos;
  late double _pos;
  int _transitionToken = 0;
  ValueNotifier<double>? _pagerProgress;

  @override
  void initState() {
    super.initState();
    final double initial = widget.currentIndex.clamp(0, 2).toDouble();
    _startPos = initial;
    _targetPos = initial;
    _pos = initial;

    _posController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 290),
        )..addListener(() {
          if (!mounted) return;
          final double t = const Cubic(
            0.25,
            0.85,
            0.35,
            1.0,
          ).transform(_posController.value);
          setState(() {
            _pos = ui.lerpDouble(_startPos, _targetPos, t) ?? _targetPos;
          });
        });

    if (!WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_warmTabAssets());
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextProgress = _ShellPagerScope.maybeOf(context);
    if (nextProgress != _pagerProgress) {
      _pagerProgress?.removeListener(_handlePagerProgress);
      _pagerProgress = nextProgress;
      _pagerProgress?.addListener(_handlePagerProgress);
    }
  }

  void _handlePagerProgress() {
    final progress = _pagerProgress;
    if (!mounted || progress == null) return;
    final double next = progress.value.clamp(0.0, 2.0);
    if ((next - _pos).abs() > 0.001) {
      setState(() => _pos = next);
    }
  }

  Future<void> _warmTabAssets() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final providers = <ImageProvider>[
      ...DemoShowcaseCatalog.exploreItems.map(
        (i) => ResizeImage(AssetImage(i.sample.assetPath), width: 460),
      ),
      ...DemoShowcaseCatalog.demoChallenges.map(
        (c) => ResizeImage(AssetImage(c.imageAsset), width: 680),
      ),
      const AssetImage('assets/brand/shotti_mascot_empty.png'),
    ];
    for (final provider in providers) {
      if (!mounted) return;
      try {
        await precacheImage(provider, context);
      } catch (_) {}
      await Future<void>.delayed(Duration.zero);
    }
  }

  @override
  void didUpdateWidget(covariant _StudioBottomDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    final double nextTarget = widget.currentIndex.clamp(0, 2).toDouble();
    if (nextTarget == _targetPos) return;

    if (_pagerProgress != null) {
      _startPos = _pos;
      _targetPos = nextTarget;
      if (AppMotion.reduceMotion(context)) {
        setState(() => _pos = nextTarget);
      }
      return;
    }

    if (AppMotion.reduceMotion(context)) {
      ++_transitionToken;
      _posController.stop();
      setState(() {
        _startPos = nextTarget;
        _targetPos = nextTarget;
        _pos = nextTarget;
      });
      return;
    }

    final int hopSpan = (nextTarget - _pos).abs().round();
    _posController.stop();
    _posController.duration = hopSpan > 1
        ? const Duration(milliseconds: 370)
        : const Duration(milliseconds: 290);
    _startPos = _pos;
    _targetPos = nextTarget;
    final int token = ++_transitionToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || token != _transitionToken) return;
      _posController.forward(from: 0.0);
    });
  }

  @override
  void dispose() {
    _pagerProgress?.removeListener(_handlePagerProgress);
    _posController.dispose();
    super.dispose();
  }

  double _tabProgress(int tabIndex) {
    return (1.0 - ((_pos - tabIndex).abs() / 0.62)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final double dockBottomInset = bottomPadding > 0 ? bottomPadding + 6 : 14;

    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, dockBottomInset),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: _dockWidth,
            height: _lobeDiameter,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14171216),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
                BoxShadow(
                  color: Color(0x0A171216),
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.78),
                            const Color(0xB4F5F5F8),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.85),
                          width: 1.2,
                        ),
                      ),
                    ),
                    Positioned(
                      left: _blobMargin + (_pos * _lobeStep),
                      top: _blobMargin,
                      child: IgnorePointer(
                        child: Container(
                          width: _lobeDiameter - (_blobMargin * 2),
                          height: _lobeDiameter - (_blobMargin * 2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x16171216),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      child: _NavTabItem(
                        key: const Key('nav_studio'),
                        tab: StudioNavTab.studio,
                        label: 'Vault',
                        isSelected: widget.currentIndex == 0,
                        selectionProgress: _tabProgress(0),
                        size: _lobeDiameter,
                        onTap: () => widget.onDestinationSelected(0),
                      ),
                    ),
                    Positioned(
                      left: _lobeStep,
                      top: 0,
                      child: _NavTabItem(
                        key: const Key('nav_references'),
                        tab: StudioNavTab.references,
                        label: 'Discover',
                        isSelected: widget.currentIndex == 1,
                        selectionProgress: _tabProgress(1),
                        size: _lobeDiameter,
                        onTap: () => widget.onDestinationSelected(1),
                      ),
                    ),
                    Positioned(
                      left: _lobeStep * 2,
                      top: 0,
                      child: _NavTabItem(
                        key: const Key('nav_together'),
                        tab: StudioNavTab.together,
                        label: 'Together',
                        isSelected: widget.currentIndex == 2,
                        selectionProgress: _tabProgress(2),
                        size: _lobeDiameter,
                        onTap: () => widget.onDestinationSelected(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _DetachedCaptureOrb(
            key: const Key('nav_capture'),
            onPressed: widget.onCapturePressed,
          ),
        ],
      ),
    );
  }
}

class _DetachedCaptureOrb extends StatelessWidget {
  const _DetachedCaptureOrb({super.key, required this.onPressed});

  final VoidCallback onPressed;

  static const double diameter = 56.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open camera viewfinder to start recreating',
      child: Tooltip(
        message: 'Start Recreating',
        child: SpringPressable(
          pressedScale: 0.92,
          onTap: onPressed,
          child: Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1.4,
              ),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.clayHighlight,
                  AppColors.clayBody,
                  AppColors.clayLip,
                ],
                stops: [0.0, 0.56, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.clayLip.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const IgnorePointer(
                  child: CustomPaint(
                    painter: _OrbInnerGlowPainter(
                      glowColor: AppColors.claySpecular,
                      tintColor: AppColors.blush,
                    ),
                  ),
                ),
                Center(
                  child: ShottiCameraIcon(
                    size: 29,
                    color: Colors.white,
                    shadowColor: AppColors.clayBerryInk.withValues(alpha: 0.26),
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

class _OrbInnerGlowPainter extends CustomPainter {
  const _OrbInnerGlowPainter({
    required this.glowColor,
    required this.tintColor,
  });

  final Color glowColor;
  final Color tintColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2;
    final Rect bounds = Offset.zero & size;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, -0.55),
          radius: 0.80,
          colors: [
            glowColor.withValues(alpha: 0.28),
            tintColor.withValues(alpha: 0.10),
            glowColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbInnerGlowPainter oldDelegate) {
    return oldDelegate.glowColor != glowColor ||
        oldDelegate.tintColor != tintColor;
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    super.key,
    required this.tab,
    required this.label,
    required this.isSelected,
    required this.selectionProgress,
    required this.size,
    required this.onTap,
  });

  final StudioNavTab tab;
  final String label;
  final bool isSelected;
  final double selectionProgress;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Tooltip(
        message: label,
        child: SpringPressable(
          pressedScale: 0.92,
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: StudioNavIcon(
                tab: tab,
                isSelected: isSelected,
                selectionProgress: selectionProgress,
                outlineOnly: false,
                activeColor: AppColors.obsidian,
                inactiveColor: const Color(0xFF211C26),
                size: 25,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WideScreenShell extends StatelessWidget {
  const _WideScreenShell({
    required this.navigationShell,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final StatefulNavigationShell navigationShell;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: AppColors.surface,
            selectedIndex: currentIndex,
            onDestinationSelected: onDestinationSelected,
            labelType: NavigationRailLabelType.all,
            indicatorColor: AppColors.primaryTint,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTheme.space16),
              child: FloatingActionButton(
                key: const Key('nav_capture'),
                onPressed: onCapturePressed,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 1,
                tooltip: 'Start Recreating',
                child: const Icon(Icons.camera_alt_rounded),
              ),
            ),
            selectedLabelTextStyle: const TextStyle(
              fontFamily: AppTypography.primaryFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.obsidian,
            ),
            unselectedLabelTextStyle: const TextStyle(
              fontFamily: AppTypography.primaryFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.navInactive,
            ),
            destinations: const [
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.studio,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.studio,
                  isSelected: true,
                  activeColor: AppColors.obsidian,
                ),
                label: Text('Vault', key: Key('nav_studio')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.references,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.references,
                  isSelected: true,
                  activeColor: AppColors.obsidian,
                ),
                label: Text('Discover', key: Key('nav_references')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.together,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.together,
                  isSelected: true,
                  activeColor: AppColors.obsidian,
                ),
                label: Text('Together', key: Key('nav_together')),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

/// Native 1:1 swipe container for `StatefulShellRoute` branches with live dock sync,
/// sub-route swipe locking, and smooth nested horizontal carousel overscroll handoff.
class SwipeableBranchPager extends StatefulWidget {
  const SwipeableBranchPager({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<SwipeableBranchPager> createState() => _SwipeableBranchPagerState();
}

class _SwipeableBranchPagerState extends State<SwipeableBranchPager> {
  late final PageController _pageController;
  late int _lastSyncedIndex;
  bool _isAnimatingProgrammatically = false;
  double _nestedOverscroll = 0.0;
  bool _overscrollTriggered = false;

  @override
  void initState() {
    super.initState();
    _lastSyncedIndex = widget.navigationShell.currentIndex;
    _pageController = PageController(initialPage: _lastSyncedIndex)
      ..addListener(_syncPagerProgress);
  }

  void _syncPagerProgress() {
    if (!mounted || !_pageController.hasClients) return;
    final progress = _ShellPagerScope.maybeOf(context);
    if (progress == null) return;
    final double maxPage = (widget.children.length - 1).toDouble().clamp(
      0.0,
      2.0,
    );
    final double page = (_pageController.page ?? _lastSyncedIndex.toDouble())
        .clamp(0.0, maxPage);
    if ((page - progress.value).abs() >= 0.001) {
      progress.value = page;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final progress = _ShellPagerScope.maybeOf(context);
    if (progress != null) {
      final double current = widget.navigationShell.currentIndex.toDouble();
      if (!_pageController.hasClients && progress.value != current) {
        progress.value = current;
      }
    }
  }

  @override
  void didUpdateWidget(covariant SwipeableBranchPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int target = widget.navigationShell.currentIndex;
    if (target == _lastSyncedIndex) return;
    _lastSyncedIndex = target;

    if (!_pageController.hasClients) return;
    final int currentRound = (_pageController.page ?? target.toDouble())
        .round();
    if (currentRound == target) return;

    final bool isWidgetTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    final bool isWide = MediaQuery.sizeOf(context).width >= 720;
    if (AppMotion.reduceMotion(context) || isWide || isWidgetTest) {
      _pageController.jumpToPage(target);
      _ShellPagerScope.maybeOf(context)?.value = target.toDouble();
      return;
    }

    final int hopSpan = (target - (_pageController.page ?? target))
        .abs()
        .round();
    _isAnimatingProgrammatically = true;
    _pageController
        .animateToPage(
          target,
          duration: hopSpan > 1
              ? const Duration(milliseconds: 340)
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (mounted) {
            _isAnimatingProgrammatically = false;
          }
        });
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_syncPagerProgress)
      ..dispose();
    super.dispose();
  }

  bool _canSwipeTabs() {
    if (MediaQuery.sizeOf(context).width >= 720) return false;
    final int current = widget.navigationShell.currentIndex;
    final branches = widget.navigationShell.route.branches;
    if (current < 0 || current >= branches.length) return false;
    final navState = branches[current].navigatorKey.currentState;
    if (navState != null && navState.canPop()) return false;
    return true;
  }

  bool _handleNestedScrollNotification(ScrollNotification notification) {
    if (notification.depth == 0 ||
        notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _nestedOverscroll = 0.0;
      _overscrollTriggered = false;
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      if ((notification.scrollDelta ?? 0.0).abs() > 0.5) {
        _nestedOverscroll = 0.0;
      }
      return false;
    }
    if (notification is OverscrollNotification &&
        _canSwipeTabs() &&
        !_overscrollTriggered) {
      _nestedOverscroll += notification.overscroll;
      final int current = widget.navigationShell.currentIndex;
      if (_nestedOverscroll >= 52.0 && current < widget.children.length - 1) {
        _overscrollTriggered = true;
        _nestedOverscroll = 0.0;
        HapticFeedback.selectionClick();
        widget.navigationShell.goBranch(current + 1);
      } else if (_nestedOverscroll <= -52.0 && current > 0) {
        _overscrollTriggered = true;
        _nestedOverscroll = 0.0;
        HapticFeedback.selectionClick();
        widget.navigationShell.goBranch(current - 1);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pageProgress = _ShellPagerScope.maybeOf(context);
    final int currentIndex = widget.navigationShell.currentIndex;

    return NotificationListener<ScrollNotification>(
      onNotification: _handleNestedScrollNotification,
      child: PageView(
        key: const Key('app_shell_pager'),
        controller: _pageController,
        physics: _ConditionalBouncingPagePhysics(canSwipe: _canSwipeTabs),
        onPageChanged: (index) {
          if (_isAnimatingProgrammatically) return;
          if (index != widget.navigationShell.currentIndex) {
            _lastSyncedIndex = index;
            HapticFeedback.selectionClick();
            widget.navigationShell.goBranch(index);
          }
        },
        children: [
          for (int i = 0; i < widget.children.length; i++)
            _KeepAliveBranchPage(
              index: i,
              currentIndex: currentIndex,
              pageProgress: pageProgress,
              child: widget.children[i],
            ),
        ],
      ),
    );
  }
}

class _ConditionalBouncingPagePhysics extends BouncingScrollPhysics {
  const _ConditionalBouncingPagePhysics({super.parent, required this.canSwipe});

  final bool Function() canSwipe;

  @override
  _ConditionalBouncingPagePhysics applyTo(ScrollPhysics? ancestor) {
    return _ConditionalBouncingPagePhysics(
      parent: buildParent(ancestor),
      canSwipe: canSwipe,
    );
  }

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) {
    if (!canSwipe()) return false;
    return super.shouldAcceptUserOffset(position);
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (!canSwipe()) return 0.0;
    return super.applyPhysicsToUserOffset(position, offset);
  }
}

class _KeepAliveBranchPage extends StatefulWidget {
  const _KeepAliveBranchPage({
    required this.index,
    required this.currentIndex,
    required this.pageProgress,
    required this.child,
  });

  final int index;
  final int currentIndex;
  final ValueNotifier<double>? pageProgress;
  final Widget child;

  @override
  State<_KeepAliveBranchPage> createState() => _KeepAliveBranchPageState();
}

class _KeepAliveBranchPageState extends State<_KeepAliveBranchPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final progress = widget.pageProgress;
    if (progress == null) {
      return TickerMode(
        enabled: widget.currentIndex == widget.index,
        child: widget.child,
      );
    }
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, value, child) {
        final bool enabled =
            (value - widget.index).abs() < 0.99 ||
            widget.currentIndex == widget.index;
        return TickerMode(enabled: enabled, child: child!);
      },
      child: widget.child,
    );
  }
}
