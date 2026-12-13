import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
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

class _StudioBottomDock extends StatelessWidget {
  const _StudioBottomDock({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  static const double _pillHeight = 62.0;
  static const double _maxDockWidth = 520.0;

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final double dockBottomInset = bottomPadding > 0 ? bottomPadding + 6 : 14;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        IgnorePointer(
          child: Container(
            height: _pillHeight + dockBottomInset + 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.45, 1.0],
                colors: [
                  AppColors.background.withValues(alpha: 0.0),
                  AppColors.background.withValues(alpha: 0.78),
                  AppColors.background.withValues(alpha: 0.96),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, dockBottomInset),
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxDockWidth),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      height: _pillHeight,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.clayWarmShadow,
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.72),
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _NavTabItem(
                                    key: const Key('nav_studio'),
                                    tab: StudioNavTab.studio,
                                    label: 'Studio',
                                    isSelected: currentIndex == 0,
                                    onTap: () => onDestinationSelected(0),
                                  ),
                                ),
                                Expanded(
                                  child: _NavTabItem(
                                    key: const Key('nav_references'),
                                    tab: StudioNavTab.references,
                                    label: 'References',
                                    isSelected: currentIndex == 1,
                                    onTap: () => onDestinationSelected(1),
                                  ),
                                ),
                                Expanded(
                                  child: _NavTabItem(
                                    key: const Key('nav_together'),
                                    tab: StudioNavTab.together,
                                    label: 'Together',
                                    isSelected: currentIndex == 2,
                                    onTap: () => onDestinationSelected(2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _DetachedCaptureOrb(
                    key: const Key('nav_capture'),
                    onPressed: onCapturePressed,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetachedCaptureOrb extends StatelessWidget {
  const _DetachedCaptureOrb({super.key, required this.onPressed});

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
          child: Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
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
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 27,
                    shadows: [
                      Shadow(
                        color: AppColors.clayBerryInk.withValues(alpha: 0.28),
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
    required this.onTap,
  });

  final StudioNavTab tab;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected ? AppColors.primary : AppColors.navInactive;
    final Duration duration = AppMotion.resolveDuration(
      context,
      AppMotion.state,
    );
    final bool reduceMotion = AppMotion.reduceMotion(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: SpringPressable(
        pressedScale: 0.94,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOutExpo,
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryTint : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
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
                  activeColor: AppColors.primary,
                  size: 22,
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
                      fontSize: 10.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                    child: Text(label, maxLines: 1, softWrap: false),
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
              color: AppColors.primary,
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
                  activeColor: AppColors.primary,
                ),
                label: Text('Studio', key: Key('nav_studio')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.references,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.references,
                  isSelected: true,
                  activeColor: AppColors.primary,
                ),
                label: Text('References', key: Key('nav_references')),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.together,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.together,
                  isSelected: true,
                  activeColor: AppColors.primary,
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
