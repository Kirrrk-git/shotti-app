import 'dart:async';
import 'dart:math' as math;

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
import 'package:shotti_app/features/studio/presentation/studio_preferences.dart';
import 'package:video_player/video_player.dart';

/// Measured normalized inner oval of the `'o'` aperture in `shotti_splash_v2.mp4`
/// (`720x1600`, 48 fps) at a given playback timestamp in milliseconds.
class _OApertureKeyframe {
  const _OApertureKeyframe(this.ms, this.cx, this.cy, this.rx, this.ry);

  final double ms;

  /// Normalized center X/Y of the `'o'` cavity within rendered video bounds.
  final double cx;
  final double cy;

  /// Horizontal inner radius as a fraction of rendered video width.
  final double rx;

  /// Vertical inner radius as a fraction of rendered video height.
  final double ry;
}

/// Immutable per-frame iris state driven at display refresh rate without
/// rebuilding [SplashScreen] or [VideoPlayer].
class _IrisFrame {
  const _IrisFrame({
    required this.active,
    required this.cx,
    required this.cy,
    required this.rx,
    required this.ry,
    required this.videoWidth,
    required this.videoHeight,
  });

  static const _IrisFrame inactive = _IrisFrame(
    active: false,
    cx: 0.5153,
    cy: 0.5125,
    rx: 0.0,
    ry: 0.0,
    videoWidth: 720.0,
    videoHeight: 1600.0,
  );

  final bool active;
  final double cx;
  final double cy;
  final double rx;
  final double ry;
  final double videoWidth;
  final double videoHeight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _IrisFrame &&
          active == other.active &&
          cx == other.cx &&
          cy == other.cy &&
          rx == other.rx &&
          ry == other.ry &&
          videoWidth == other.videoWidth &&
          videoHeight == other.videoHeight;

  @override
  int get hashCode =>
      Object.hash(active, cx, cy, rx, ry, videoWidth, videoHeight);
}

/// Full-bleed video-backed brand launch screen playing `assets/media/shotti_splash_v2.mp4`.
///
/// Mounts the destination behind the opaque cream backdrop in parallel with
/// native video decoder initialization BEFORE playback starts, so zero widget
/// builds or layout stalls ever interrupt the intro, middle, or outro. As `'o'`
/// zooms toward the camera (`2.35s–3.12s`), a display-rate [Ticker] dynamically
/// tracks the exact oval silhouette of `'o'` so the live destination emerges
/// seamlessly inside the letter.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.onPrepareDestination,
    this.onPortalProgress,
    this.onPortalComplete,
  });

  /// Called once the destination route (`/home` or `/onboarding`) is resolved
  /// so it builds behind the splash before video playback starts.
  final ValueChanged<String>? onPrepareDestination;

  /// Emits normalized portal reveal progress (`0.0 -> 1.0`) while `'o'` expands
  /// across the viewport (`2.35s -> 3.12s`).
  final ValueChanged<double>? onPortalProgress;

  /// Called once `'o'` clears the viewport so the splash overlay unmounts.
  final VoidCallback? onPortalComplete;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  static const String _posterAsset = 'assets/media/shotti_splash_poster.png';
  static const Duration _fallbackDuration = Duration(milliseconds: 2400);
  static const Duration _reducedHold = Duration(milliseconds: 650);
  static const Duration _returningHold = Duration(milliseconds: 280);
  static const Duration _videoInitTimeout = Duration(milliseconds: 4500);
  static const Duration _destinationWarmTimeout = Duration(milliseconds: 400);
  static const Duration _firstFrameTimeout = Duration(milliseconds: 3500);
  static const Duration _stallTimeout = Duration(milliseconds: 2500);
  static const Duration _maxPlaybackDuration = Duration(milliseconds: 6500);
  static const Duration _fallbackRevealDuration = Duration(milliseconds: 420);

  /// Playback window (`ms`) during which `'o'` zooms continuously from its
  /// initial letter cavity (`~0.041w`) past all four viewport corners (`3165 ms`).
  static const double _irisStartMs = 2250.0;
  static const double _irisEndMs = 3165.0;

  /// Compensates for a single Android SurfaceTexture composition frame so the
  /// dynamic oval cutout stays locked flush inside the crimson `'o'` stroke.
  static const double _pipelineLatencyCompensationMs = 10.0;

  /// Frame-accurate `(ms, cx, cy, rx/videoW, ry/videoH)` measurements of the
  /// `'o'` inner aperture in the `48 fps` `shotti_splash_v2.mp4`, tucked
  /// slightly inside the crimson stroke (`+0.005w`) to eliminate cream halos.
  static const List<_OApertureKeyframe> _oKeyframes = [
    _OApertureKeyframe(2250.0, 0.5153, 0.5125, 0.045, 0.023),
    _OApertureKeyframe(2292.0, 0.5153, 0.5125, 0.048, 0.025),
    _OApertureKeyframe(2333.0, 0.5153, 0.5125, 0.051, 0.026),
    _OApertureKeyframe(2375.0, 0.5153, 0.5131, 0.055, 0.028),
    _OApertureKeyframe(2417.0, 0.5153, 0.5131, 0.060, 0.031),
    _OApertureKeyframe(2458.0, 0.5153, 0.5131, 0.067, 0.035),
    _OApertureKeyframe(2500.0, 0.5167, 0.5138, 0.078, 0.040),
    _OApertureKeyframe(2542.0, 0.5167, 0.5150, 0.090, 0.047),
    _OApertureKeyframe(2583.0, 0.5167, 0.5156, 0.105, 0.055),
    _OApertureKeyframe(2625.0, 0.5167, 0.5169, 0.126, 0.065),
    _OApertureKeyframe(2667.0, 0.5181, 0.5181, 0.152, 0.079),
    _OApertureKeyframe(2708.0, 0.5181, 0.5200, 0.184, 0.096),
    _OApertureKeyframe(2750.0, 0.5181, 0.5219, 0.222, 0.115),
    _OApertureKeyframe(2792.0, 0.5181, 0.5244, 0.265, 0.137),
    _OApertureKeyframe(2833.0, 0.5194, 0.5269, 0.316, 0.163),
    _OApertureKeyframe(2875.0, 0.5194, 0.5269, 0.376, 0.194),
    _OApertureKeyframe(2917.0, 0.5194, 0.5269, 0.448, 0.231),
    _OApertureKeyframe(2958.0, 0.5194, 0.5269, 0.532, 0.274),
    _OApertureKeyframe(3000.0, 0.5194, 0.5269, 0.633, 0.326),
    _OApertureKeyframe(3042.0, 0.5194, 0.5269, 0.753, 0.388),
    _OApertureKeyframe(3083.0, 0.5194, 0.5269, 0.900, 0.464),
    _OApertureKeyframe(3125.0, 0.5194, 0.5269, 1.080, 0.556),
    _OApertureKeyframe(3165.0, 0.5194, 0.5269, 1.420, 0.750),
  ];

  static const List<String> _homeWarmupAssets = [
    'assets/recreation_pairs/recreated_floral_portrait.jpg',
    'assets/demo_gallery/demo_floral_portrait.jpg',
    'assets/demo_gallery/demo_headphones_portrait.jpg',
    'assets/demo_gallery/demo_twilight_silhouette.jpg',
    'assets/demo_gallery/demo_neon_street.jpg',
    'assets/sample_references/sample_portrait.jpg',
  ];

  final ValueNotifier<_IrisFrame> _irisFrame = ValueNotifier<_IrisFrame>(
    _IrisFrame.inactive,
  );
  final Completer<void> _destinationReadyCompleter = Completer<void>();

  VideoPlayerController? _videoController;
  Ticker? _syncTicker;
  final Stopwatch _wallPlaybackWatch = Stopwatch();
  final Stopwatch _sinceReportWatch = Stopwatch();
  Duration _lastReportedPosition = Duration.zero;
  Duration _lastProgressWall = Duration.zero;
  double _smoothedPosMs = 0.0;
  bool _hasRenderedFirstFrame = false;

  late final AnimationController _fallbackRevealController;
  AnimationController? _fallbackController;
  Timer? _stallWatchdog;
  double _fallbackRevealStartMs = _irisStartMs;

  bool? _onboardingCompleted;
  bool _launchDirectlyToCamera = false;
  bool _preparedDestination = false;
  bool _isVideoReady = false;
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
    _fallbackRevealController =
        AnimationController(vsync: this, duration: _fallbackRevealDuration)
          ..addListener(_handleFallbackRevealTick)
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
    bool launchToCamera = false;
    try {
      final preloaded = AppBootstrap.peekOnboardingCompleted();
      final onboardingFuture =
          preloaded ??
          ref.read(onboardingPreferencesProvider).isOnboardingCompleted();
      final launchFuture = ref
          .read(studioPreferencesProvider)
          .getLaunchDirectlyToCamera();
      final results = await Future.wait<bool>([onboardingFuture, launchFuture]);
      completed = results[0];
      launchToCamera = results[1];
    } catch (_) {
      completed = false;
      launchToCamera = false;
    }

    if (!mounted) return;
    _onboardingCompleted = completed;
    _launchDirectlyToCamera = launchToCamera;

    // Mount the destination immediately behind the opaque cream splash while
    // native ExoPlayer initializes on a separate thread. Because TickerMode is
    // disabled until the iris opens, zero background animations tick during
    // video playback and zero route-build stalls can occur mid-video.
    if (widget.onPrepareDestination != null) {
      _dispatchPrepareDestination();
    }
    if (!_destinationReadyCompleter.isCompleted) {
      _destinationReadyCompleter.complete();
    }
  }

  String _resolvedDestination(bool completed, bool launchToCamera) {
    if (!completed) return '/onboarding';
    return launchToCamera ? '/capture' : '/studio';
  }

  void _dispatchPrepareDestination() {
    if (_preparedDestination || !mounted) return;
    final bool? completed = _onboardingCompleted;
    if (completed == null) return;
    _preparedDestination = true;
    widget.onPrepareDestination?.call(
      _resolvedDestination(completed, _launchDirectlyToCamera),
    );
  }

  Future<void> _waitNextFrame() {
    final completer = Completer<void>();
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    // Explicitly schedule a frame because addPostFrameCallback alone does not
    // request one, which would otherwise stall when no ticker is active yet.
    binding.scheduleFrame();
    return completer.future.timeout(
      const Duration(milliseconds: 120),
      onTimeout: () {},
    );
  }

  Future<void> _startSplashSequence() async {
    // Wait briefly for persisted onboarding status so returning launches can
    // skip the 3.2s video and land in <400ms.
    if (_onboardingCompleted == null) {
      await _destinationReadyCompleter.future.timeout(
        _destinationWarmTimeout,
        onTimeout: () {},
      );
      if (!mounted || _hasNavigated) return;
    }

    if (_onboardingCompleted == true) {
      _videoFailed = true;
      AppBootstrap.startDeferredServices();
      _dispatchPrepareDestination();
      _scheduleFallback(_returningHold);
      return;
    }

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

      // Wait for BOTH native codec initialization AND destination pre-mount in
      // parallel before starting frame 0 so nothing builds while video plays.
      await Future.wait<void>([
        acquired.initFuture.timeout(_videoInitTimeout),
        _destinationReadyCompleter.future.timeout(
          _destinationWarmTimeout,
          onTimeout: () {},
        ),
      ]);
      if (!mounted || _hasNavigated) {
        return;
      }

      controller.addListener(_handleVideoState);
      setState(() => _isVideoReady = true);

      // Let the VideoPlayer TextureLayer attach and the pre-mounted destination
      // finish its initial layout pass before calling play().
      await _waitNextFrame();
      if (!mounted || _hasNavigated) return;

      await _startAttachedPlayback(controller);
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

  Future<void> _startAttachedPlayback(VideoPlayerController controller) async {
    if (!mounted || _hasNavigated || _isExiting) return;
    try {
      await controller.play();
      if (!mounted || _hasNavigated || _isExiting) return;

      _lastReportedPosition = controller.value.position;
      _hasRenderedFirstFrame = _lastReportedPosition > Duration.zero;
      _smoothedPosMs = _lastReportedPosition.inMilliseconds.toDouble();
      _lastProgressWall = Duration.zero;
      _sinceReportWatch
        ..reset()
        ..start();
      _wallPlaybackWatch
        ..reset()
        ..start();

      _syncTicker?.dispose();
      _syncTicker = createTicker(_onSyncTick)..start();

      _stallWatchdog?.cancel();
      _stallWatchdog = Timer.periodic(
        const Duration(milliseconds: 300),
        (_) => _checkPlaybackStall(),
      );
    } catch (e) {
      AppLogger.w(
        'Splash video start interrupted, falling back to reveal: $e',
        component: 'SplashScreen',
      );
      _beginFallbackReveal();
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
        _beginFallbackReveal();
      }
    });
    anim.forward();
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
      _beginFallbackReveal();
      return;
    }

    final Duration reported = value.position;
    if (reported > Duration.zero && !_hasRenderedFirstFrame) {
      _hasRenderedFirstFrame = true;
    }
    if (reported != _lastReportedPosition) {
      _lastReportedPosition = reported;
      _lastProgressWall = _wallPlaybackWatch.elapsed;
      _sinceReportWatch
        ..reset()
        ..start();
    }

    if (value.isCompleted) {
      _beginFallbackReveal();
    }
  }

  void _onSyncTick(Duration _) {
    final controller = _videoController;
    if (controller == null || _isExiting || _hasNavigated || !mounted) {
      return;
    }
    final value = controller.value;
    if (!value.isInitialized || value.isBuffering || !_hasRenderedFirstFrame) {
      return;
    }

    // Smooth monotonic estimate between video_player's 100ms position polls.
    final double extrapolatedMs =
        _lastReportedPosition.inMilliseconds.toDouble() +
        _sinceReportWatch.elapsedMilliseconds.clamp(0, 140).toDouble();
    final double targetMs = math.max(
      0.0,
      extrapolatedMs - _pipelineLatencyCompensationMs,
    );
    if (_smoothedPosMs <= 0.0) {
      _smoothedPosMs = targetMs;
    } else {
      final double blended =
          _smoothedPosMs + (targetMs - _smoothedPosMs) * 0.65;
      _smoothedPosMs = math.max(_smoothedPosMs, blended);
    }

    if (_smoothedPosMs < _irisStartMs) {
      return;
    }

    _updateIrisAtMs(_smoothedPosMs);

    if (_smoothedPosMs >= _irisEndMs) {
      _completeNavigation();
    }
  }

  void _updateIrisAtMs(double posMs) {
    final double clampedMs = posMs.clamp(_irisStartMs, _irisEndMs);
    final double progress =
        ((clampedMs - _irisStartMs) / (_irisEndMs - _irisStartMs)).clamp(
          0.0,
          1.0,
        );
    final ({double cx, double cy, double rx, double ry}) aperture =
        _sampleOAperture(clampedMs);
    final Size videoSize = _videoController?.value.size ?? Size.zero;
    final double vw = videoSize.width > 0 ? videoSize.width : 720.0;
    final double vh = videoSize.height > 0 ? videoSize.height : 1600.0;

    _irisFrame.value = _IrisFrame(
      active: true,
      cx: aperture.cx,
      cy: aperture.cy,
      rx: aperture.rx,
      ry: aperture.ry,
      videoWidth: vw,
      videoHeight: vh,
    );
    widget.onPortalProgress?.call(progress);
  }

  ({double cx, double cy, double rx, double ry}) _sampleOAperture(double ms) {
    if (ms <= _oKeyframes.first.ms) {
      final k = _oKeyframes.first;
      return (cx: k.cx, cy: k.cy, rx: k.rx, ry: k.ry);
    }
    if (ms >= _oKeyframes.last.ms) {
      final k = _oKeyframes.last;
      return (cx: k.cx, cy: k.cy, rx: k.rx, ry: k.ry);
    }
    for (int i = 0; i < _oKeyframes.length - 1; i++) {
      final _OApertureKeyframe a = _oKeyframes[i];
      final _OApertureKeyframe b = _oKeyframes[i + 1];
      if (ms >= a.ms && ms <= b.ms) {
        final double t = (ms - a.ms) / (b.ms - a.ms);
        return (
          cx: a.cx + (b.cx - a.cx) * t,
          cy: a.cy + (b.cy - a.cy) * t,
          rx: a.rx + (b.rx - a.rx) * t,
          ry: a.ry + (b.ry - a.ry) * t,
        );
      }
    }
    final k = _oKeyframes.last;
    return (cx: k.cx, cy: k.cy, rx: k.rx, ry: k.ry);
  }

  void _checkPlaybackStall() {
    if (!mounted || _hasNavigated || _isExiting) return;
    final Duration elapsed = _wallPlaybackWatch.elapsed;
    if (!_hasRenderedFirstFrame) {
      if (elapsed >= _firstFrameTimeout) {
        _beginFallbackReveal();
      }
      return;
    }
    final Duration stalledFor = elapsed - _lastProgressWall;
    if (stalledFor >= _stallTimeout || elapsed >= _maxPlaybackDuration) {
      _beginFallbackReveal();
    }
  }

  void _handleFallbackRevealTick() {
    if (_hasNavigated || !mounted) return;
    final double eased = Curves.easeInOutCubic.transform(
      _fallbackRevealController.value.clamp(0.0, 1.0),
    );
    final double posMs =
        _fallbackRevealStartMs + (_irisEndMs - _fallbackRevealStartMs) * eased;
    _updateIrisAtMs(posMs);
  }

  void _beginFallbackReveal() {
    if (_isExiting || _hasNavigated || !mounted) return;
    _isExiting = true;
    _syncTicker?.stop();
    _wallPlaybackWatch.stop();
    _sinceReportWatch.stop();
    _fallbackController?.stop();
    _stallWatchdog?.cancel();
    _videoController?.removeListener(_handleVideoState);
    _dispatchPrepareDestination();

    final bool reduce = AppMotion.reduceMotion(context);
    if (reduce || _isWidgetTest || !_isOverlayHosted) {
      _completeNavigation();
      return;
    }

    if (_smoothedPosMs >= _irisEndMs) {
      _completeNavigation();
      return;
    }

    _fallbackRevealStartMs = math.max(_irisStartMs, _smoothedPosMs);
    final double remainingRatio =
        ((_irisEndMs - _fallbackRevealStartMs) / (_irisEndMs - _irisStartMs))
            .clamp(0.25, 1.0);
    _fallbackRevealController.duration = Duration(
      milliseconds: (_fallbackRevealDuration.inMilliseconds * remainingRatio)
          .round(),
    );
    _fallbackRevealController.forward(from: 0.0);
  }

  Future<void> _completeNavigation() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _isExiting = true;
    _syncTicker?.stop();
    _wallPlaybackWatch.stop();
    _sinceReportWatch.stop();
    _fallbackController?.stop();
    _stallWatchdog?.cancel();
    _dispatchPrepareDestination();
    unawaited(_videoController?.pause());

    AppBootstrap.startDeferredServices();
    if (!_isWidgetTest) {
      _warmupHomeDestination();
    }

    if (_isOverlayHosted) {
      widget.onPortalProgress?.call(1.0);
      widget.onPortalComplete?.call();
      return;
    }

    final bool? cached = _onboardingCompleted;
    if (cached != null) {
      GoRouter.maybeOf(context)
          ?.go(_resolvedDestination(cached, _launchDirectlyToCamera));
      return;
    }

    bool completed = false;
    bool launchToCamera = false;
    try {
      final results = await Future.wait<bool>([
        ref.read(onboardingPreferencesProvider).isOnboardingCompleted(),
        ref.read(studioPreferencesProvider).getLaunchDirectlyToCamera(),
      ]);
      completed = results[0];
      launchToCamera = results[1];
    } catch (_) {
      completed = false;
      launchToCamera = false;
    }

    if (!mounted) return;
    GoRouter.maybeOf(context)
        ?.go(_resolvedDestination(completed, launchToCamera));
  }

  @override
  void dispose() {
    _syncTicker?.dispose();
    _irisFrame.dispose();
    _fallbackRevealController.dispose();
    _fallbackController?.dispose();
    _stallWatchdog?.cancel();
    _wallPlaybackWatch.stop();
    _sinceReportWatch.stop();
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
        controller != null &&
        controller.value.isInitialized &&
        !reduceMotion;
    final bool showStaticPoster =
        !showVideo && (reduceMotion || _videoFailed || _isWidgetTest);

    final Widget videoLayer = ColoredBox(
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
          if (showVideo)
            ClipRect(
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
            )
          else if (showStaticPoster)
            Center(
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
            ),
        ],
      ),
    );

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
          child: GestureDetector(
            key: const Key('splash_tap_to_skip'),
            behavior: HitTestBehavior.opaque,
            onTap: _beginFallbackReveal,
            child: IgnorePointer(
              ignoring: _isExiting,
              child: ValueListenableBuilder<_IrisFrame>(
                valueListenable: _irisFrame,
                builder: (context, frame, child) {
                  // Keep ClipPath permanently mounted from frame 0 so VideoPlayer
                  // never detaches/remounts when the `'o'` opening begins at
                  // 2.35s and the even-odd stencil shader warms up before play().
                  return ClipPath(
                    clipper: _DynamicOClipper(frame: frame),
                    child: child,
                  );
                },
                child: videoLayer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hardware even-odd oval clipper mapped through the exact [BoxFit.cover]
/// transform of `shotti_splash_v2.mp4` so the cutout matches the growing `'o'`
/// silhouette dynamically on any device aspect ratio.
class _DynamicOClipper extends CustomClipper<Path> {
  const _DynamicOClipper({required this.frame});

  final _IrisFrame frame;

  @override
  Path getClip(Size size) {
    final double scale = math.max(
      size.width / frame.videoWidth,
      size.height / frame.videoHeight,
    );
    final double drawnW = frame.videoWidth * scale;
    final double drawnH = frame.videoHeight * scale;
    final double offsetX = (size.width - drawnW) * 0.5;
    final double offsetY = (size.height - drawnH) * 0.5;

    final Offset center = Offset(
      offsetX + drawnW * frame.cx,
      offsetY + drawnH * frame.cy,
    );

    if (!frame.active) {
      // Keep a 1px invisible even-odd cutout in the top-left cream corner
      // before playback starts so Impeller/Skia compiles the stencil shader
      // and uploads the destination RepaintBoundary before frame 0.
      return Path()
        ..addRect(Offset.zero & size)
        ..addOval(
          Rect.fromCenter(
            center: const Offset(1.0, 1.0),
            width: 1.0,
            height: 1.0,
          ),
        )
        ..fillType = PathFillType.evenOdd;
    }

    final double rxPx = drawnW * frame.rx;
    final double ryPx = drawnH * frame.ry;

    return Path()
      ..addRect(Offset.zero & size)
      ..addOval(
        Rect.fromCenter(center: center, width: rxPx * 2.0, height: ryPx * 2.0),
      )
      ..fillType = PathFillType.evenOdd;
  }

  @override
  bool shouldReclip(covariant _DynamicOClipper oldClipper) =>
      oldClipper.frame != frame;
}
