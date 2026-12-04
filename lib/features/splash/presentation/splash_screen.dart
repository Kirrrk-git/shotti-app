import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:video_player/video_player.dart';

/// Video-backed brand launch screen playing `assets/media/shotti_splash.mp4`.
///
/// Falls back gracefully to the matching static poster frame in reduced-motion
/// mode, widget tests, or platforms without native video playback support, and
/// transitions automatically once the video completes or when tapped to skip.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _videoAsset = 'assets/media/shotti_splash.mp4';
  static const String _posterAsset = 'assets/media/shotti_splash_poster.png';
  static const Duration _fallbackDuration = Duration(milliseconds: 2400);
  static const Duration _reducedHold = Duration(milliseconds: 650);
  static const Duration _safetyTimeout = Duration(milliseconds: 4500);

  VideoPlayerController? _videoController;
  AnimationController? _fallbackController;
  Timer? _safetyTimer;
  bool? _onboardingCompleted;
  bool _isVideoReady = false;
  bool _hasNavigated = false;
  bool _isSkipping = false;
  bool _startedPlayback = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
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
    try {
      final completed = await ref
          .read(onboardingPreferencesProvider)
          .isOnboardingCompleted();
      if (mounted) {
        _onboardingCompleted = completed;
      }
    } catch (_) {
      if (mounted) {
        _onboardingCompleted = false;
      }
    }
  }

  Future<void> _startSplashSequence() async {
    final bool reduce = AppMotion.reduceMotion(context);
    if (reduce) {
      _scheduleFallback(_reducedHold);
      return;
    }

    if (_isWidgetTest) {
      _scheduleFallback(_fallbackDuration);
      return;
    }

    _safetyTimer = Timer(_safetyTimeout, _navigateNext);

    try {
      final controller = VideoPlayerController.asset(_videoAsset);
      _videoController = controller;
      await controller.initialize();
      if (!mounted || _hasNavigated) {
        return;
      }
      await controller.setLooping(false);
      await controller.setVolume(0.7);
      controller.addListener(_handleVideoProgress);
      setState(() => _isVideoReady = true);
      await controller.play();
    } catch (e) {
      AppLogger.w(
        'Splash video playback unavailable, using poster fallback: $e',
        component: 'SplashScreen',
      );
      if (mounted && !_hasNavigated) {
        _scheduleFallback(const Duration(milliseconds: 1400));
      }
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
        _navigateNext();
      }
    });
    anim.forward();
  }

  void _handleVideoProgress() {
    final controller = _videoController;
    if (controller == null || _hasNavigated || !mounted) return;
    final value = controller.value;
    if (!value.isInitialized) return;
    if (value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 60)) {
      _navigateNext();
    }
  }

  Future<void> _navigateNext() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _fallbackController?.stop();
    _safetyTimer?.cancel();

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

  void _handleTapSkip() {
    if (_hasNavigated) return;
    HapticFeedback.selectionClick();
    setState(() => _isSkipping = true);
    _videoController?.pause();
    _navigateNext();
  }

  @override
  void dispose() {
    _fallbackController?.dispose();
    _safetyTimer?.cancel();
    _videoController?.removeListener(_handleVideoProgress);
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
        controller != null &&
        controller.value.isInitialized &&
        !reduceMotion;

    return Scaffold(
      backgroundColor: AppColors.splashVideoBg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTapSkip,
        child: Semantics(
          button: true,
          label: 'Shotti intro animation. Tap anywhere to skip.',
          child: SafeArea(
            child: AnimatedScale(
              scale: _isSkipping && !reduceMotion ? 0.985 : 1.0,
              duration: AppMotion.press,
              curve: AppMotion.easeOutExpo,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: showVideo
                        ? AspectRatio(
                            aspectRatio: controller.value.aspectRatio > 0
                                ? controller.value.aspectRatio
                                : 9 / 16,
                            child: VideoPlayer(controller),
                          )
                        : Image.asset(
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
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.studioBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            'Tap anywhere to skip',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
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
