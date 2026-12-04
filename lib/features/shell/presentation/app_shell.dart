import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/shell/presentation/widgets/intentional_page_scroll_physics.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';

/// Branch container supporting intentional horizontal swipes across the 4
/// top-level pages (Home, Explore, Friends, Profile) while guarding inner
/// horizontal strips and sliders against accidental page switches.
class AppShellPager extends StatefulWidget {
  const AppShellPager({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  /// Temporarily locks horizontal tab swiping while an inner full-screen gesture
  /// surface (such as Discover's card deck) owns the active pointer.
  static final ValueNotifier<bool> isSwipeLocked = ValueNotifier<bool>(false);

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<AppShellPager> createState() => _AppShellPagerState();
}

class _AppShellPagerState extends State<AppShellPager> {
  late final PageController _pageController;
  late int _dragAnchorPage;
  bool _isProgrammaticMove = false;
  bool _isUserSwipeCommit = false;

  @override
  void initState() {
    super.initState();
    _dragAnchorPage = widget.navigationShell.currentIndex;
    _pageController = PageController(initialPage: _dragAnchorPage);
  }

  @override
  void didUpdateWidget(covariant AppShellPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int target = widget.navigationShell.currentIndex;
    if (target != oldWidget.navigationShell.currentIndex) {
      _dragAnchorPage = target;
      if (_isUserSwipeCommit) {
        _isUserSwipeCommit = false;
        return;
      }
      _syncToPage(target);
    }
  }

  void _syncToPage(int target) {
    if (!_pageController.hasClients) return;
    final int current =
        _pageController.page?.round() ?? widget.navigationShell.currentIndex;
    if (current == target) return;

    final bool reduceMotion = AppMotion.reduceMotion(context);
    if (reduceMotion || (target - current).abs() > 1) {
      _isProgrammaticMove = true;
      _pageController.jumpToPage(target);
      _isProgrammaticMove = false;
      return;
    }

    _isProgrammaticMove = true;
    _pageController
        .animateToPage(
          target,
          duration: AppMotion.state,
          curve: AppMotion.easeOutExpo,
        )
        .whenComplete(() {
          if (mounted) {
            _isProgrammaticMove = false;
          }
        });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          final int settled = _pageController.hasClients
              ? (_pageController.page?.round() ??
                    widget.navigationShell.currentIndex)
              : widget.navigationShell.currentIndex;
          if (settled != _dragAnchorPage) {
            setState(() => _dragAnchorPage = settled);
          }
        } else if (notification is ScrollEndNotification) {
          _isProgrammaticMove = false;
          final int settled = _pageController.hasClients
              ? (_pageController.page?.round() ??
                    widget.navigationShell.currentIndex)
              : widget.navigationShell.currentIndex;
          if (settled != _dragAnchorPage) {
            setState(() => _dragAnchorPage = settled);
          }
        }
        return false;
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: AppShellPager.isSwipeLocked,
        builder: (context, isLocked, _) {
          return PageView.builder(
            key: const Key('app_shell_pager'),
            controller: _pageController,
            physics: isLocked
                ? const NeverScrollableScrollPhysics()
                : IntentionalPageScrollPhysics(
                    settledPage: _dragAnchorPage,
                    pageCount: widget.children.length,
                  ),
            itemCount: widget.children.length,
            onPageChanged: (index) {
              if (_isProgrammaticMove) return;
              if (index != widget.navigationShell.currentIndex) {
                HapticFeedback.selectionClick();
                _dragAnchorPage = index;
                _isUserSwipeCommit = true;
                widget.navigationShell.goBranch(index);
                _isUserSwipeCommit = false;
              }
            },
            itemBuilder: (context, index) {
              return _KeepAliveBranch(child: widget.children[index]);
            },
          );
        },
      ),
    );
  }
}

class _KeepAliveBranch extends StatefulWidget {
  const _KeepAliveBranch({required this.child});

  final Widget child;

  @override
  State<_KeepAliveBranch> createState() => _KeepAliveBranchState();
}

class _KeepAliveBranchState extends State<_KeepAliveBranch>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Adaptive navigation shell for Shotti.
///
/// Mobile renders the full-width white notched bottom bar with 4 labeled
/// destinations (`Home`, `Explore`, `Friends`, `Profile`) cradling the centered
/// Coral-Berry camera FAB.
/// Wide screens (`>= 720px`) render a Material 3 NavigationRail.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onCapturePressed(BuildContext context) {
    HapticFeedback.mediumImpact();
    context.push('/capture');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = constraints.maxWidth >= 720;

        if (isWideScreen) {
          return _WideScreenShell(
            navigationShell: navigationShell,
            onDestinationSelected: _onDestinationSelected,
            onCapturePressed: () => _onCapturePressed(context),
          );
        }

        return _MobileScreenShell(
          navigationShell: navigationShell,
          onDestinationSelected: _onDestinationSelected,
          onCapturePressed: () => _onCapturePressed(context),
        );
      },
    );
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

    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && currentIndex != 0) {
          onDestinationSelected(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: _StudioBottomDock(
          currentIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          onCapturePressed: onCapturePressed,
        ),
      ),
    );
  }
}

class _StudioBottomDock extends StatelessWidget {
  const _StudioBottomDock({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  static const double _barInteractiveHeight = 62.0;
  static const double _defaultBottomInset = 12.0;
  static const double _topCornerRadius = 20.0;
  static const double _fabDiameter = _CenterCaptureOrb.diameter;
  static const double _fabRadius = _fabDiameter / 2;
  static const double _fabProtrusion = 10.0;
  static const double _notchMargin = 8.5;
  static const double _notchRadius = _fabRadius + _notchMargin;
  static const double _notchShoulderRadius = 18.0;
  static const double _centerSpacerWidth = 92.0;
  static const double _tabMaxContentWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final double dockBottomInset = bottomPadding > 0
        ? bottomPadding
        : _defaultBottomInset;
    final double barHeight = _barInteractiveHeight + dockBottomInset;
    final double totalHeight = _fabProtrusion + barHeight;
    final double fabCenterBelowTop = _fabRadius - _fabProtrusion;

    return SizedBox(
      height: totalHeight,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: CustomPaint(
                    painter: _NotchedCenterFabBarPainter(
                      topCornerRadius: _topCornerRadius,
                      notchRadius: _notchRadius,
                      notchShoulderRadius: _notchShoulderRadius,
                      fabCenterBelowTop: fabCenterBelowTop,
                      fillColor: AppColors.surface,
                      shadowColor: Colors.black,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(bottom: dockBottomInset),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _tabMaxContentWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _NavTabItem(
                              key: const Key('nav_home'),
                              tab: StudioNavTab.home,
                              label: 'Home',
                              isSelected: currentIndex == 0,
                              onTap: () => onDestinationSelected(0),
                            ),
                            _NavTabItem(
                              key: const Key('nav_explore'),
                              tab: StudioNavTab.explore,
                              label: 'Discover',
                              isSelected: currentIndex == 1,
                              onTap: () => onDestinationSelected(1),
                            ),
                            const SizedBox(width: _centerSpacerWidth),
                            _NavTabItem(
                              key: const Key('nav_challenges'),
                              tab: StudioNavTab.challenges,
                              label: 'Challenges',
                              isSelected: currentIndex == 2,
                              onTap: () => onDestinationSelected(2),
                            ),
                            _NavTabItem(
                              key: const Key('nav_profile'),
                              tab: StudioNavTab.profile,
                              label: 'Profile',
                              isSelected: currentIndex == 3,
                              onTap: () => onDestinationSelected(3),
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
          Positioned(
            top: 0,
            child: _CenterCaptureOrb(
              key: const Key('nav_capture'),
              onPressed: onCapturePressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotchedCenterFabBarPainter extends CustomPainter {
  const _NotchedCenterFabBarPainter({
    required this.topCornerRadius,
    required this.notchRadius,
    required this.notchShoulderRadius,
    required this.fabCenterBelowTop,
    required this.fillColor,
    required this.shadowColor,
  });

  final double topCornerRadius;
  final double notchRadius;
  final double notchShoulderRadius;
  final double fabCenterBelowTop;
  final Color fillColor;
  final Color shadowColor;

  ({double shoulderStartDx, double joinDx, double joinY})
  _computeNotchGeometry() {
    final double dyCenters = notchShoulderRadius - fabCenterBelowTop;
    final double sumRadii = notchRadius + notchShoulderRadius;
    final double shoulderStartDx = math.sqrt(
      math.max(0.0, sumRadii * sumRadii - dyCenters * dyCenters),
    );
    final double t = notchShoulderRadius / sumRadii;
    final double joinDx = shoulderStartDx * (1.0 - t);
    final double joinY =
        notchShoulderRadius + (fabCenterBelowTop - notchShoulderRadius) * t;
    return (shoulderStartDx: shoulderStartDx, joinDx: joinDx, joinY: joinY);
  }

  void _appendUCurve(
    Path path,
    double cx,
    ({double shoulderStartDx, double joinDx, double joinY}) notch,
  ) {
    final Radius shoulderArcRadius = Radius.circular(notchShoulderRadius);
    final Radius cradleArcRadius = Radius.circular(notchRadius);
    path
      ..arcToPoint(
        Offset(cx - notch.joinDx, notch.joinY),
        radius: shoulderArcRadius,
        clockwise: true,
      )
      ..arcToPoint(
        Offset(cx + notch.joinDx, notch.joinY),
        radius: cradleArcRadius,
        clockwise: false,
      )
      ..arcToPoint(
        Offset(cx + notch.shoulderStartDx, 0),
        radius: shoulderArcRadius,
        clockwise: true,
      );
  }

  Path _buildTopContourPath(Size size) {
    final double w = size.width;
    final double cx = w / 2;
    final notch = _computeNotchGeometry();
    final Radius topRadius = Radius.circular(topCornerRadius);

    if (w < (topCornerRadius + notch.shoulderStartDx) * 2) {
      return Path()
        ..moveTo(0, topCornerRadius)
        ..arcToPoint(
          Offset(topCornerRadius, 0),
          radius: topRadius,
          clockwise: true,
        )
        ..lineTo(w - topCornerRadius, 0)
        ..arcToPoint(
          Offset(w, topCornerRadius),
          radius: topRadius,
          clockwise: true,
        );
    }

    final Path path = Path()
      ..moveTo(0, topCornerRadius)
      ..arcToPoint(
        Offset(topCornerRadius, 0),
        radius: topRadius,
        clockwise: true,
      )
      ..lineTo(cx - notch.shoulderStartDx, 0);
    _appendUCurve(path, cx, notch);
    return path
      ..lineTo(w - topCornerRadius, 0)
      ..arcToPoint(
        Offset(w, topCornerRadius),
        radius: topRadius,
        clockwise: true,
      );
  }

  Path _buildBarPath(Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path topContour = _buildTopContourPath(size);
    return Path.from(topContour)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path topContour = _buildTopContourPath(size);
    final Path path = _buildBarPath(size);

    // Even, balanced contour shadows across the whole bar top and U-crater.
    canvas.save();
    canvas.translate(0, -1.2);
    canvas.drawPath(
      topContour,
      Paint()
        ..color = shadowColor.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(0, -0.5);
    canvas.drawPath(
      topContour,
      Paint()
        ..color = shadowColor.withValues(alpha: 0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.restore();

    final Paint fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedCenterFabBarPainter oldDelegate) {
    return oldDelegate.topCornerRadius != topCornerRadius ||
        oldDelegate.notchRadius != notchRadius ||
        oldDelegate.notchShoulderRadius != notchShoulderRadius ||
        oldDelegate.fabCenterBelowTop != fabCenterBelowTop ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

class _CenterCaptureOrb extends StatelessWidget {
  const _CenterCaptureOrb({super.key, required this.onPressed});

  final VoidCallback onPressed;

  static const double diameter = 58.0;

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
          child: ClipOval(
            child: Container(
              width: diameter,
              height: diameter,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryVibrant,
                    AppColors.primary,
                    AppColors.primaryPressed,
                  ],
                  stops: [0.0, 0.58, 1.0],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Subtle top internal radial sheen for a refined, tactile CTA finish.
                  const IgnorePointer(
                    child: CustomPaint(
                      painter: _OrbInnerGlowPainter(
                        glowColor: Colors.white,
                        tintColor: AppColors.blush,
                      ),
                    ),
                  ),
                  Center(
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 27,
                      shadows: [
                        Shadow(
                          color: AppColors.primaryPressed.withValues(
                            alpha: 0.40,
                          ),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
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

    // Soft internal top-center radial glow (no harsh white outer ring).
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, -0.55),
          radius: 0.80,
          colors: [
            glowColor.withValues(alpha: 0.22),
            tintColor.withValues(alpha: 0.08),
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
    required this.onTap,
  });

  final StudioNavTab tab;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected
        ? AppColors.textPrimary
        : AppColors.navInactive;
    final Duration duration = AppMotion.resolveDuration(
      context,
      AppMotion.state,
    );
    final bool reduceMotion = AppMotion.reduceMotion(context);

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: SpringPressable(
          pressedScale: 0.93,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: (isSelected && !reduceMotion) ? 1.05 : 1.0,
                    duration: duration,
                    curve: AppMotion.easeOutExpo,
                    child: StudioNavIcon(
                      tab: tab,
                      isSelected: isSelected,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        style: DefaultTextStyle.of(context).style.copyWith(
                          color: color,
                          fontSize: 9.5,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          letterSpacing: 0.15,
                        ),
                        child: Text(label, maxLines: 1, softWrap: false),
                      ),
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
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            unselectedLabelTextStyle: const TextStyle(
              fontFamily: AppTypography.primaryFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.navInactive,
            ),
            destinations: const [
              NavigationRailDestination(
                icon: StudioNavIcon(tab: StudioNavTab.home, isSelected: false),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.home,
                  isSelected: true,
                ),
                label: Text('Home', key: Key('nav_home')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.explore,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.explore,
                  isSelected: true,
                ),
                label: Text('Discover', key: Key('nav_explore')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.challenges,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.challenges,
                  isSelected: true,
                ),
                label: Text('Challenges', key: Key('nav_challenges')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.profile,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.profile,
                  isSelected: true,
                ),
                label: Text('Profile', key: Key('nav_profile')),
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
