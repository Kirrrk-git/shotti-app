import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/router/app_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';

/// Root application widget for Shotti.
///
/// Hosts [SplashScreen] above the router viewport so the destination mounts
/// quietly before video frame 0 (with background tickers paused until `'o'`
/// opens), then emerges smoothly through the growing `'o'` oval silhouette.
class ShottiApp extends ConsumerStatefulWidget {
  const ShottiApp({super.key});

  @override
  ConsumerState<ShottiApp> createState() => _ShottiAppState();
}

class _ShottiAppState extends ConsumerState<ShottiApp> {
  final ValueNotifier<double> _portalProgress = ValueNotifier<double>(0.0);
  bool _showSplashOverlay = true;
  bool _navigatedFromBoot = false;
  bool _pauseDestinationTickers = false;

  void _handlePrepareDestination(String route) {
    if (_navigatedFromBoot || !mounted) return;
    _navigatedFromBoot = true;
    // Pause background tickers only for animated routes (onboarding) for the
    // entire splash duration; never toggle TickerMode mid-video so HomeScreen
    // never suffers a didChangeDependencies/RepaintBoundary rebuild mid-zoom.
    if (route != '/home') {
      setState(() => _pauseDestinationTickers = true);
    }
    ref.read(appRouterProvider).go(route);
  }

  void _handlePortalProgress(double progress) {
    _portalProgress.value = progress;
  }

  void _handlePortalComplete() {
    if (!mounted) return;
    setState(() => _showSplashOverlay = false);
  }

  @override
  void dispose() {
    _portalProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Shotti',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        if (!_showSplashOverlay) {
          return child ?? const SizedBox.shrink();
        }

        final bool reduceMotion = AppMotion.reduceMotion(context);
        return ColoredBox(
          color: AppColors.background,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (child != null)
                ValueListenableBuilder<double>(
                  valueListenable: _portalProgress,
                  builder: (context, revealT, routerChild) {
                    final double clampedT = revealT.clamp(0.0, 1.0);
                    final bool tickersEnabled = !_pauseDestinationTickers;

                    if (reduceMotion) {
                      return TickerMode(
                        enabled: tickersEnabled,
                        child: routerChild!,
                      );
                    }

                    // Subtle cream dissolve over the destination during the
                    // tiny opening phase (`0.0 -> 0.36`) so Home materializes
                    // smoothly inside `'o'` without any sudden edge pop.
                    final double veilAlpha =
                        1.0 -
                        Curves.easeOutCubic.transform(
                          (clampedT / 0.36).clamp(0.0, 1.0),
                        );
                    final double zoomT = Curves.easeOutCubic.transform(
                      clampedT,
                    );

                    return TickerMode(
                      enabled: tickersEnabled,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Transform.scale(
                            scale: 0.93 + 0.07 * zoomT,
                            alignment: Alignment.center,
                            child: routerChild,
                          ),
                          if (veilAlpha > 0.001)
                            IgnorePointer(
                              child: ColoredBox(
                                color: AppColors.background.withValues(
                                  alpha: veilAlpha,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                  child: RepaintBoundary(child: child),
                ),
              SplashScreen(
                onPrepareDestination: _handlePrepareDestination,
                onPortalProgress: _handlePortalProgress,
                onPortalComplete: _handlePortalComplete,
              ),
            ],
          ),
        );
      },
    );
  }
}
