import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/router/app_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';

/// Root application widget for Shotti.
///
/// Hosts [SplashScreen] as a live overlay above the router viewport so the
/// destination screen pre-mounts quietly behind the splash and glides smoothly
/// into view as the `'o'` aperture dissolves into [AppColors.background].
class ShottiApp extends ConsumerStatefulWidget {
  const ShottiApp({super.key});

  @override
  ConsumerState<ShottiApp> createState() => _ShottiAppState();
}

class _ShottiAppState extends ConsumerState<ShottiApp> {
  static const double _revealStart = 0.24;

  final ValueNotifier<double> _portalProgress = ValueNotifier<double>(0.0);
  bool _showSplashOverlay = true;
  bool _navigatedFromBoot = false;

  void _handlePrepareDestination(String route) {
    if (_navigatedFromBoot || !mounted) return;
    _navigatedFromBoot = true;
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
                  builder: (context, t, routerChild) {
                    if (reduceMotion || t < _revealStart) {
                      return routerChild!;
                    }
                    final double revealT = Curves.easeOutCubic.transform(
                      ((t - _revealStart) / (1.0 - _revealStart)).clamp(
                        0.0,
                        1.0,
                      ),
                    );
                    return Transform.translate(
                      offset: Offset(0, 10.0 * (1.0 - revealT)),
                      child: routerChild,
                    );
                  },
                  child: child,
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
