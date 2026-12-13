import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_motion_stages.dart';

/// Concise 3-beat onboarding experience for Shotti Studio.
///
/// Beat 0: Interactive before/after split reveal.
/// Beat 1: Interactive mini-guide teaching ghost/outline opacity & clean save.
/// Beat 2: Actionable first session (`Pick a Photo`, `Try a Sample`, `Open Studio`).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 3;

  late final PageController _pageController;
  int _currentPage = 0;
  double _pageOffset = 0.0;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController()..addListener(_handlePageScroll);
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_handlePageScroll)
      ..dispose();
    super.dispose();
  }

  void _handlePageScroll() {
    if (!mounted || !_pageController.hasClients) return;
    final double page = _pageController.page ?? _currentPage.toDouble();
    if ((page - _pageOffset).abs() >= 0.005) {
      setState(() => _pageOffset = page.clamp(0.0, _totalSteps - 1.0));
    }
  }

  Future<void> _goToPage(int index) async {
    if (index < 0 || index >= _totalSteps || !_pageController.hasClients) {
      return;
    }
    if (AppMotion.reduceMotion(context)) {
      _pageController.jumpToPage(index);
      return;
    }
    await _pageController.animateToPage(
      index,
      duration: AppMotion.transition,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeAndGo(
    String route, {
    Future<void> Function()? beforeNavigate,
  }) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      await ref.read(onboardingPreferencesProvider).markCompleted();
      if (beforeNavigate != null) {
        await beforeNavigate();
      }
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
    if (!mounted) return;
    context.go(route);
  }

  Future<void> _handlePickPhoto() async {
    await _completeAndGo(
      '/capture',
      beforeNavigate: () async {
        await ref
            .read(cameraControllerProvider.notifier)
            .importReferenceFromGallery();
      },
    );
  }

  Future<void> _handleTrySample() async {
    await _completeAndGo(
      '/capture',
      beforeNavigate: () async {
        final cameraNotifier = ref.read(cameraControllerProvider.notifier);
        await cameraNotifier.selectSampleReference(
          SampleReferenceService.samples[1],
        );
        cameraNotifier.setDisplayMode(OverlayDisplayMode.ghost);
        cameraNotifier.setOpacity(0.42);
      },
    );
  }

  Future<void> _handleSkipOrStudio() async {
    await _completeAndGo('/studio');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          OnboardingPastelAtmosphere(pageProgress: _pageOffset),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                children: [
                  OnboardingTopChrome(
                    showSkip: _currentPage < _totalSteps - 1,
                    onSkip: _handleSkipOrStudio,
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      children: [
                        // Beat 0: Split Reveal
                        Column(
                          children: [
                            const OnboardingEditorialCopy(
                              title: 'See the shot. Frame it live.',
                              subtitle: 'Load any photo as a live guide over your viewfinder.',
                            ),
                            const SizedBox(height: 12),
                            const Expanded(child: OnboardingCompareStage()),
                          ],
                        ),
                        // Beat 1: Interactive Mini-Guide
                        Column(
                          children: [
                            const OnboardingEditorialCopy(
                              title: 'Adjust your guide, not your photo.',
                              subtitle: 'Switch Ghost or Outline, tune opacity, and capture cleanly.',
                            ),
                            const SizedBox(height: 12),
                            const Expanded(child: OnboardingMiniGuideStage()),
                          ],
                        ),
                        // Beat 2: Actionable First Session
                        Column(
                          children: [
                            const OnboardingEditorialCopy(
                              title: 'Start with any reference.',
                              subtitle: 'Pick a photo, try a built-in guide, or open your studio.',
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: OnboardingActionStartStage(
                                isBusy: _isCompleting,
                                onPickPhoto: _handlePickPhoto,
                                onTrySample: _handleTrySample,
                                onOpenStudio: _handleSkipOrStudio,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  OnboardingBottomMorphBar(
                    currentPage: _currentPage,
                    totalPages: _totalSteps,
                    onSelectPage: _goToPage,
                    onNext: () => _goToPage(_currentPage + 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
