import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/router/app_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';
import 'package:shotti_app/features/studio/presentation/studio_preferences.dart';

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

class _ShottiAppState extends ConsumerState<ShottiApp>
    with WidgetsBindingObserver {
  final ValueNotifier<double> _portalProgress = ValueNotifier<double>(0.0);
  bool _showSplashOverlay = !AppBootstrap.hasCompletedSessionSplash;
  bool _navigatedFromBoot = AppBootstrap.hasCompletedSessionSplash;
  bool _pauseDestinationTickers = false;
  StreamSubscription<SharedPayload>? _shareSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_showSplashOverlay) {
      AppBootstrap.discardPreloadedSplashVideo();
      AppBootstrap.startDeferredServices();
      unawaited(_navigateSkippedSplashDestination());
    }
    unawaited(_startShareIntake());
  }

  Future<void> _navigateSkippedSplashDestination() async {
    final launchToCamera = await ref
        .read(studioPreferencesProvider)
        .getLaunchDirectlyToCamera();
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    final currentPath = router.routerDelegate.currentConfiguration.uri.path;
    if (currentPath == '/boot' || currentPath.isEmpty) {
      router.go(launchToCamera ? '/capture' : '/studio');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(referenceInboxProvider.notifier).reload());
    }
  }

  /// Wires Share-to-Shotti. A share that launches the app skips the splash and
  /// lands on Studio with the `Added to SHOTTI` sheet; shares received while
  /// running just queue the sheet over the current screen.
  Future<void> _startShareIntake() async {
    final source = ref.read(shareIntentSourceProvider);
    _shareSubscription = source.shares.listen(_ingestShare);

    final initial = await source.getInitialShare();
    if (initial == null || !mounted) return;

    if (!_navigatedFromBoot) {
      _navigatedFromBoot = true;
      AppBootstrap.markSessionSplashCompleted();
      AppBootstrap.discardPreloadedSplashVideo();
      setState(() => _showSplashOverlay = false);
      ref.read(appRouterProvider).go('/studio');
    } else if (_showSplashOverlay) {
      AppBootstrap.markSessionSplashCompleted();
      AppBootstrap.discardPreloadedSplashVideo();
      setState(() => _showSplashOverlay = false);
    }
    await _ingestShare(initial);
  }

  Future<void> _ingestShare(SharedPayload payload) async {
    if (payload.imagePaths.isNotEmpty) {
      await ref
          .read(referenceInboxProvider.notifier)
          .ingestAndAnnounce(payload);
      return;
    }
    final url = SharedUrlParser.extractFirstUrl(payload.text);
    if (url != null) {
      ref.read(pendingUrlShareProvider.notifier).stage(url);
    }
  }

  void _handlePrepareDestination(String route) {
    if (_navigatedFromBoot || !mounted) return;
    _navigatedFromBoot = true;
    // Pause background tickers only for animated routes (onboarding) for the
    // entire splash duration; never toggle TickerMode mid-video so Studio or
    // Camera never suffers a didChangeDependencies/RepaintBoundary rebuild.
    if (route != '/studio' && route != '/capture') {
      setState(() => _pauseDestinationTickers = true);
    }
    ref.read(appRouterProvider).go(route);
  }

  void _handlePortalProgress(double progress) {
    _portalProgress.value = progress;
  }

  void _handlePortalComplete() {
    AppBootstrap.markSessionSplashCompleted();
    if (!mounted) return;
    setState(() => _showSplashOverlay = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareSubscription?.cancel();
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
