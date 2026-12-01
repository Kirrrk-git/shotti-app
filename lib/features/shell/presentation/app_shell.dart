import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/shell/presentation/widgets/studio_nav_icons.dart';

/// Adaptive navigation shell for Shotti.
///
/// Mobile uses a 5-slot rounded frosted bottom bar (Home, Explore, central
/// raised violet orb, Friends, Profile) matching the reference layouts.
/// Wide screens use a Material 3 NavigationRail with all 4 destinations.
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
        bottomNavigationBar: _ReferenceBottomBar(
          currentIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          onCapturePressed: onCapturePressed,
        ),
      ),
    );
  }
}

class _ReferenceBottomBar extends StatelessWidget {
  const _ReferenceBottomBar({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onCapturePressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCapturePressed;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final barHeight = 68.0 + bottomPadding;

    return SizedBox(
      height: barHeight + 12,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Frosted white rounded dock container
          Container(
            height: barHeight,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.only(
                    left: 8,
                    right: 8,
                    top: 6,
                    bottom: bottomPadding > 0 ? bottomPadding : 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.lavender200.withValues(alpha: 0.65),
                        width: 1,
                      ),
                    ),
                  ),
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
                        label: 'Explore',
                        isSelected: currentIndex == 1,
                        onTap: () => onDestinationSelected(1),
                      ),
                      // Center spacer for the protruding orb
                      const SizedBox(width: 72),
                      _NavTabItem(
                        key: const Key('nav_friends'),
                        tab: StudioNavTab.friends,
                        label: 'Friends',
                        isSelected: currentIndex == 2,
                        showActivePill: true,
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

          // Center protruding vibrant violet orb
          Positioned(
            bottom: bottomPadding + 14,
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

class _CenterCaptureOrb extends StatelessWidget {
  const _CenterCaptureOrb({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open camera viewfinder to start recreating',
      child: Tooltip(
        message: 'Start Recreating',
        child: SpringPressable(
          pressedScale: 0.90,
          onTap: onPressed,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF936BFF),
                  Color(0xFF6B46F6),
                  AppColors.primary,
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.92),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.38),
                  blurRadius: 18,
                  spreadRadius: -1,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
                size: 25,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    super.key,
    required this.tab,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.showActivePill = false,
  });

  final StudioNavTab tab;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showActivePill;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.textSecondary;
    final duration = AppMotion.resolveDuration(context, AppMotion.state);
    final reduceMotion = AppMotion.reduceMotion(context);

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: SpringPressable(
          pressedScale: 0.92,
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.easeOutExpo,
              height: AppTheme.minTouchTarget,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (isSelected && showActivePill)
                    ? AppColors.primaryTint.withValues(alpha: 0.85)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: (isSelected && !reduceMotion) ? 1.06 : 1.0,
                    duration: duration,
                    curve: AppMotion.easeOutExpo,
                    child: StudioNavIcon(
                      tab: tab,
                      isSelected: isSelected,
                      size: 21,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        style: DefaultTextStyle.of(context).style.copyWith(
                          color: color,
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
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
                onPressed: onCapturePressed,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 1,
                tooltip: 'Start Recreating',
                child: const Icon(Icons.camera_alt_rounded),
              ),
            ),
            selectedLabelTextStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
            unselectedLabelTextStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
            destinations: const [
              NavigationRailDestination(
                icon: StudioNavIcon(tab: StudioNavTab.home, isSelected: false),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.home,
                  isSelected: true,
                ),
                label: Text('Home'),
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
                label: Text('Explore'),
              ),
              NavigationRailDestination(
                icon: StudioNavIcon(
                  tab: StudioNavTab.friends,
                  isSelected: false,
                ),
                selectedIcon: StudioNavIcon(
                  tab: StudioNavTab.friends,
                  isSelected: true,
                ),
                label: Text('Friends'),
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
                label: Text('Profile'),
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
