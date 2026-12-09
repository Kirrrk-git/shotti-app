import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_motion_stages.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Four-page kinetic borderless onboarding flow pairing Shotti's coral-pink
/// identity with sunlit porcelain surfaces and smooth scroll-linked motion:
/// - `0`: Top-anchored `shotti_app_icon.png` above endless cycling photo deck.
/// - `1`: Borderless reference-to-recreation drag curtain + circular swatches.
/// - `2`: Kinetic social photo duet with interactive reaction orbs.
/// - `3`: Edge-to-edge opposing-scroll photo marquee + `Start Shooting` & `Explore Home`.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalSteps = 4;

  late final PageController _pageController;
  late final AnimationController _ambientController;

  int _currentPage = 0;
  bool _isInnerDragActive = false;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool shouldAnimate =
        !_isWidgetTest && !AppMotion.reduceMotion(context);
    if (shouldAnimate && !_ambientController.isAnimating) {
      _ambientController.repeat();
    } else if (!shouldAnimate && _ambientController.isAnimating) {
      _ambientController.stop();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _goToPage(int target) {
    final int clamped = target.clamp(0, _totalSteps - 1);
    if (clamped == _currentPage) return;

    final bool reduce = AppMotion.reduceMotion(context);
    if (reduce || !_pageController.hasClients) {
      if (_pageController.hasClients) {
        _pageController.jumpToPage(clamped);
      }
      setState(() => _currentPage = clamped);
      return;
    }

    _pageController.animateToPage(
      clamped,
      duration: AppMotion.resolveDuration(
        context,
        const Duration(milliseconds: 440),
      ),
      curve: AppMotion.easeOutExpo,
    );
  }

  void _nextPage() => _goToPage(_currentPage + 1);

  void _previousPage() => _goToPage(_currentPage - 1);

  Future<void> _openSignIn() async {
    await AuthModalSheet.show(context, showReplayOnboarding: false);
  }

  Future<void> _finishOnboarding({required bool openCamera}) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);

    try {
      await ref.read(onboardingPreferencesProvider).markCompleted();

      if (openCamera) {
        final samples = SampleReferenceService.samples;
        if (samples.isNotEmpty) {
          final sample = samples.length > 1 ? samples[1] : samples.first;
          final cameraNotifier = ref.read(cameraControllerProvider.notifier);
          await cameraNotifier.selectSampleReference(sample);
          cameraNotifier.setOpacity(0.55);
          cameraNotifier.setDisplayMode(OverlayDisplayMode.ghost);
        }
      }

      if (!mounted) return;
      context.go(openCamera ? '/capture' : '/home');
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  Widget _buildParallaxCopy({required int index, required Widget child}) {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, cached) {
        final double offset =
            readPageProgress(_pageController, _currentPage) - index;
        final double opacity = (1.0 - offset.abs() * 0.72).clamp(0.15, 1.0);
        return Transform.translate(
          offset: Offset(-offset * 22.0, 0),
          child: Opacity(opacity: opacity, child: cached),
        );
      },
      child: child,
    );
  }

  Widget _constrainedContent(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentPage > 0) {
          _previousPage();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: kOnboardingCanvas,
          body: Stack(
            fit: StackFit.expand,
            children: [
              OnboardingPastelAtmosphere(
                pageController: _pageController,
                currentPage: _currentPage,
                ambientAnimation: _ambientController,
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool compact = constraints.maxHeight < 660;
                    final double hPad = compact ? 20.0 : 24.0;

                    return Column(
                      children: [
                        _constrainedContent(
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              hPad - 8,
                              compact ? 4 : 8,
                              hPad - 8,
                              compact ? 2 : 4,
                            ),
                            child: OnboardingTopChrome(
                              pageController: _pageController,
                              currentPage: _currentPage,
                              totalSteps: _totalSteps,
                              isBusy: _isCompleting,
                              onBack: _previousPage,
                              onSkip: () =>
                                  _finishOnboarding(openCamera: false),
                              onSignIn: _openSignIn,
                            ),
                          ),
                        ),

                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            physics: _isInnerDragActive
                                ? const NeverScrollableScrollPhysics()
                                : const BouncingScrollPhysics(),
                            onPageChanged: (index) {
                              HapticFeedback.selectionClick();
                              setState(() => _currentPage = index);
                            },
                            children: [
                              // Page 0: Top Emblem + Endless Deck Top + Copy Bottom
                              _constrainedContent(
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: hPad,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: OnboardingFloatingDeckStage(
                                          pageController: _pageController,
                                          ambientAnimation: _ambientController,
                                          isActive: _currentPage == 0,
                                        ),
                                      ),
                                      SizedBox(height: compact ? 8 : 14),
                                      _buildParallaxCopy(
                                        index: 0,
                                        child: OnboardingEditorialCopy(
                                          leadText: 'Turn inspiration into',
                                          accentText: 'your own shot.',
                                          accentColor: kOnboardingPopPink,
                                          compact: compact,
                                          subtitle: 'Pick any photo as a reference, match the angle live on camera, and share your take.',
                                        ),
                                      ),
                                      SizedBox(height: compact ? 6 : 12),
                                    ],
                                  ),
                                ),
                              ),

                              // Page 1: Copy Top + Seamless Reveal Below
                              _constrainedContent(
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: hPad,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildParallaxCopy(
                                        index: 1,
                                        child: OnboardingEditorialCopy(
                                          leadText: 'Match any frame',
                                          accentText: 'in real time.',
                                          accentColor: kOnboardingPopPink,
                                          compact: compact,
                                          subtitle: 'Adjust overlay fade or trace outlines right over your viewfinder for effortless shots.',
                                        ),
                                      ),
                                      SizedBox(height: compact ? 8 : 14),
                                      Expanded(
                                        child: OnboardingCompareStage(
                                          pageController: _pageController,
                                          isActive: _currentPage == 1,
                                          onDragActiveChanged: (dragging) {
                                            if (_isInnerDragActive !=
                                                dragging) {
                                              setState(
                                                () => _isInnerDragActive =
                                                    dragging,
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                      SizedBox(height: compact ? 4 : 8),
                                    ],
                                  ),
                                ),
                              ),

                              // Page 2: Copy Top + Kinetic Social Duet Below
                              _constrainedContent(
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: hPad,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildParallaxCopy(
                                        index: 2,
                                        child: OnboardingEditorialCopy(
                                          leadText: 'Post, save, and',
                                          accentText: 'inspire friends.',
                                          accentColor: const Color(0xFF6B3EC7),
                                          compact: compact,
                                          subtitle: 'Share side-by-side results, bookmark poses to recreate later, and repost favorites.',
                                        ),
                                      ),
                                      SizedBox(height: compact ? 8 : 14),
                                      Expanded(
                                        child: OnboardingSocialStage(
                                          pageController: _pageController,
                                          ambientAnimation: _ambientController,
                                        ),
                                      ),
                                      SizedBox(height: compact ? 4 : 8),
                                    ],
                                  ),
                                ),
                              ),

                              // Page 3: Copy Constrained + Full Edge-to-Edge Marquee Carousel
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _constrainedContent(
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: hPad,
                                      ),
                                      child: _buildParallaxCopy(
                                        index: 3,
                                        child: OnboardingEditorialCopy(
                                          leadText: 'Join weekly prompts,',
                                          accentText: 'create your streak.',
                                          accentColor: AppColors.success,
                                          compact: compact,
                                          subtitle: 'Jump into fresh photo challenges with friends or open the camera to start capturing.',
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 8 : 14),
                                  Expanded(
                                    child: OnboardingMotionGalleryStage(
                                      pageController: _pageController,
                                    ),
                                  ),
                                  SizedBox(height: compact ? 4 : 8),
                                ],
                              ),
                            ],
                          ),
                        ),

                        _constrainedContent(
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              hPad,
                              compact ? 4 : 8,
                              hPad,
                              compact ? 8 : 14,
                            ),
                            child: OnboardingBottomMorphBar(
                              pageController: _pageController,
                              currentPage: _currentPage,
                              totalSteps: _totalSteps,
                              isBusy: _isCompleting,
                              onSelectPage: _goToPage,
                              onNext: _nextPage,
                              onStartShooting: () =>
                                  _finishOnboarding(openCamera: true),
                              onExploreHome: () =>
                                  _finishOnboarding(openCamera: false),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
