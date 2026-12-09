import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Popping coral-pink accents aligned with `shotti_app_icon.png` paired with
/// soft curved surfaces and warm porcelain canvas tones.
const Color kOnboardingPopPink = Color(0xFFDD1666);
const Color kOnboardingPopPinkLight = Color(0xFFF63B86);
const Color kOnboardingSoftSurface = Color(0xFFF7EAF0);
const Color kOnboardingCanvas = Color(0xFFFFFBF7);
const Color kOnboardingInk = Color(0xFF2D1D24);
const Color kOnboardingMutedInk = Color(0xFF6B5861);

double readPageProgress(PageController controller, int fallbackPage) {
  if (!controller.hasClients) return fallbackPage.toDouble();
  try {
    return (controller.page ?? fallbackPage.toDouble()).clamp(0.0, 3.0);
  } catch (_) {
    return fallbackPage.toDouble();
  }
}

/// Seamless ambient pastel wash fading cleanly across pages (`0.0 -> 3.0`).
class OnboardingPastelAtmosphere extends StatelessWidget {
  const OnboardingPastelAtmosphere({
    super.key,
    required this.pageController,
    required this.currentPage,
    required this.ambientAnimation,
  });

  final PageController pageController;
  final int currentPage;
  final Animation<double> ambientAnimation;

  static const List<Color> _topWashes = [
    Color(0xFFFFD8EA),
    Color(0xFFFFE4D1),
    Color(0xFFECE1FF),
    Color(0xFFDDF5EE),
  ];

  static const List<Color> _lowerWashes = [
    Color(0xFFFFE9F3),
    Color(0xFFFFEFE4),
    Color(0xFFFFE4F0),
    Color(0xFFFFEAD6),
  ];

  Color _sample(List<Color> colors, double progress) {
    final double clamped = progress.clamp(0.0, (colors.length - 1).toDouble());
    final int idx = clamped.floor();
    final int next = (idx + 1).clamp(0, colors.length - 1);
    return Color.lerp(colors[idx], colors[next], clamped - idx) ?? colors[idx];
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);

    return ColoredBox(
      color: kOnboardingCanvas,
      child: AnimatedBuilder(
        animation: Listenable.merge([pageController, ambientAnimation]),
        builder: (context, _) {
          final double progress = readPageProgress(pageController, currentPage);
          final double phase = reduce
              ? 0.0
              : ambientAnimation.value * math.pi * 2;
          final double dx = math.sin(phase) * 0.06;
          final double dy = math.cos(phase) * 0.05;

          final Color topColor = _sample(_topWashes, progress);
          final Color lowerColor = _sample(_lowerWashes, progress);

          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-0.65 + dx, -0.80 + dy),
                      radius: 1.05,
                      colors: [
                        topColor.withValues(alpha: 0.70),
                        topColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.75 - dx, 0.70 - dy),
                      radius: 0.95,
                      colors: [
                        lowerColor.withValues(alpha: 0.48),
                        lowerColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Top navigation chrome:
/// - Left (`Page > 0`): Minimal circular borderless Back button fading smoothly in.
/// - Right: Crisp `Skip` link (`Pages 0–2`) fading seamlessly into `Sign in` (`Page 3`).
class OnboardingTopChrome extends StatelessWidget {
  const OnboardingTopChrome({
    super.key,
    required this.pageController,
    required this.currentPage,
    required this.totalSteps,
    required this.onBack,
    required this.onSkip,
    required this.onSignIn,
    this.isBusy = false,
  });

  final PageController pageController;
  final int currentPage;
  final int totalSteps;
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onSignIn;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: AnimatedBuilder(
        animation: pageController,
        builder: (context, _) {
          final double progress = readPageProgress(pageController, currentPage);
          final double backReveal = progress.clamp(0.0, 1.0);
          final double lastPageT = (progress - (totalSteps - 2.0)).clamp(
            0.0,
            1.0,
          );
          final double skipOpacity = (1.0 - lastPageT * 1.8).clamp(0.0, 1.0);
          final double signInOpacity = ((lastPageT - 0.35) / 0.65).clamp(
            0.0,
            1.0,
          );

          final bool backInteractive = backReveal > 0.35 && !isBusy;
          final bool skipInteractive = skipOpacity > 0.35 && !isBusy;
          final bool signInInteractive = signInOpacity > 0.35 && !isBusy;

          return Row(
            children: [
              IgnorePointer(
                ignoring: !backInteractive,
                child: Opacity(
                  opacity: backReveal,
                  child: Transform.translate(
                    offset: Offset((1.0 - backReveal) * -10.0, 0),
                    child: Transform.scale(
                      scale: 0.84 + 0.16 * backReveal,
                      child: Semantics(
                        button: true,
                        enabled: backInteractive,
                        hidden: !backInteractive,
                        label: 'Back',
                        onTap: backInteractive ? onBack : null,
                        child: ExcludeSemantics(
                          child: _MinimalBackCircle(
                            key: const Key('onboarding_back_button'),
                            onTap: onBack,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Stack(
                alignment: Alignment.centerRight,
                children: [
                  IgnorePointer(
                    ignoring: !skipInteractive,
                    child: Opacity(
                      opacity: skipOpacity,
                      child: Transform.translate(
                        offset: Offset((1.0 - skipOpacity) * 6.0, 0),
                        child: ExcludeSemantics(
                          excluding: !skipInteractive,
                          child: TextButton(
                            key: const Key('onboarding_skip_link'),
                            onPressed: skipInteractive ? onSkip : null,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                AppTheme.minTouchTarget,
                                AppTheme.minTouchTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              foregroundColor: kOnboardingMutedInk,
                              textStyle: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontFamily: 'Nunito',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            child: const Text('Skip'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: !signInInteractive,
                    child: Opacity(
                      opacity: signInOpacity,
                      child: Transform.translate(
                        offset: Offset((1.0 - signInOpacity) * -6.0, 0),
                        child: ExcludeSemantics(
                          excluding: !signInInteractive,
                          child: TextButton(
                            key: const Key('onboarding_sign_in_link'),
                            onPressed: signInInteractive ? onSignIn : null,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                AppTheme.minTouchTarget,
                                AppTheme.minTouchTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              foregroundColor: kOnboardingPopPink,
                              textStyle: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontFamily: 'Nunito',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            child: const Text('Sign in'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MinimalBackCircle extends StatefulWidget {
  const _MinimalBackCircle({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<_MinimalBackCircle> createState() => _MinimalBackCircleState();
}

class _MinimalBackCircleState extends State<_MinimalBackCircle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: SizedBox(
        width: AppTheme.minTouchTarget,
        height: AppTheme.minTouchTarget,
        child: Center(
          child: AnimatedScale(
            scale: (_pressed && !reduce) ? 0.90 : 1.0,
            duration: AppMotion.resolveDuration(context, AppMotion.press),
            curve: AppMotion.easeOutExpo,
            child: AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _pressed ? kOnboardingSoftSurface : Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.clayBerryInk.withValues(alpha: 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: kOnboardingInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Morphing bottom action dock:
/// - Pages `0–2`: Expanding pill breadcrumbs on left + `54x54` circular `->` CTA.
/// - Page `3`: Circular CTA expands smoothly horizontally into `Start Shooting ->`
///   and reveals a clean tonal `Explore Home` secondary button directly beneath.
class OnboardingBottomMorphBar extends StatefulWidget {
  const OnboardingBottomMorphBar({
    super.key,
    required this.pageController,
    required this.currentPage,
    required this.totalSteps,
    required this.onSelectPage,
    required this.onNext,
    required this.onStartShooting,
    required this.onExploreHome,
    this.isBusy = false,
  });

  final PageController pageController;
  final int currentPage;
  final int totalSteps;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onNext;
  final VoidCallback onStartShooting;
  final VoidCallback onExploreHome;
  final bool isBusy;

  @override
  State<OnboardingBottomMorphBar> createState() =>
      _OnboardingBottomMorphBarState();
}

class _OnboardingBottomMorphBarState extends State<OnboardingBottomMorphBar> {
  bool _primaryPressed = false;
  bool _secondaryPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxW = constraints.maxWidth;

        return AnimatedBuilder(
          animation: widget.pageController,
          builder: (context, _) {
            final double progress = readPageProgress(
              widget.pageController,
              widget.currentPage,
            );
            final double expandRaw =
                ((progress - (widget.totalSteps - 1.85)) / 0.85).clamp(
                  0.0,
                  1.0,
                );
            final double expandT = Curves.easeInOutCubic.transform(expandRaw);

            final double buttonWidth = lerpDouble(54.0, maxW, expandT)!;
            final double dotsOpacity = (1.0 - expandRaw * 1.8).clamp(0.0, 1.0);
            final double labelOpacity = ((expandRaw - 0.35) / 0.65).clamp(
              0.0,
              1.0,
            );
            final double secondaryFactor = Curves.easeOutCubic.transform(
              ((expandRaw - 0.20) / 0.80).clamp(0.0, 1.0),
            );
            final bool isFinal = widget.currentPage >= widget.totalSteps - 1;
            final bool enabled = !widget.isBusy;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 60,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IgnorePointer(
                          ignoring: dotsOpacity < 0.25,
                          child: Opacity(
                            opacity: dotsOpacity,
                            child: Transform.translate(
                              offset: Offset(-12.0 * expandT, 0),
                              child: OnboardingBreadcrumbDots(
                                progress: progress,
                                totalSteps: widget.totalSteps,
                                onSelectPage: widget.onSelectPage,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Semantics(
                          button: true,
                          enabled: enabled,
                          label: isFinal ? 'Start Shooting' : 'Next',
                          onTap: enabled
                              ? (isFinal
                                    ? widget.onStartShooting
                                    : widget.onNext)
                              : null,
                          child: ExcludeSemantics(
                            child: GestureDetector(
                              key: const Key('onboarding_primary_cta'),
                              behavior: HitTestBehavior.opaque,
                              onTapDown: enabled
                                  ? (_) =>
                                        setState(() => _primaryPressed = true)
                                  : null,
                              onTapUp: enabled
                                  ? (_) =>
                                        setState(() => _primaryPressed = false)
                                  : null,
                              onTapCancel: enabled
                                  ? () =>
                                        setState(() => _primaryPressed = false)
                                  : null,
                              onTap: enabled
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      if (isFinal) {
                                        widget.onStartShooting();
                                      } else {
                                        widget.onNext();
                                      }
                                    }
                                  : null,
                              child: AnimatedScale(
                                scale: (_primaryPressed && enabled && !reduce)
                                    ? 0.96
                                    : 1.0,
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.press,
                                ),
                                curve: AppMotion.easeOutExpo,
                                child: Container(
                                  width: buttonWidth,
                                  height: 54,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: lerpDouble(0, 22, expandT)!,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: enabled
                                        ? const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              kOnboardingPopPinkLight,
                                              kOnboardingPopPink,
                                            ],
                                          )
                                        : null,
                                    color: enabled
                                        ? null
                                        : const Color(0xFFEBDCE2),
                                    boxShadow: enabled
                                        ? [
                                            BoxShadow(
                                              color: kOnboardingPopPink
                                                  .withValues(
                                                    alpha: _primaryPressed
                                                        ? 0.16
                                                        : 0.28,
                                                  ),
                                              blurRadius: _primaryPressed
                                                  ? 10
                                                  : 18,
                                              offset: Offset(
                                                0,
                                                _primaryPressed ? 4 : 8,
                                              ),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: widget.isBusy
                                      ? const Center(
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            if (labelOpacity > 0.01) ...[
                                              Flexible(
                                                child: Opacity(
                                                  opacity: labelOpacity,
                                                  child: Text(
                                                    'Start Shooting',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.fade,
                                                    softWrap: false,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelLarge
                                                        ?.copyWith(
                                                          fontFamily: 'Nunito',
                                                          color: Colors.white,
                                                          fontSize: 16.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: -0.1,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8 * labelOpacity),
                                            ],
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 22,
                                              color: Colors.white,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: secondaryFactor,
                    child: IgnorePointer(
                      ignoring: secondaryFactor < 0.5 || !enabled,
                      child: Opacity(
                        opacity: secondaryFactor,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Semantics(
                            button: true,
                            enabled: enabled && secondaryFactor >= 0.5,
                            hidden: secondaryFactor < 0.5,
                            label: 'Explore Home',
                            onTap: enabled ? widget.onExploreHome : null,
                            child: ExcludeSemantics(
                              child: GestureDetector(
                                key: const Key('onboarding_explore_home'),
                                behavior: HitTestBehavior.opaque,
                                onTapDown: enabled
                                    ? (_) => setState(
                                        () => _secondaryPressed = true,
                                      )
                                    : null,
                                onTapUp: enabled
                                    ? (_) => setState(
                                        () => _secondaryPressed = false,
                                      )
                                    : null,
                                onTapCancel: enabled
                                    ? () => setState(
                                        () => _secondaryPressed = false,
                                      )
                                    : null,
                                onTap: enabled
                                    ? () {
                                        HapticFeedback.selectionClick();
                                        widget.onExploreHome();
                                      }
                                    : null,
                                child: AnimatedScale(
                                  scale:
                                      (_secondaryPressed && enabled && !reduce)
                                      ? 0.97
                                      : 1.0,
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.press,
                                  ),
                                  curve: AppMotion.easeOutExpo,
                                  child: Container(
                                    width: double.infinity,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: _secondaryPressed
                                          ? const Color(0xFFEFDCE5)
                                          : kOnboardingSoftSurface,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Explore Home',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontFamily: 'Nunito',
                                            color: kOnboardingInk,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.1,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Interactive scroll-interpolated pill breadcrumb indicator.
class OnboardingBreadcrumbDots extends StatelessWidget {
  const OnboardingBreadcrumbDots({
    super.key,
    required this.progress,
    required this.totalSteps,
    required this.onSelectPage,
  });

  final double progress;
  final int totalSteps;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final int activeIndex = progress.round().clamp(0, totalSteps - 1);

    return Semantics(
      label: 'Step ${activeIndex + 1} of $totalSteps',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(totalSteps, (i) {
          final double proximity = (1.0 - (progress - i).abs()).clamp(0.0, 1.0);
          final bool passed = progress - i > 0.5;
          final double width = lerpDouble(8.0, 26.0, proximity)!;
          final Color inactiveColor = passed
              ? const Color(0xFFF3A7C7)
              : const Color(0xFFE7D4DC);
          final Color fill = Color.lerp(
            inactiveColor,
            kOnboardingPopPink,
            proximity,
          )!;

          return GestureDetector(
            key: Key('onboarding_breadcrumb_$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelectPage(i);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
              child: Container(
                width: width,
                height: 8.0,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Soft-proportioned, curved clean `PlusJakartaSans` typography matching the
/// rounded photo corners and Shotti icon curves (zero harsh heavy compression).
class OnboardingEditorialCopy extends StatelessWidget {
  const OnboardingEditorialCopy({
    super.key,
    required this.leadText,
    required this.accentText,
    required this.subtitle,
    this.accentColor = kOnboardingPopPink,
    this.compact = false,
  });

  final String leadText;
  final String accentText;
  final String subtitle;
  final Color accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double headlineSize = compact ? 23.0 : 28.0;
    final TextStyle headlineStyle =
        (textTheme.displayMedium ?? const TextStyle()).copyWith(
          fontSize: headlineSize,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
          height: 1.14,
          color: kOnboardingInk,
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          leadText,
          style: headlineStyle.copyWith(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
          ),
        ),
        Text(
          accentText,
          style: headlineStyle.copyWith(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
            color: accentColor,
          ),
        ),
        SizedBox(height: compact ? 4 : 9),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            fontFamily: 'Nunito',
            fontSize: compact ? 13.0 : 15.0,
            fontWeight: FontWeight.w600,
            height: 1.40,
            color: kOnboardingMutedInk,
          ),
        ),
      ],
    );
  }
}

/// Page 0 Stage: Crisp padding-free Shotti app emblem anchored at top center above
/// an endless 7-card floating carousel deck that smoothly glides cards across
/// left, center, and right with true mathematical symmetry.
class OnboardingFloatingDeckStage extends StatefulWidget {
  const OnboardingFloatingDeckStage({
    super.key,
    required this.pageController,
    required this.ambientAnimation,
    required this.isActive,
  });

  final PageController pageController;
  final Animation<double> ambientAnimation;
  final bool isActive;

  @override
  State<OnboardingFloatingDeckStage> createState() =>
      _OnboardingFloatingDeckStageState();
}

class _OnboardingFloatingDeckStageState
    extends State<OnboardingFloatingDeckStage>
    with SingleTickerProviderStateMixin {
  static const List<String> _deckAssets = [
    'assets/recreation_pairs/recreated_floral_portrait.jpg',
    'assets/demo_gallery/demo_headphones_portrait.jpg',
    'assets/recreation_pairs/recreated_portrait.jpg',
    'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
    'assets/demo_gallery/demo_twilight_silhouette.jpg',
    'assets/demo_gallery/demo_neon_street.jpg',
    'assets/recreation_pairs/recreated_architecture.jpg',
  ];

  late final AnimationController _cycleController;
  Timer? _autoCycleTimer;

  int _fromIndex = 0;
  int _toIndex = 0;
  double _stepDelta = 0.0;
  bool _emblemPulsed = false;

  @override
  void initState() {
    super.initState();
    _cycleController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 680),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            setState(() {
              _fromIndex = _toIndex;
              _stepDelta = 0.0;
            });
          }
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAutoCycle();
  }

  @override
  void didUpdateWidget(covariant OnboardingFloatingDeckStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncAutoCycle();
    }
  }

  void _syncAutoCycle() {
    final bool shouldCycle =
        widget.isActive &&
        !_isWidgetTest &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);

    if (!shouldCycle) {
      _autoCycleTimer?.cancel();
      _autoCycleTimer = null;
      return;
    }

    if (_autoCycleTimer != null) return;
    _autoCycleTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (!mounted || !widget.isActive || _cycleController.isAnimating) return;
      _animateToTarget((_toIndex + 1) % _deckAssets.length, forcedDelta: 1.0);
    });
  }

  void _animateToTarget(int nextIndex, {double? forcedDelta}) {
    final int n = _deckAssets.length;
    if (nextIndex == _toIndex && !_cycleController.isAnimating) return;

    final double currentVirtual = _virtualCenter();
    int delta = (nextIndex - _toIndex) % n;
    if (delta < 0) delta += n;
    if (delta > n ~/ 2) delta -= n;

    setState(() {
      _fromIndex = currentVirtual.round() % n;
      _toIndex = nextIndex;
      _stepDelta = forcedDelta ?? delta.toDouble();
    });

    if (_isWidgetTest || AppMotion.reduceMotion(context)) {
      _fromIndex = _toIndex;
      _stepDelta = 0.0;
      _cycleController.value = 1.0;
      return;
    }

    _cycleController.forward(from: 0.0);
  }

  double _virtualCenter() {
    if (_stepDelta == 0.0) return _toIndex.toDouble();
    final double curved = Curves.easeOutCubic.transform(_cycleController.value);
    return _fromIndex + _stepDelta * curved;
  }

  void _bringToFront(int cardIndex) {
    HapticFeedback.selectionClick();
    _autoCycleTimer?.cancel();
    _autoCycleTimer = null;
    _animateToTarget(cardIndex);
    _syncAutoCycle();
  }

  void _pulseEmblem() {
    HapticFeedback.lightImpact();
    setState(() => _emblemPulsed = true);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _emblemPulsed = false);
    });
  }

  @override
  void dispose() {
    _autoCycleTimer?.cancel();
    _cycleController.dispose();
    super.dispose();
  }

  double _signedCircularOffset(int index, double center, int length) {
    double d = (index - center) % length;
    if (d < 0) d += length;
    if (d > length / 2.0) d -= length;
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);
    final int n = _deckAssets.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double emblemSize = math.min(h * 0.19, 58.0).clamp(44.0, 58.0);
        final double deckAreaH = math.max(120.0, h - emblemSize - 18.0);
        final double cardW = (w * 0.44).clamp(112.0, 166.0);
        final double cardH = math
            .min(deckAreaH * 0.86, 224.0)
            .clamp(104.0, 224.0);
        final double spreadX = (w * 0.25).clamp(64.0, 102.0);

        final List<Widget> cardFaces = [
          for (int i = 0; i < n; i++)
            Container(
              width: cardW,
              height: cardH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.clayBerryInk.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                _deckAssets[i],
                fit: BoxFit.cover,
                cacheWidth: 420,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFFFFEAF2)),
              ),
            ),
        ];

        return Column(
          children: [
            // Padding-free Shotti emblem rendered directly with its flat blush
            // color cleanly integrated at top center.
            AnimatedBuilder(
              animation: widget.pageController,
              builder: (context, child) {
                final double progress = readPageProgress(
                  widget.pageController,
                  0,
                );
                return Transform.translate(
                  offset: Offset(-progress * 18.0, 0),
                  child: Opacity(
                    opacity: (1.0 - progress * 0.8).clamp(0.0, 1.0),
                    child: child,
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 12),
                child: Semantics(
                  button: true,
                  label: 'Shotti app emblem',
                  onTap: _pulseEmblem,
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      key: const Key('onboarding_brand_emblem'),
                      onTap: _pulseEmblem,
                      child: AnimatedScale(
                        scale: (_emblemPulsed && !reduce) ? 1.12 : 1.0,
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.press,
                        ),
                        curve: AppMotion.easeOutExpo,
                        child: SizedBox(
                          width: emblemSize,
                          height: emblemSize,
                          child: Image.asset(
                            'assets/brand/shotti_s_mark.png',
                            fit: BoxFit.contain,
                            cacheWidth: 180,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Endless mathematically centered floating deck
            Expanded(
              child: SizedBox.expand(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _cycleController,
                    widget.pageController,
                    widget.ambientAnimation,
                  ]),
                  builder: (context, _) {
                    final double progress = readPageProgress(
                      widget.pageController,
                      0,
                    );
                    final double center = _virtualCenter();
                    final double phase = reduce
                        ? 0.0
                        : widget.ambientAnimation.value * math.pi * 2;

                    final List<({int index, double d})> items = [
                      for (int i = 0; i < n; i++)
                        (index: i, d: _signedCircularOffset(i, center, n)),
                    ]..sort((a, b) => b.d.abs().compareTo(a.d.abs()));

                    return Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        for (final item in items)
                          Builder(
                            builder: (_) {
                              final double d = item.d;
                              final double absD = d.abs();
                              final bool visible = absD <= 2.15;
                              final double opacity = absD <= 1.0
                                  ? 1.0
                                  : (1.0 - (absD - 1.0) / 1.05).clamp(0.0, 1.0);
                              if (!visible && opacity <= 0.01) {
                                return const SizedBox.shrink();
                              }

                              final double dx =
                                  d * spreadX - progress * (26.0 + absD * 14.0);
                              final double floatY = reduce
                                  ? 0.0
                                  : math.sin(phase + item.index * 1.1) *
                                        (absD < 0.5 ? 5.0 : 3.2);
                              final double dy =
                                  math.min(absD, 2.0) * 14.0 - 6.0 + floatY;
                              final double scale = (1.02 - absD * 0.16).clamp(
                                0.66,
                                1.02,
                              );
                              final double angle = d * 0.14;
                              final bool tappable = absD <= 1.5;

                              return Align(
                                alignment: Alignment.center,
                                child: IgnorePointer(
                                  ignoring: !tappable,
                                  child: Transform.translate(
                                    offset: Offset(dx, dy),
                                    child: Transform.rotate(
                                      angle: angle,
                                      alignment: Alignment.center,
                                      child: Transform.scale(
                                        scale: scale,
                                        alignment: Alignment.center,
                                        child: Opacity(
                                          opacity: opacity,
                                          child: Semantics(
                                            button: tappable,
                                            hidden: !tappable,
                                            label:
                                                'Showcase photo ${item.index + 1}',
                                            onTap: tappable
                                                ? () =>
                                                      _bringToFront(item.index)
                                                : null,
                                            child: ExcludeSemantics(
                                              child: GestureDetector(
                                                key: Key(
                                                  'intro_photo_card_${item.index}',
                                                ),
                                                onTap: tappable
                                                    ? () => _bringToFront(
                                                        item.index,
                                                      )
                                                    : null,
                                                child: cardFaces[item.index],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Page 1 Stage: Pure borderless Reference-to-Recreation curtain reveal with
/// silky auto-glide wave, touch drag, and 3 minimalist circular photo swatches.
class OnboardingCompareStage extends StatefulWidget {
  const OnboardingCompareStage({
    super.key,
    required this.pageController,
    required this.isActive,
    required this.onDragActiveChanged,
  });

  final PageController pageController;
  final bool isActive;
  final ValueChanged<bool> onDragActiveChanged;

  @override
  State<OnboardingCompareStage> createState() => _OnboardingCompareStageState();
}

class _OnboardingCompareStageState extends State<OnboardingCompareStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glideHintController;
  int _pairIndex = 1;
  double _split = 0.50;
  bool _userDragged = false;

  @override
  void initState() {
    super.initState();
    _glideHintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didUpdateWidget(covariant OnboardingCompareStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive &&
        !oldWidget.isActive &&
        !_userDragged &&
        !_isWidgetTest &&
        !AppMotion.reduceMotion(context)) {
      _glideHintController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _glideHintController.dispose();
    super.dispose();
  }

  double _effectiveSplit() {
    if (_userDragged ||
        !_glideHintController.isAnimating ||
        AppMotion.reduceMotion(context)) {
      return _split;
    }
    final double v = _glideHintController.value;
    return (0.50 + math.sin(v * math.pi * 2) * 0.24).clamp(0.14, 0.86);
  }

  void _updateDrag(double dx, double width) {
    if (width <= 0) return;
    if (!_userDragged) {
      _userDragged = true;
      _glideHintController.stop();
    }
    setState(() {
      _split = (_split + dx / width).clamp(0.10, 0.90);
    });
  }

  void _tapToggle() {
    HapticFeedback.selectionClick();
    _userDragged = true;
    _glideHintController.stop();
    setState(() {
      _split = _split < 0.35
          ? 0.50
          : _split < 0.72
          ? 0.82
          : 0.18;
    });
  }

  void _selectPair(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _pairIndex = index;
      _split = 0.50;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<MatchedPhotoPair> pairs = OnboardingShowcaseData.pairs;
    final MatchedPhotoPair pair = pairs[_pairIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double swatchH = AppTheme.minTouchTarget;
        final double gap = h < 230 ? 8.0 : 14.0;
        final double photoH = math.max(
          112.0,
          math.min(h - swatchH - gap - 4.0, 340.0),
        );
        final double photoW = (w * 0.92).clamp(216.0, 350.0);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: widget.pageController,
              builder: (context, child) {
                final double offset =
                    readPageProgress(widget.pageController, 1) - 1.0;
                return Transform.translate(
                  offset: Offset(-offset * 28.0, 0),
                  child: Transform.rotate(angle: offset * 0.03, child: child),
                );
              },
              child: Container(
                width: photoW,
                height: photoH,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.clayBerryInk.withValues(alpha: 0.15),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: AnimatedBuilder(
                  animation: _glideHintController,
                  builder: (context, _) {
                    final double splitPos = _effectiveSplit();
                    final double splitX = (photoW * splitPos).clamp(
                      18.0,
                      photoW - 18.0,
                    );

                    return Semantics(
                      button: true,
                      label:
                          'Compare ${pair.label} reference and recreated photo. Drag or tap to reveal.',
                      onTap: _tapToggle,
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          key: const Key('onboarding_recreate_curtain'),
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragStart: (_) =>
                              widget.onDragActiveChanged(true),
                          onHorizontalDragUpdate: (d) =>
                              _updateDrag(d.delta.dx, photoW),
                          onHorizontalDragEnd: (_) =>
                              widget.onDragActiveChanged(false),
                          onHorizontalDragCancel: () =>
                              widget.onDragActiveChanged(false),
                          onTap: _tapToggle,
                          child: AnimatedSwitcher(
                            duration: AppMotion.resolveDuration(
                              context,
                              AppMotion.transition,
                            ),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeOutCubic,
                            child: Stack(
                              key: ValueKey(pair.id),
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  pair.recreatedAsset,
                                  fit: BoxFit.cover,
                                  cacheWidth: 640,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => const ColoredBox(
                                    color: Color(0xFFFFEAF2),
                                  ),
                                ),
                                ClipRect(
                                  clipper: _CurtainClipper(splitX),
                                  child: Image.asset(
                                    pair.referenceAsset,
                                    fit: BoxFit.cover,
                                    cacheWidth: 640,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: Color(0xFFF6E7EE),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 48,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(
                                              alpha: 0.30,
                                            ),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  left: 16,
                                  top: 14,
                                  child: Text(
                                    'Reference',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  right: 16,
                                  top: 14,
                                  child: Text(
                                    'Your shot',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: splitX - 1.0,
                                  top: 0,
                                  bottom: 0,
                                  child: IgnorePointer(
                                    child: Container(
                                      width: 2.0,
                                      color: Colors.white.withValues(
                                        alpha: 0.94,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: splitX - 9,
                                  top: (photoH - 36) / 2,
                                  child: IgnorePointer(
                                    child: Container(
                                      width: 18,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.95,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.22,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: Container(
                                        width: 3,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: kOnboardingPopPink,
                                          borderRadius: BorderRadius.circular(
                                            999,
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
                    );
                  },
                ),
              ),
            ),
            SizedBox(height: gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final MatchedPhotoPair item = pairs[index];
                final bool selected = index == _pairIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: 'Preview ${item.label}',
                    onTap: () => _selectPair(index),
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        key: Key('onboarding_swatch_${item.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _selectPair(index),
                        child: SizedBox(
                          width: AppTheme.minTouchTarget,
                          height: AppTheme.minTouchTarget,
                          child: Center(
                            child: AnimatedContainer(
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              curve: AppMotion.easeOutExpo,
                              width: selected ? 42 : 34,
                              height: selected ? 42 : 34,
                              padding: EdgeInsets.all(selected ? 2.5 : 0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? kOnboardingPopPink
                                    : Colors.transparent,
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: kOnboardingPopPink.withValues(
                                            alpha: 0.30,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  item.recreatedAsset,
                                  fit: BoxFit.cover,
                                  cacheWidth: 120,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => const ColoredBox(
                                    color: Color(0xFFFFEAF2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _CurtainClipper extends CustomClipper<Rect> {
  const _CurtainClipper(this.width);

  final double width;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, width, size.height);

  @override
  bool shouldReclip(covariant _CurtainClipper oldClipper) =>
      oldClipper.width != width;
}

/// Page 2 Stage: Kinetic borderless Before/After floating photo duet with
/// interactive glowing Like, Save & Share reaction orbs and seamless friend avatars.
class OnboardingSocialStage extends StatefulWidget {
  const OnboardingSocialStage({
    super.key,
    required this.pageController,
    required this.ambientAnimation,
  });

  final PageController pageController;
  final Animation<double> ambientAnimation;

  @override
  State<OnboardingSocialStage> createState() => _OnboardingSocialStageState();
}

class _OnboardingSocialStageState extends State<OnboardingSocialStage> {
  bool _liked = true;
  bool _saved = true;
  bool _shared = true;

  static const List<String> _friendAvatars = [
    'assets/demo_gallery/demo_headphones_portrait.jpg',
    'assets/demo_gallery/demo_botanical_shadow.jpg',
    'assets/demo_gallery/demo_neon_street.jpg',
  ];

  void _toggleLike() {
    HapticFeedback.lightImpact();
    setState(() => _liked = !_liked);
  }

  void _toggleSave() {
    HapticFeedback.selectionClick();
    setState(() => _saved = !_saved);
  }

  void _toggleShare() {
    HapticFeedback.selectionClick();
    setState(() => _shared = !_shared);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);
    final MatchedPhotoPair pair = OnboardingShowcaseData.pairs[3];

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double photoW = (w * 0.68).clamp(170.0, 250.0);
        final double photoH = math.min(h * 0.78, 286.0).clamp(132.0, 286.0);
        final double pipSize = (photoW * 0.40).clamp(64.0, 96.0);

        return SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: SizedBox.expand(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      widget.pageController,
                      widget.ambientAnimation,
                    ]),
                    builder: (context, _) {
                      final double offset =
                          readPageProgress(widget.pageController, 2) - 2.0;
                      final double phase =
                          widget.ambientAnimation.value * math.pi * 2;
                      final double bobA = reduce ? 0.0 : math.sin(phase) * 5.0;
                      final double bobB = reduce
                          ? 0.0
                          : math.cos(phase + 0.9) * 4.5;
                      final double bobC = reduce
                          ? 0.0
                          : math.sin(phase + 2.0) * 4.5;

                      return Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Transform.translate(
                            offset: Offset(-offset * 26.0 + 10.0, bobA * 0.35),
                            child: Transform.rotate(
                              angle: 0.035 - offset * 0.04,
                              child: Container(
                                width: photoW,
                                height: photoH,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.clayBerryInk.withValues(
                                        alpha: 0.17,
                                      ),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      pair.recreatedAsset,
                                      fit: BoxFit.cover,
                                      cacheWidth: 640,
                                      gaplessPlayback: true,
                                      errorBuilder: (_, _, _) =>
                                          const ColoredBox(
                                            color: Color(0xFFFFEAF2),
                                          ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      height: 82,
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withValues(
                                                  alpha: 0.62,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 16,
                                      right: 16,
                                      bottom: 14,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'Aira Mendoza',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.1,
                                            ),
                                          ),
                                          Text(
                                            '@aira.light',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              color: Colors.white.withValues(
                                                alpha: 0.74,
                                              ),
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          Transform.translate(
                            offset: Offset(
                              -photoW * 0.44 - offset * 44.0,
                              -photoH * 0.25 - bobA * 0.5,
                            ),
                            child: Transform.rotate(
                              angle: -0.11 + offset * 0.05,
                              child: Container(
                                width: pipSize,
                                height: pipSize * 1.18,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.clayBerryInk.withValues(
                                        alpha: 0.16,
                                      ),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18.5),
                                  child: Image.asset(
                                    pair.referenceAsset,
                                    fit: BoxFit.cover,
                                    cacheWidth: 320,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: Color(0xFFF6E7EE),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          Transform.translate(
                            offset: Offset(
                              photoW * 0.50 - offset * 50.0,
                              -photoH * 0.24 + bobA,
                            ),
                            child: _FloatingReactionOrb(
                              key: const Key('onboarding_social_like'),
                              icon: _liked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              active: _liked,
                              activeColor: kOnboardingPopPink,
                              semanticLabel: _liked
                                  ? 'Unlike sample post'
                                  : 'Like sample post',
                              onTap: _toggleLike,
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(
                              photoW * 0.54 - offset * 58.0,
                              photoH * 0.04 + bobB,
                            ),
                            child: _FloatingReactionOrb(
                              key: const Key('onboarding_social_save'),
                              icon: _saved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_outline_rounded,
                              active: _saved,
                              activeColor: const Color(0xFF6B3EC7),
                              semanticLabel: _saved
                                  ? 'Remove saved sample'
                                  : 'Save sample post',
                              onTap: _toggleSave,
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(
                              photoW * 0.45 - offset * 48.0,
                              photoH * 0.31 + bobC,
                            ),
                            child: _FloatingReactionOrb(
                              key: const Key('onboarding_social_share'),
                              icon: Icons.repeat_rounded,
                              active: _shared,
                              activeColor: AppColors.success,
                              semanticLabel: _shared
                                  ? 'Remove repost'
                                  : 'Repost sample post',
                              onTap: _toggleShare,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 62,
                    height: 28,
                    child: Stack(
                      children: List.generate(_friendAvatars.length, (i) {
                        return Positioned(
                          left: i * 16.0,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              _friendAvatars[i],
                              fit: BoxFit.cover,
                              cacheWidth: 96,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) =>
                                  const ColoredBox(color: Color(0xFFFFDCEB)),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _saved
                          ? 'Saved to your board'
                          : 'Maya, Kenji & 12 friends matched',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _saved
                            ? const Color(0xFF6B3EC7)
                            : kOnboardingMutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FloatingReactionOrb extends StatelessWidget {
  const _FloatingReactionOrb({
    super.key,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final Color activeColor;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);

    return Semantics(
      button: true,
      toggled: active,
      label: semanticLabel,
      onTap: onTap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: AppTheme.minTouchTarget,
            height: AppTheme.minTouchTarget,
            child: Center(
              child: AnimatedScale(
                scale: (active && !reduce) ? 1.10 : 1.0,
                duration: AppMotion.resolveDuration(context, AppMotion.press),
                curve: AppMotion.easeOutExpo,
                child: AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.state),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: active ? activeColor : Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (active ? activeColor : AppColors.clayBerryInk)
                            .withValues(alpha: active ? 0.32 : 0.14),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: active ? Colors.white : activeColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Page 3 Stage: True edge-to-edge continuous opposing marquee carousels with
/// varied organic photo aspect widths for natural visual rhythm.
class OnboardingMotionGalleryStage extends StatefulWidget {
  const OnboardingMotionGalleryStage({super.key, required this.pageController});

  final PageController pageController;

  @override
  State<OnboardingMotionGalleryStage> createState() =>
      _OnboardingMotionGalleryStageState();
}

class _OnboardingMotionGalleryStageState
    extends State<OnboardingMotionGalleryStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _marqueeController;

  static const List<({String asset, double ratio})> _topSpecs = [
    (
      asset: 'assets/recreation_pairs/recreated_floral_portrait.jpg',
      ratio: 0.80,
    ),
    (asset: 'assets/demo_gallery/demo_headphones_portrait.jpg', ratio: 1.24),
    (
      asset: 'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
      ratio: 0.94,
    ),
    (asset: 'assets/demo_gallery/demo_twilight_silhouette.jpg', ratio: 1.30),
    (asset: 'assets/recreation_pairs/recreated_portrait.jpg', ratio: 0.84),
    (asset: 'assets/demo_gallery/demo_pastel_clouds.jpg', ratio: 1.12),
  ];

  static const List<({String asset, double ratio})> _bottomSpecs = [
    (asset: 'assets/demo_gallery/demo_neon_street.jpg', ratio: 1.22),
    (asset: 'assets/recreation_pairs/recreated_architecture.jpg', ratio: 0.82),
    (asset: 'assets/demo_gallery/demo_botanical_shadow.jpg', ratio: 1.28),
    (
      asset: 'assets/recreation_pairs/recreated_floral_portrait.jpg',
      ratio: 0.88,
    ),
    (asset: 'assets/demo_gallery/demo_headphones_portrait.jpg', ratio: 1.10),
    (
      asset: 'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
      ratio: 0.84,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool shouldAnimate =
        !_isWidgetTest && !AppMotion.reduceMotion(context);
    if (shouldAnimate && !_marqueeController.isAnimating) {
      _marqueeController.repeat();
    } else if (!shouldAnimate && _marqueeController.isAnimating) {
      _marqueeController.stop();
    }
  }

  @override
  void dispose() {
    _marqueeController.dispose();
    super.dispose();
  }

  double _cycleSpan(
    List<({String asset, double ratio})> specs,
    double tileH,
    double gap,
  ) {
    double sum = 0;
    for (final s in specs) {
      sum += (tileH * s.ratio).clamp(58.0, 168.0) + gap;
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double fullW = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double vGap = h < 190 ? 6.0 : 12.0;
        final double rowPad = h < 190 ? 8.0 : 16.0;
        final double rowMaxH = math.max(36.0, (h - vGap) * 0.49);
        final double tileH = math.min(math.max(26.0, rowMaxH - rowPad), 126.0);
        const double hGap = 12.0;

        final double baseSpan = math.min(
          _cycleSpan(_topSpecs, tileH, hGap),
          _cycleSpan(_bottomSpecs, tileH, hGap),
        );
        final int copies = math.max(
          2,
          ((fullW + 360.0) / math.max(1.0, baseSpan)).ceil(),
        );

        final List<({Widget child, double width})> topEntries = [
          for (int c = 0; c < copies; c++)
            for (final spec in _topSpecs)
              (
                child: _GalleryTile(
                  asset: spec.asset,
                  tileW: (tileH * spec.ratio).clamp(44.0, 168.0),
                  tileH: tileH,
                ),
                width: (tileH * spec.ratio).clamp(44.0, 168.0),
              ),
        ];

        final List<({Widget child, double width})> bottomEntries = [
          for (int c = 0; c < copies; c++)
            for (final spec in _bottomSpecs)
              (
                child: _GalleryTile(
                  asset: spec.asset,
                  tileW: (tileH * spec.ratio).clamp(44.0, 168.0),
                  tileH: tileH,
                ),
                width: (tileH * spec.ratio).clamp(44.0, 168.0),
              ),
        ];

        return SizedBox(
          width: fullW,
          height: h,
          child: ClipRect(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _VariableMarqueeRow(
                  width: fullW,
                  height: tileH + rowPad,
                  topInset: rowPad * 0.5,
                  hGap: hGap,
                  reverse: false,
                  marquee: _marqueeController,
                  pageController: widget.pageController,
                  entries: topEntries,
                ),
                SizedBox(height: vGap),
                _VariableMarqueeRow(
                  width: fullW,
                  height: tileH + rowPad,
                  topInset: rowPad * 0.5,
                  hGap: hGap,
                  reverse: true,
                  marquee: _marqueeController,
                  pageController: widget.pageController,
                  entries: bottomEntries,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VariableMarqueeRow extends StatelessWidget {
  const _VariableMarqueeRow({
    required this.width,
    required this.height,
    required this.topInset,
    required this.hGap,
    required this.reverse,
    required this.marquee,
    required this.pageController,
    required this.entries,
  });

  final double width;
  final double height;
  final double topInset;
  final double hGap;
  final bool reverse;
  final Animation<double> marquee;
  final PageController pageController;
  final List<({Widget child, double width})> entries;

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);
    double cursor = 0.0;
    double maxTileW = 0.0;
    final List<double> starts = [];
    for (final e in entries) {
      starts.add(cursor);
      cursor += e.width + hGap;
      if (e.width > maxTileW) maxTileW = e.width;
    }
    final double totalSpan = cursor;
    final double wrapPad = maxTileW + hGap;

    return SizedBox(
      width: width,
      height: height,
      child: AnimatedBuilder(
        animation: Listenable.merge([marquee, pageController]),
        builder: (context, _) {
          final double t = reduce ? 0.0 : marquee.value;
          final double pageOffset = readPageProgress(pageController, 3) - 3.0;
          final double scrollBias = pageOffset * (reverse ? -24.0 : 32.0);
          final double baseShift =
              (reverse ? t * totalSpan : -t * totalSpan) - scrollBias;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (int i = 0; i < entries.length; i++)
                Builder(
                  builder: (_) {
                    double wrapped = (starts[i] + baseShift) % totalSpan;
                    if (wrapped < 0) wrapped += totalSpan;
                    final double x = wrapped - wrapPad;
                    if (x > width + 24.0 || x + entries[i].width < -24.0) {
                      return const SizedBox.shrink();
                    }
                    return Transform.translate(
                      offset: Offset(x, topInset),
                      child: entries[i].child,
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({
    required this.asset,
    required this.tileW,
    required this.tileH,
  });

  final String asset;
  final double tileW;
  final double tileH;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tileW,
      height: tileH,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.clayBerryInk.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        cacheWidth: 420,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFFFEAF2)),
      ),
    );
  }
}
