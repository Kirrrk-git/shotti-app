import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/splash/presentation/widgets/shotti_wordmark.dart';
import 'package:shotti_app/features/splash/presentation/widgets/splash_intro_painter.dart';

/// Pure kinetic-typography splash intro (3.4s):
///
/// Opens cleanly on the blush-white studio canvas with zero pre-splash image,
/// draws `"shotti"` as precision hairline strokes, evolves tracking, weight,
/// and optical `'o'` focus into the signature violet lockup, then reveals the
/// kinetic tagline before entering the app.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _tagline = 'your pose, perfect shot.';

  late final AnimationController _controller;
  SplashIntroGeometry? _cachedGeometry;
  Timer? _reducedMotionTimer;
  bool _hasNavigated = false;
  bool? _onboardingCompleted;
  bool _didPrecache = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );

    _prefetchOnboardingStatus();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateNext();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = AppMotion.reduceMotion(context);
    if (reduceMotion) {
      if (!_controller.isCompleted) {
        _controller.value = 1.0;
      }
      _reducedMotionTimer ??= Timer(
        const Duration(milliseconds: 900),
        _navigateNext,
      );
    } else if (!_controller.isAnimating && !_controller.isCompleted) {
      _controller.forward();
    }

    // Quietly warm mascot SVGs in memory for Home / Onboarding / Camera later
    if (!_didPrecache) {
      _didPrecache = true;
      precacheShottiMascot(context, const [
        ShottiPose.poseFloaty,
        ShottiPose.poseHappyWave,
        ShottiPose.actOpacity,
        ShottiPose.posePeekaboo,
        ShottiPose.actNailedIt,
      ]);
    }
  }

  Future<void> _prefetchOnboardingStatus() async {
    final completed = await ref
        .read(onboardingPreferencesProvider)
        .isOnboardingCompleted();
    if (mounted) {
      _onboardingCompleted = completed;
    }
  }

  Future<void> _navigateNext() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final completed =
        _onboardingCompleted ??
        await ref.read(onboardingPreferencesProvider).isOnboardingCompleted();
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(completed ? '/home' : '/onboarding');
    }
  }

  @override
  void dispose() {
    _reducedMotionTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  SplashIntroGeometry _resolveGeometry(Size size) {
    final cached = _cachedGeometry;
    if (cached != null && cached.stageSize == size) {
      return cached;
    }
    final next = SplashIntroGeometry.forSize(size);
    _cachedGeometry = next;
    return next;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateNext,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stageSize = constraints.biggest;
              final geometry = _resolveGeometry(stageSize);

              return RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final progress = reduceMotion ? 1.0 : _controller.value;

                    final blobDrift = reduceMotion
                        ? 0.0
                        : 12.0 * Curves.easeInOut.transform(progress);

                    final taglineTop =
                        (geometry.wordmarkOrigin.dy - 20.0) +
                        geometry.heroEm * ShottiWordmark.emHeight +
                        24.0;

                    final skipOpacity = reduceMotion
                        ? 1.0
                        : ((progress - 0.35) / 0.25).clamp(0.0, 1.0);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        // Subtle ambient studio glows
                        Positioned(
                          top: -80,
                          right: -70,
                          child: Transform.translate(
                            offset: Offset(-blobDrift, blobDrift * 0.7),
                            child: const _AmbientGlowBlob(
                              size: 290,
                              color: AppColors.lavender200,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -90,
                          left: -80,
                          child: Transform.translate(
                            offset: Offset(blobDrift, -blobDrift * 0.6),
                            child: const _AmbientGlowBlob(
                              size: 300,
                              color: AppColors.roseTint,
                            ),
                          ),
                        ),

                        // Primary kinetic typography canvas
                        Semantics(
                          label: 'Shotti — $_tagline',
                          child: CustomPaint(
                            size: stageSize,
                            painter: SplashIntroPainter(
                              progress: progress,
                              geometry: geometry,
                              reduceMotion: reduceMotion,
                            ),
                          ),
                        ),

                        // Kinetic tracking-compressed editorial tagline reveal
                        Positioned(
                          top: taglineTop,
                          left: AppTheme.space24,
                          right: AppTheme.space24,
                          child: _KineticTaglineReveal(
                            text: _tagline,
                            progress: progress,
                            reduceMotion: reduceMotion,
                          ),
                        ),

                        // Quiet skip affordance
                        Positioned(
                          bottom: AppTheme.space20,
                          left: AppTheme.space24,
                          right: AppTheme.space24,
                          child: Opacity(
                            opacity: skipOpacity,
                            child: const Center(
                              child: Text(
                                'Tap anywhere to skip',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AmbientGlowBlob extends StatelessWidget {
  const _AmbientGlowBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.60),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

class _KineticTaglineReveal extends StatelessWidget {
  const _KineticTaglineReveal({
    required this.text,
    required this.progress,
    required this.reduceMotion,
  });

  final String text;
  final double progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    const baseStyle = TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
      color: AppColors.textSecondary,
    );

    if (reduceMotion || progress >= 0.88) {
      return Text(text, textAlign: TextAlign.center, style: baseStyle);
    }

    if (progress < 0.62) {
      return const SizedBox.shrink();
    }

    // Word-by-word kinetic entrance + smooth letter-spacing compression (3.0 -> 0.3)
    final words = text.split(' ');
    const start = 0.62;
    const wordStagger = 0.042;
    const wordSpan = 0.13;

    final trackingT = AppMotion.easeOutExpo.transform(
      ((progress - 0.62) / 0.24).clamp(0.0, 1.0),
    );
    final activeTracking = lerpDouble(2.6, 0.3, trackingT)!;

    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: lerpDouble(8.0, 4.5, trackingT)!,
          children: List<Widget>.generate(words.length, (i) {
            final t = AppMotion.easeOutExpo.transform(
              ((progress - (start + i * wordStagger)) / wordSpan).clamp(
                0.0,
                1.0,
              ),
            );
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 10.0 * (1.0 - t)),
                child: Text(
                  words[i],
                  style: baseStyle.copyWith(letterSpacing: activeTracking),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
