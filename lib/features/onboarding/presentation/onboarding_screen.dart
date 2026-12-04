import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_camera_coach_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_finale_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_step_header.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_versatility_beat.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_welcome_beat.dart';

/// Four-beat interactive onboarding flow:
/// - `0`: Looping motion showcase reel (recreate, share with friends, challenges).
/// - `1`: Versatility showcase using real layout-matched photo pairs.
/// - `2`: Full-screen real Camera UI replica with floating dashed callout arrows.
/// - `3`: Dual-side exploding confetti finale with interactive swipe/split compare.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 4;

  int _step = 0;
  int _navDirection = 1;
  OverlayDisplayMode _demoMode = OverlayDisplayMode.ghost;
  double _demoOpacity = 0.55;
  bool _userAdjustedOpacity = false;
  bool _isCompleting = false;

  void _goToStep(int nextStep) {
    final int clamped = nextStep.clamp(0, _totalSteps - 1);
    if (clamped == _step) return;
    setState(() {
      _navDirection = clamped >= _step ? 1 : -1;
      _step = clamped;
    });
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
          cameraNotifier.setOpacity(_demoOpacity);
          cameraNotifier.setDisplayMode(_demoMode);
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

  Widget _buildActiveBeat() {
    return switch (_step) {
      0 => OnboardingWelcomeBeat(
        key: const ValueKey('onboarding_beat_0'),
        onNext: () => _goToStep(1),
        onSkip: () => _finishOnboarding(openCamera: false),
      ),
      1 => OnboardingVersatilityBeat(
        key: const ValueKey('onboarding_beat_1'),
        onContinue: () => _goToStep(2),
      ),
      2 => OnboardingCameraCoachBeat(
        key: const ValueKey('onboarding_beat_2'),
        initialMode: _demoMode,
        initialOpacity: _demoOpacity,
        onModeChanged: (mode) => setState(() {
          _demoMode = mode;
          if (!_userAdjustedOpacity) {
            _demoOpacity = mode == OverlayDisplayMode.outline ? 0.45 : 0.55;
          }
        }),
        onOpacityChanged: (val) => setState(() {
          _demoOpacity = val;
          _userAdjustedOpacity = true;
        }),
        onBack: () => _goToStep(1),
        onSkip: () => _finishOnboarding(openCamera: false),
        onCompleteCameraLesson: () => _goToStep(3),
      ),
      _ => OnboardingFinaleBeat(
        key: const ValueKey('onboarding_beat_3'),
        isCompleting: _isCompleting,
        onStartShooting: () => _finishOnboarding(openCamera: true),
        onExploreHome: () => _finishOnboarding(openCamera: false),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = AppMotion.reduceMotion(context);
    final Duration switchDuration = AppMotion.resolveDuration(
      context,
      AppMotion.transition,
    );
    final bool isCameraBeat = _step == 2;

    final Widget switcher = AnimatedSwitcher(
      duration: switchDuration,
      switchInCurve: AppMotion.easeOutExpo,
      switchOutCurve: AppMotion.easeOutExpo,
      transitionBuilder: (child, animation) {
        if (reduce) {
          return FadeTransition(opacity: animation, child: child);
        }
        final bool isIncoming = child.key == ValueKey('onboarding_beat_$_step');
        final double startX = (isIncoming ? 0.08 : -0.08) * _navDirection;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(startX, 0.0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _buildActiveBeat(),
    );

    if (isCameraBeat) {
      return Scaffold(
        backgroundColor: AppColors.cameraBackground,
        body: switcher,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  if (_step == 1 || _step == 3)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: OnboardingStepHeader(
                        currentStep: _step == 1 ? 1 : 3,
                        totalSteps: 3,
                        onBack: () => _goToStep(_step - 1),
                        onSkip: () => _finishOnboarding(openCamera: false),
                      ),
                    ),
                  Expanded(child: switcher),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
