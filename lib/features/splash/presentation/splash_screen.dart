import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:video_player/video_player.dart';

/// Full-bleed video-backed brand launch screen playing `assets/media/shotti_splash_v2.mp4`.
///
/// Renders the `9:20` (`1080x2400`) animation edge-to-edge via [BoxFit.cover]
/// over a matching studio cream backdrop, then hands off seamlessly once the
/// baked `'o'` zoom resolves to `#FFFBF7` (`~3.04s`) and dissolves smoothly
/// into the pre-mounted destination.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.onPrepareDestination,
    this.onPortalProgress,
    this.onPortalComplete,
  });

  /// Called once the destination route (`/home` or `/onboarding`) is known so
  /// the host shell can mount it quietly underneath the splash layer.
  final ValueChanged<String>? onPrepareDestination;

  /// Emits normalized exit reveal progress (`0.0 -> 1.0`) across the two-phase
  /// zoom-and-dissolve handoff so the host can animate a subtle settle.
  final ValueChanged<double>? onPortalProgress;

  /// Called when the exit reveal finishes and the splash overlay can unmount.
  final VoidCallback? onPortalComplete;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  static const String _posterAsset = 'assets/media/shotti_splash_poster.png';
  static const Duration _fallbackDuration = Duration(milliseconds: 2400);
  static const Duration _reducedHold = Duration(milliseconds: 650);
  static const Duration _videoInitTimeout = Duration(milliseconds: 4000);
  static const Duration _firstFrameTimeout = Duration(milliseconds: 2500);
  static const Duration _stallTimeout = Duration(milliseconds: 1800);
  static const Duration _maxPlaybackDuration = Duration(milliseconds: 7500);

  /// `shotti_splash_v2.mp4` (`3.25s`, 30 fps Main@L4.0 faststart, 0 B-frames)
  /// resolves its `'o'` aperture into solid `#FFFBF7` by `~3.08s–3.16s`.
  /// Mount the destination at `2.86s` once the animation is finishing, trigger
  /// the handoff at `3.06s`, and start Firebase/feed warmup after the exit so
  /// cold standalone playback gets uncontested CPU, GPU, and I/O.
  static const Duration _destinationMountTime = Duration(milliseconds: 2860);
  static const Duration _portalTriggerTime = Duration(milliseconds: 3060);
  static const Duration _portalOutroDuration = Duration(milliseconds: 500);
  static const double _veilOpaquePoint = 0.24;

  static const List<String> _homeWarmupAssets = [
    'assets/recreation_pairs/recreated_floral_portrait.jpg',
    'assets/demo_gallery/demo_floral_portrait.jpg',
    'assets/demo_gallery/demo_headphones_portrait.jpg',
    'assets/demo_gallery/demo_twilight_silhouette.jpg',
    'assets/demo_gallery/demo_neon_street.jpg',
    'assets/sample_references/sample_portrait.jpg',
  ];

  VideoPlayerController? _videoController;
  Ticker? _playbackTicker;
  final Stopwatch _playbackWatch = Stopwatch();
  final Stopwatch _wallPlaybackWatch = Stopwatch();
  Duration _playbackSeed = Duration.zero;
  Duration _lastReportedPosition = Duration.zero;
  Duration _lastProgressWall = Duration.zero;
  bool _hasRenderedFirstFrame = false;
  late final AnimationController _portalController;
  AnimationController? _fallbackController;
  Timer? _stallWatchdog;
  bool? _onboardingCompleted;
  bool _preparedDestination = false;
  bool _isVideoReady = false;
  bool _videoReleased = false;
  bool _videoFailed = false;
  bool _isExiting = false;
  bool _hasNavigated = false;
  bool _startedPlayback = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _isOverlayHosted => widget.onPortalComplete != null;

  @override
  void initState() {
    super.initState();
    _portalController =
        AnimationController(vsync: this, duration: _portalOutroDuration)
          ..addListener(_handlePortalTick)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _completeNavigation();
            }
          });
    _preloadOnboardingState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_startedPlayback && !_hasNavigated) {
      _startedPlayback = true;
      _startSplashSequence();
    }
  }

  Future<void> _preloadOnboardingState() async {
    bool completed = false;
    try {
      final preloaded = AppBootstrap.peekOnboardingCompleted();
      completed = preloaded != null
          ? await preloaded
          : await ref
                .read(onboardingPreferencesProvider)
                .isOnboardingCompleted();
    } catch (_) {
      completed = false;
    }

    if (!mounted) return;
    _onboardingCompleted = completed;

    if (widget.onPrepareDestination != null &&
        (_isWidgetTest || AppMotion.reduceMotion(context) || _videoFailed)) {
      _dispatchPrepareDestination();
    }
  }

  void _dispatchPrepareDestination() {
    if (_preparedDestination || !mounted) return;
    final bool? completed = _onboardingCompleted;
    if (completed == null) return;
    _preparedDestination = true;
    widget.onPrepareDestination?.call(completed ? '/home' : '/onboarding');
  }

  Future<void> _startSplashSequence() async {
    final bool reduce = AppMotion.reduceMotion(context);
    if (reduce) {
      AppBootstrap.startDeferredServices();
      _dispatchPrepareDestination();
      _scheduleFallback(_reducedHold);
      return;
    }

    if (_isWidgetTest || !AppBootstrap.supportsSplashVideo) {
      _videoFailed = true;
      AppBootstrap.startDeferredServices();
      _dispatchPrepareDestination();
      _scheduleFallback(_fallbackDuration);
      return;
    }

    try {
      final acquired = AppBootstrap.acquireSplashVideo();
      final controller = acquired.controller;
      _videoController = controller;
      await acquired.initFuture.timeout(_videoInitTimeout);
      if (!mounted || _hasNavigated) {
        return;
      }
      controller.addListener(_handleVideoState);
      setState(() => _isVideoReady = true);
      await controller.play();
      if (!mounted || _hasNavigated || _isExiting) return;

      _lastReportedPosition = controller.value.position;
      _hasRenderedFirstFrame = _lastReportedPosition > Duration.zero;
      _lastProgressWall = Duration.zero;
      _wallPlaybackWatch
        ..reset()
        ..start();
      _playbackTicker ??= createTicker(_onPlaybackTick)..start();
      _stallWatchdog?.cancel();
      _stallWatchdog = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _checkPlaybackStall(),
      );
    } catch (e) {
      AppLogger.w(
        'Splash video playback unavailable, using poster fallback: $e',
        component: 'SplashScreen',
      );
      if (mounted && !_hasNavigated) {
        setState(() => _videoFailed = true);
        AppBootstrap.startDeferredServices();
        _dispatchPrepareDestination();
        _scheduleFallback(const Duration(milliseconds: 1400));
      }
    }
  }

  void _warmupHomeDestination() {
    ref.read(recreationsControllerProvider);
    for (final asset in _homeWarmupAssets) {
      unawaited(precacheImage(AssetImage(asset), context).catchError((_) {}));
    }
  }

  void _scheduleFallback(Duration delay) {
    _fallbackController?.dispose();
    final anim = AnimationController(
      vsync: this,
      duration: delay,
      animationBehavior: AnimationBehavior.preserve,
    );
    _fallbackController = anim;
    anim.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _beginPortalExit();
      }
    });
    anim.forward();
  }

  void _onPlaybackTick(Duration _) {
    final controller = _videoController;
    if (controller == null || _isExiting || _hasNavigated || !mounted) {
      return;
    }
    final value = controller.value;
    if (!value.isInitialized) return;

    if (value.isCompleted) {
      _beginPortalExit();
      return;
    }

    final Duration reported = value.position;
    if (value.isBuffering) {
      _playbackWatch.stop();
    } else if (reported > Duration.zero) {
      if (!_hasRenderedFirstFrame) {
        setState(() => _hasRenderedFirstFrame = true);
      }
      if (reported != _lastReportedPosition) {
        _lastReportedPosition = reported;
        _playbackSeed = reported;
        _lastProgressWall = _wallPlaybackWatch.elapsed;
        _playbackWatch
          ..reset()
          ..start();
      } else if (!_playbackWatch.isRunning) {
        _playbackWatch.start();
      }
    }

    final Duration maxInterpolated =
        reported + const Duration(milliseconds: 55);
    final Duration rawInterpolated = _playbackWatch.isRunning
        ? _playbackSeed + _playbackWatch.elapsed
        : reported;
    final Duration effectivePosition = rawInterpolated > maxInterpolated
        ? maxInterpolated
        : rawInterpolated;

    if (!_preparedDestination &&
        _hasRenderedFirstFrame &&
        effectivePosition >= _destinationMountTime) {
      _dispatchPrepareDestination();
    }

    if (_hasRenderedFirstFrame && effectivePosition >= _portalTriggerTime) {
      _beginPortalExit();
    }
  }

  void _checkPlaybackStall() {
    if (!mounted || _hasNavigated || _isExiting) return;
    final Duration elapsed = _wallPlaybackWatch.elapsed;
    if (!_hasRenderedFirstFrame) {
      if (elapsed >= _firstFrameTimeout) {
        _beginPortalExit();
      }
      return;
    }
    final Duration stalledFor = elapsed - _lastProgressWall;
    if (stalledFor >= _stallTimeout || elapsed >= _maxPlaybackDuration) {
      _beginPortalExit();
    }
  }

  void _handleVideoState() {
    final controller = _videoController;
    if (controller == null || _isExiting || _hasNavigated || !mounted) {
      return;
    }
    final value = controller.value;
    if (!value.isInitialized) return;
    if (value.hasError) {
      setState(() => _videoFailed = true);
      _dispatchPrepareDestination();
      _beginPortalExit();
      return;
    }
    if (value.isCompleted) {
      _beginPortalExit();
    }
  }

  void _handlePortalTick() {
    final double t = _portalController.value;
    widget.onPortalProgress?.call(t);

    if (!_isOverlayHosted && t >= _veilOpaquePoint) {
      _completeNavigation();
      return;
    }

    // Release the video player right once the cream veil covers it so the
    // end-of-stream seek never stalls or flashes during the Home dissolve.
    if (!_videoReleased && t >= _veilOpaquePoint) {
      _videoReleased = true;
      unawaited(_videoController?.pause());
    }
  }

  void _beginPortalExit() {
    if (_isExiting || _hasNavigated || !mounted) return;
    _isExiting = true;
    _playbackTicker?.stop();
    _playbackWatch.stop();
    _wallPlaybackWatch.stop();
    _fallbackController?.stop();
    _stallWatchdog?.cancel();
    _dispatchPrepareDestination();

    final bool reduce = AppMotion.reduceMotion(context);
    if (reduce || _isWidgetTest) {
      _completeNavigation();
      return;
    }

    _portalController.forward(from: 0.0);
  }

  Future<void> _completeNavigation() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _playbackTicker?.stop();
    _playbackWatch.stop();
    _wallPlaybackWatch.stop();
    _fallbackController?.stop();
    _stallWatchdog?.cancel();
    _dispatchPrepareDestination();
    AppBootstrap.startDeferredServices();
    if (!_isWidgetTest) {
      _warmupHomeDestination();
    }

    if (_isOverlayHosted) {
      widget.onPortalComplete?.call();
      return;
    }

    final bool? cached = _onboardingCompleted;
    if (cached != null) {
      GoRouter.maybeOf(context)?.go(cached ? '/home' : '/onboarding');
      return;
    }

    bool completed = false;
    try {
      completed = await ref
          .read(onboardingPreferencesProvider)
          .isOnboardingCompleted();
    } catch (_) {
      completed = false;
    }

    if (!mounted) return;
    GoRouter.maybeOf(context)?.go(completed ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _playbackTicker?.dispose();
    _portalController.dispose();
    _fallbackController?.dispose();
    _stallWatchdog?.cancel();
    _wallPlaybackWatch.stop();
    _videoController?.removeListener(_handleVideoState);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final VideoPlayerController? controller = _videoController;
    final bool showVideo =
        _isVideoReady &&
        !_videoFailed &&
        !_videoReleased &&
        controller != null &&
        controller.value.isInitialized &&
        !reduceMotion;
    final bool showStaticPoster =
        !showVideo &&
        !_videoReleased &&
        (reduceMotion || _videoFailed || _isWidgetTest);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          label: 'Shotti',
          container: true,
          child: AnimatedBuilder(
            animation: _portalController,
            builder: (context, child) {
              final double t = _portalController.value;

              // Phase 2 (`t >= _veilOpaquePoint`): `#FFFBF7` cream veil
              // dissolves smoothly over the pre-mounted destination.
              if (_isOverlayHosted && t >= _veilOpaquePoint) {
                final double dissolveT = Curves.easeInOutCubic.transform(
                  ((t - _veilOpaquePoint) / (1.0 - _veilOpaquePoint)).clamp(
                    0.0,
                    1.0,
                  ),
                );
                return IgnorePointer(
                  child: ColoredBox(
                    color: AppColors.background.withValues(
                      alpha: 1.0 - dissolveT,
                    ),
                  ),
                );
              }

              // Phase 1 (`0.0 -> _veilOpaquePoint`): video finishes its baked
              // `#FFFBF7` outro while a subtle cream match guarantees zero seam.
              final double phaseOneT = (t / _veilOpaquePoint).clamp(0.0, 1.0);
              final double veilAlpha = Curves.easeInOutSine.transform(
                ((phaseOneT - 0.15) / 0.85).clamp(0.0, 1.0),
              );

              return IgnorePointer(
                ignoring: _isExiting,
                child: ColoredBox(
                  color: AppColors.splashVideoBg,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.splashVideoBgTop,
                              AppColors.splashVideoBgMid,
                              AppColors.splashVideoBgBottom,
                            ],
                            stops: [0.0, 0.48, 1.0],
                          ),
                        ),
                      ),
                      child ?? const SizedBox.shrink(),
                      if (veilAlpha > 0.001)
                        ColoredBox(
                          color: AppColors.background.withValues(
                            alpha: veilAlpha,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
            child: showVideo
                ? AnimatedOpacity(
                    opacity: _hasRenderedFirstFrame ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 90),
                    curve: Curves.easeOut,
                    child: ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: controller.value.size.width > 0
                              ? controller.value.size.width
                              : 720,
                          height: controller.value.size.height > 0
                              ? controller.value.size.height
                              : 1600,
                          child: VideoPlayer(controller),
                        ),
                      ),
                    ),
                  )
                : showStaticPoster
                ? Center(
                    child: Image.asset(
                      _posterAsset,
                      fit: BoxFit.contain,
                      semanticLabel: 'Shotti',
                      errorBuilder: (_, _, _) => Text(
                        'shotti',
                        style: textTheme.displayLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
