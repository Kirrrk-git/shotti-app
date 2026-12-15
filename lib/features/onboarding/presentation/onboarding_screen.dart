import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_motion_stages.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Kinetic 3-page editorial onboarding flow for Shotti:
/// Page 0: Branded wordmark + endless floating showcase deck.
/// Page 1: Borderless interactive Reference-vs-Shot curtain reveal.
/// Page 2: Edge-to-edge opposing gallery marquee + `Start Shooting` / `Open Vault`.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalSteps = 3;

  late final PageController _pageController;
  late final AnimationController _ambientController;

  int _currentPage = 0;
  bool _isDraggingStage = false;
  bool _isBusy = false;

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
    _ambientController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int index) async {
    if (_isBusy || index < 0 || index >= _totalSteps) return;
    HapticFeedback.selectionClick();
    if (!_pageController.hasClients) return;
    if (AppMotion.reduceMotion(context) || _isWidgetTest) {
      _pageController.jumpToPage(index);
      return;
    }
    await _pageController.animateToPage(
      index,
      duration: AppMotion.transition,
      curve: AppMotion.easeOutExpo,
    );
  }

  Future<void> _completeAndNavigate(String route) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(onboardingPreferencesProvider).markCompleted();
      if (!mounted) return;
      context.go(route);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleSignIn() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    await AuthModalSheet.show(context);
    if (!mounted) return;
    final user =
        ref.read(authNotifierProvider).value ??
        ref.read(authStateProvider).value;
    if (user != null) {
      await _completeAndNavigate('/studio');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double h = MediaQuery.sizeOf(context).height;
    final bool compact = h < 660;
    final EdgeInsets hPadding = const EdgeInsets.symmetric(horizontal: 24);

    return Scaffold(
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: OnboardingTopChrome(
                        pageController: _pageController,
                        currentPage: _currentPage,
                        totalSteps: _totalSteps,
                        isBusy: _isBusy,
                        onBack: () => _goToPage(_currentPage - 1),
                        onSkip: () => _completeAndNavigate('/studio'),
                        onSignIn: _handleSignIn,
                      ),
                    ),

                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: _isDraggingStage
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        children: [
                          // Page 0: Wordmark + Endless Floating Deck + Mascot
                          Padding(
                            padding: hPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: OnboardingFloatingDeckStage(
                                    pageController: _pageController,
                                    ambientAnimation: _ambientController,
                                    isActive: _currentPage == 0,
                                  ),
                                ),
                                SizedBox(height: compact ? 10 : 18),
                                OnboardingEditorialCopy(
                                  leadText: 'Recreate any shot',
                                  accentText: 'effortlessly.',
                                  subtitle: 'Drop any photo into Shotti as a live guide and nail the angle in seconds.',
                                  compact: compact,
                                ),
                              ],
                            ),
                          ),

                          // Page 1: Borderless Curtain Reveal
                          Padding(
                            padding: hPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: OnboardingCompareStage(
                                    pageController: _pageController,
                                    isActive: _currentPage == 1,
                                    onDragActiveChanged: (active) {
                                      if (_isDraggingStage != active) {
                                        setState(
                                          () => _isDraggingStage = active,
                                        );
                                      }
                                    },
                                  ),
                                ),
                                SizedBox(height: compact ? 10 : 18),
                                OnboardingEditorialCopy(
                                  leadText: 'Line up every shot',
                                  accentText: 'right in the frame.',
                                  subtitle: 'Switch between Ghost, Outline, and Split while you shoot. Your saved photo stays completely clean.',
                                  compact: compact,
                                ),
                              ],
                            ),
                          ),

                          // Page 2: Edge-to-Edge Opposing Gallery Marquee
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: OnboardingMotionGalleryStage(
                                  pageController: _pageController,
                                ),
                              ),
                              SizedBox(height: compact ? 10 : 18),
                              Padding(
                                padding: hPadding,
                                child: OnboardingEditorialCopy(
                                  leadText: 'Save to your Vault.',
                                  accentText: 'Ready to shoot.',
                                  subtitle: 'Build your reference library, compare before and after, and share with friends anytime.',
                                  compact: compact,
                                  trailingAccessory: AnimatedBuilder(
                                    animation: _ambientController,
                                    builder: (context, child) {
                                      final bool reduce =
                                          AppMotion.reduceMotion(context) ||
                                          _isWidgetTest;
                                      final double dy = reduce
                                          ? 0.0
                                          : math.sin(
                                                  _ambientController.value *
                                                      math.pi *
                                                      2,
                                                ) *
                                                3.0;
                                      return Transform.translate(
                                        offset: Offset(0, dy),
                                        child: child,
                                      );
                                    },
                                    child: Image.asset(
                                      'assets/brand/shotti_mascot_auth_wink.png',
                                      width: compact ? 42 : 48,
                                      height: compact ? 42 : 48,
                                      fit: BoxFit.contain,
                                      cacheWidth: 160,
                                      gaplessPlayback: true,
                                      errorBuilder: (_, _, _) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: compact ? 10 : 18),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        0,
                        24,
                        compact ? 12 : 18,
                      ),
                      child: OnboardingBottomMorphBar(
                        pageController: _pageController,
                        currentPage: _currentPage,
                        totalSteps: _totalSteps,
                        isBusy: _isBusy,
                        onSelectPage: _goToPage,
                        onNext: () => _goToPage(_currentPage + 1),
                        onStartShooting: () => _completeAndNavigate('/capture'),
                        onOpenVault: () => _completeAndNavigate('/studio'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
