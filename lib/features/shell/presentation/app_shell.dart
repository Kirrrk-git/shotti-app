import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';

/// Adaptive Option A navigation shell for Shotti (`Studio · References · Together` + Camera orb).
///
/// Mobile renders a Floating Blush Studio Pill containing the 3 symmetric
/// navigation tabs paired beside a detached `58dp` satin-pink Camera orb.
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
