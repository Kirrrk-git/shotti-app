import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';

class _ShotStyleOption {
  const _ShotStyleOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.sampleIndex,
    required this.accentColor,
    required this.isCollage,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final int sampleIndex;
  final Color accentColor;
  final bool isCollage;
}

const List<_ShotStyleOption> _shotStyles = [
  _ShotStyleOption(
    id: 'portrait',
    title: 'Portraits & Poses',
    subtitle: 'Framing & posture',
    icon: Icons.face_retouching_natural_rounded,
    sampleIndex: 0,
    accentColor: AppColors.primary,
    isCollage: false,
  ),
  _ShotStyleOption(
    id: 'flatlay',
    title: 'Coffee & Flat-Lays',
    subtitle: 'Overhead tabletop',
    icon: Icons.local_cafe_rounded,
    sampleIndex: 1,
    accentColor: AppColors.warning,
    isCollage: false,
  ),
  _ShotStyleOption(
    id: 'architecture',
    title: 'Travel & Street',
    subtitle: 'Lines & symmetry',
    icon: Icons.location_city_rounded,
    sampleIndex: 2,
    accentColor: AppColors.success,
    isCollage: false,
  ),
  _ShotStyleOption(
    id: 'everything',
    title: 'A bit of everything',
    subtitle: 'Versatile golden hour',
    icon: Icons.auto_awesome_rounded,
    sampleIndex: 0,
    accentColor: AppColors.coralVibrant,
    isCollage: true,
  ),
];

/// Duolingo-inspired kinetic photo studio onboarding for Shotti.
///
/// Leads users straight into hands-on moments:
/// 1. Tactile visual lookbook contact-sheet picker.
/// 2. Live scene blend + drag sandbox with Ghost / Outline and precision fader.
/// 3. Animated optical spirit-level reticle + two-layer clean save diagram.
/// 4. Personalized Shot Pass launch ready card.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 4;

  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Step 1: photographic style
  String _selectedStyleId = 'portrait';

  // Step 2: live interactive scene + draggable ghost fader
  double _demoOpacity = 0.45;
  OverlayDisplayMode _demoMode = OverlayDisplayMode.ghost;
  Offset _demoGuideOffset = Offset.zero;
  bool _hasInteractedWithFader = false;

  // Step 3: animated optical horizon reticle
  double _demoTiltDegrees = 6.5;
  bool _demoShowGrid = true;

  bool _isFinishing = false;

  SampleReferenceItem get _chosenSample {
    final option = _shotStyles.firstWhere(
      (s) => s.id == _selectedStyleId,
      orElse: () => _shotStyles.first,
    );
    return SampleReferenceService.samples[option.sampleIndex];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    HapticFeedback.selectionClick();
    setState(() => _currentStep = step);
    _pageController.animateToPage(
      step,
      duration: AppMotion.resolveDuration(context, AppMotion.transition),
      curve: AppMotion.easeOutExpo,
    );
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _goToStep(_currentStep + 1);
    } else {
      _finishAndOpenCamera();
    }
  }

  Future<void> _skipToHome() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    HapticFeedback.selectionClick();
    await ref
        .read(onboardingPreferencesProvider)
        .markCompleted(shotStyleId: _selectedStyleId);
    if (mounted) {
      context.go('/home');
    }
  }

  Future<void> _finishAndOpenCamera() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    HapticFeedback.mediumImpact();

    await ref
        .read(onboardingPreferencesProvider)
        .markCompleted(shotStyleId: _selectedStyleId);

    try {
      await ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(_chosenSample);
      ref.read(cameraControllerProvider.notifier).setOpacity(_demoOpacity);
      ref.read(cameraControllerProvider.notifier).setDisplayMode(_demoMode);
    } catch (_) {
      // Safe fallback: camera opens cleanly even if sample pre-caching fails
    }

    if (mounted) {
      context.go('/home');
      context.push('/capture');
    }
  }

  ShottiPose _mascotPoseForStep(int step) {
    switch (step) {
      case 0:
        return ShottiPose.poseHappyWave;
      case 1:
        return ShottiPose.actOpacity;
      case 2:
        return ShottiPose.posePeekaboo;
      case 3:
      default:
        return ShottiPose.actNailedIt;
    }
  }

  String _resolveCoachMessage() {
    switch (_currentStep) {
      case 0:
        return 'What vibe should we frame first? Tap a shot to try it live.';
      case 1:
        return _hasInteractedWithFader
            ? 'Nice touch! Switch to Outline for crisp contour tracing anytime.'
            : 'Drag the photo or slide the dial to trace over the scene.';
      case 2:
        return _demoTiltDegrees.abs() <= 1.5
            ? 'Locked on level! Your guide overlay never prints on saved shots.'
            : 'Tap "Snap level" to watch the optical horizon line up true.';
      case 3:
      default:
        return 'Your studio pass is ready. Let’s frame your first shot!';
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_currentStep + 1) / _totalSteps;
    final duration = AppMotion.resolveDuration(context, AppMotion.transition);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Duolingo-style navigation & spring progress pill
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space12,
                AppTheme.space12,
                AppTheme.space16,
                AppTheme.space4,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppTheme.minTouchTarget,
                    height: AppTheme.minTouchTarget,
                    child: _currentStep > 0
                        ? AppIconButton(
                            icon: Icons.arrow_back_rounded,
                            semanticLabel: 'Previous step',
                            onPressed: () => _goToStep(_currentStep - 1),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppTheme.space4),
                  Expanded(
                    child: Semantics(
                      label:
                          'Onboarding step ${_currentStep + 1} of $_totalSteps',
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AnimatedFractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress,
                          duration: duration,
                          curve: AppMotion.easeOutExpo,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFull,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Text(
                    '${_currentStep + 1}/$_totalSteps',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                  const SizedBox(width: AppTheme.space4),
                  TextButton(
                    onPressed: _isFinishing ? null : _skipToHome,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),

            // Kinetic Shotti Coach Header with speech bubble tail
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space20,
                AppTheme.space4,
                AppTheme.space20,
                AppTheme.space8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ShottiMascot.state(
                    _mascotPoseForStep(_currentStep),
                    size: 52,
                    animate: true,
                    glow: false,
                  ),
                  const SizedBox(width: AppTheme.space12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space16,
                        vertical: AppTheme.space12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(AppTheme.radiusLarge),
                          bottomLeft: Radius.circular(AppTheme.radiusLarge),
                          bottomRight: Radius.circular(AppTheme.radiusLarge),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.05,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.state,
                        ),
                        child: Text(
                          _resolveCoachMessage(),
                          key: ValueKey(
                            'msg_$_currentStep-$_hasInteractedWithFader-${_demoTiltDegrees.abs() <= 1.5}',
                          ),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Interactive Studio Steps
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentStep = idx),
                children: [
                  _buildStylePickerStep(context),
                  _buildInteractiveFaderStep(context),
                  _buildFramingAndPrivacyStep(context),
                  _buildReadyStep(context),
                ],
              ),
            ),

            // Bottom Primary CTA Dock
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space20,
                AppTheme.space8,
                AppTheme.space20,
                AppTheme.space16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: _currentStep == _totalSteps - 1
                        ? 'Open camera with guide'
                        : 'Continue',
                    icon: _currentStep == _totalSteps - 1
                        ? Icons.camera_alt_rounded
                        : Icons.arrow_forward_rounded,
                    isFullWidth: true,
                    isLoading: _isFinishing,
                    onPressed: _nextStep,
                  ),
                  if (_currentStep == _totalSteps - 1) ...[
                    const SizedBox(height: AppTheme.space4),
                    TextButton(
                      onPressed: _isFinishing ? null : _skipToHome,
                      child: const Text('Explore studio home instead'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStylePickerStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space20,
        vertical: AppTheme.space8,
      ),
      children: [
        Text(
          'Pick your creative focus',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: AppTheme.space4),
        Text(
          'Each style queues up a matching studio reference.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.space16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildLookbookOptionCard(context, _shotStyles[0])),
            const SizedBox(width: AppTheme.space12),
            Expanded(child: _buildLookbookOptionCard(context, _shotStyles[1])),
          ],
        ),
        const SizedBox(height: AppTheme.space12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildLookbookOptionCard(context, _shotStyles[2])),
            const SizedBox(width: AppTheme.space12),
            Expanded(child: _buildLookbookOptionCard(context, _shotStyles[3])),
          ],
        ),
      ],
    );
  }

  Widget _buildLookbookOptionCard(
    BuildContext context,
    _ShotStyleOption option,
  ) {
    final isSelected = _selectedStyleId == option.id;
    final sample = SampleReferenceService.samples[option.sampleIndex];
    final duration = AppMotion.resolveDuration(context, AppMotion.state);

    return SpringPressable(
      pressedScale: 0.96,
      enableHaptic: true,
      onTap: () => setState(() => _selectedStyleId = option.id),
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.easeOutExpo,
        height: 178,
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (option.isCollage)
              const _EverythingCollageVisual()
            else
              Image.asset(sample.assetPath, fit: BoxFit.cover, cacheWidth: 360),

            // Bottom gradient scrim for legible white text
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1.0],
                  colors: [Colors.transparent, Color(0xCC121216)],
                ),
              ),
            ),

            // Top-left category glyph badge
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                ),
                child: Icon(option.icon, size: 16, color: option.accentColor),
              ),
            ),

            // Top-right animated check mark badge
            Positioned(
              top: 10,
              right: 10,
              child: AnimatedScale(
                scale: isSelected ? 1.0 : 0.78,
                duration: duration,
                curve: AppMotion.easeOutExpo,
                child: AnimatedContainer(
                  duration: duration,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.primary
                        : Colors.black.withValues(alpha: 0.35),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
            ),

            // Bottom editorial caption
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    option.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveFaderStep(BuildContext context) {
    final sample = _chosenSample;
    final pct = (_demoOpacity * 100).round();

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space20,
        vertical: AppTheme.space8,
      ),
      children: [
        Text(
          'Blend your guide live',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: AppTheme.space4),
        Text(
          'Slide opacity, test Outline mode, or drag the photo right here.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.space16),

        // Interactive camera housing with warm simulated scene backdrop
        Container(
          decoration: BoxDecoration(
            color: AppColors.cameraBackground,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.13),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppTheme.space12),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                child: SizedBox(
                  height: 224,
                  width: double.infinity,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        _demoGuideOffset = Offset(
                          (_demoGuideOffset.dx + details.delta.dx).clamp(
                            -48.0,
                            48.0,
                          ),
                          (_demoGuideOffset.dy + details.delta.dy).clamp(
                            -36.0,
                            36.0,
                          ),
                        );
                        _hasInteractedWithFader = true;
                      });
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Warm natural studio scene (sunset window + horizon depth)
                        CustomPaint(painter: _WarmStudioBackdropPainter()),

                        // Draggable translucent or Outline reference guide
                        Transform.translate(
                          offset: _demoGuideOffset,
                          child: Opacity(
                            opacity: _demoOpacity.clamp(0.1, 1.0),
                            child: _demoMode == OverlayDisplayMode.outline
                                ? ColorFiltered(
                                    colorFilter: const ColorFilter.matrix(
                                      <double>[
                                        0.24,
                                        0.24,
                                        0.24,
                                        0,
                                        125,
                                        0.24,
                                        0.24,
                                        0.24,
                                        0,
                                        125,
                                        0.24,
                                        0.24,
                                        0.24,
                                        0,
                                        125,
                                        0,
                                        0,
                                        0,
                                        0.78,
                                        0,
                                      ],
                                    ),
                                    child: Image.asset(
                                      sample.assetPath,
                                      fit: BoxFit.cover,
                                      cacheWidth: 480,
                                    ),
                                  )
                                : Image.asset(
                                    sample.assetPath,
                                    fit: BoxFit.cover,
                                    cacheWidth: 480,
                                  ),
                          ),
                        ),

                        // Crisp reticle framing overlay
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _ViewfinderCornerPainter(),
                          ),
                        ),

                        // Top-left live status badge
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFull,
                              ),
                            ),
                            child: Text(
                              '${_demoMode.label} • $pct%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                            ),
                          ),
                        ),

                        // Re-center pill if user dragged photo away
                        if (_demoGuideOffset != Offset.zero)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _demoGuideOffset = Offset.zero);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.coralVibrant.withValues(
                                    alpha: 0.88,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusFull,
                                  ),
                                ),
                                child: const Text(
                                  'Center',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Subtle bottom interactive drag prompt
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFull,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.open_with_rounded,
                                  size: 12,
                                  color: Colors.white70,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Drag frame',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space12),

              // Mode toggle + Opacity slider
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.cameraSurfaceElevated,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: OverlayDisplayMode.values.map((mode) {
                        final active = _demoMode == mode;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _demoMode = mode;
                              _hasInteractedWithFader = true;
                            });
                          },
                          child: AnimatedContainer(
                            duration: AppMotion.resolveDuration(
                              context,
                              AppMotion.state,
                            ),
                            curve: AppMotion.easeOutExpo,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: active ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFull,
                              ),
                            ),
                            child: Text(
                              mode.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: active
                                    ? AppColors.textPrimary
                                    : Colors.white70,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.coralVibrant,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                        trackHeight: 4,
                      ),
                      child: Slider(
                        key: const Key('onboarding_opacity_slider'),
                        value: _demoOpacity,
                        min: 0.10,
                        max: 1.0,
                        onChanged: (value) {
                          setState(() {
                            _demoOpacity = value;
                            _hasInteractedWithFader = true;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),

              // Precision camera dial measurement ticks
              Padding(
                padding: const EdgeInsets.only(left: 128, right: 14, bottom: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    13,
                    (i) => Container(
                      width: 1.2,
                      height: i % 3 == 0 ? 6 : 3,
                      color: i % 3 == 0 ? Colors.white38 : Colors.white12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFramingAndPrivacyStep(BuildContext context) {
    final isLevel = _demoTiltDegrees.abs() <= 1.5;

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space20,
        vertical: AppTheme.space8,
      ),
      children: [
        Text(
          'Level shots, clean saves',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: AppTheme.space4),
        Text(
          'Optical tilt assist keeps horizons straight without altering your photo.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.space16),

        // Optical Spirit-Level Reticle Sandbox
        Container(
          padding: const EdgeInsets.all(AppTheme.space16),
          decoration: BoxDecoration(
            color: AppColors.cameraBackground,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 132,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_demoShowGrid)
                      CustomPaint(
                        size: const Size(double.infinity, 132),
                        painter: _MiniGridPainter(),
                      ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: _demoTiltDegrees),
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.transition,
                      ),
                      curve: AppMotion.easeOutExpo,
                      builder: (context, animatedTilt, _) {
                        return CustomPaint(
                          size: const Size(220, 120),
                          painter: _OpticalHorizonDialPainter(
                            tiltDegrees: animatedTilt,
                            isLevel: animatedTilt.abs() <= 1.5,
                          ),
                        );
                      },
                    ),
                    Positioned(
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isLevel
                              ? AppColors.studioMint.withValues(alpha: 0.22)
                              : Colors.white12,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                          border: Border.all(
                            color: isLevel
                                ? AppColors.studioMint
                                : Colors.white24,
                          ),
                        ),
                        child: Text(
                          isLevel
                              ? 'LEVEL 0.0°'
                              : '${_demoTiltDegrees.toStringAsFixed(1)}° TILT',
                          style: TextStyle(
                            color: isLevel
                                ? AppColors.studioMint
                                : Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        _demoShowGrid
                            ? Icons.grid_on_rounded
                            : Icons.grid_off_rounded,
                        size: 16,
                      ),
                      label: Text(_demoShowGrid ? 'Grid On' : 'Grid Off'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: AppColors.cameraSurfaceElevated,
                        side: const BorderSide(color: AppColors.cameraDivider),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _demoShowGrid = !_demoShowGrid);
                      },
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: FilledButton.icon(
                      icon: Icon(
                        isLevel
                            ? Icons.check_circle_rounded
                            : Icons.balance_rounded,
                        size: 16,
                      ),
                      label: Text(isLevel ? 'Snapped' : 'Snap level'),
                      style: FilledButton.styleFrom(
                        backgroundColor: isLevel
                            ? AppColors.success
                            : AppColors.coralVibrant,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _demoTiltDegrees = isLevel ? 6.5 : 0.0;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.space16),

        // Visual Two-Layer Separation Diagram: Ghost Guide vs. Clean Saved Photo
        Container(
          padding: const EdgeInsets.all(AppTheme.space16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D19181C),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Mini visual stack showing overlay hovering separate from print
              SizedBox(
                width: 72,
                height: 66,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 6,
                      child: Transform.rotate(
                        angle: -0.09,
                        child: Container(
                          width: 44,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.45),
                              width: 1.4,
                            ),
                          ),
                          child: const Icon(
                            Icons.layers_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Transform.rotate(
                        angle: 0.06,
                        child: Container(
                          width: 46,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.12,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_rounded,
                                size: 20,
                                color: AppColors.success,
                              ),
                              SizedBox(height: 2),
                              Text(
                                'CLEAN',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clean captures, local-first',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Guides float above the viewfinder only and stay on-device until you choose to export.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReadyStep(BuildContext context) {
    final sample = _chosenSample;
    final pct = (_demoOpacity * 100).round();

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space20,
        vertical: AppTheme.space8,
      ),
      children: [
        Text(
          'Your first guide is ready',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: AppTheme.space4),
        Text(
          'No sign-up needed. Open the camera with your studio preset.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.space20),

        // Tactile Physical Print Pass Card
        Transform.rotate(
          angle: -0.012,
          child: Container(
            padding: const EdgeInsets.all(AppTheme.space16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.11),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      child: SizedBox(
                        height: 170,
                        width: double.infinity,
                        child: Image.asset(
                          sample.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 480,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(painter: _ViewfinderCornerPainter()),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        child: Text(
                          sample.category,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        child: Text(
                          '${_demoMode.label} • $pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.space12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sample.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sample.tips,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.successTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_enhance_rounded,
                        size: 20,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EverythingCollageVisual extends StatelessWidget {
  const _EverythingCollageVisual();

  @override
  Widget build(BuildContext context) {
    final samples = SampleReferenceService.samples;
    return Container(
      color: AppColors.surfaceSoft,
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 46),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-26, 6),
            child: Transform.rotate(
              angle: -0.14,
              child: _MiniCollageTile(assetPath: samples[1].assetPath),
            ),
          ),
          Transform.translate(
            offset: const Offset(26, 6),
            child: Transform.rotate(
              angle: 0.14,
              child: _MiniCollageTile(assetPath: samples[2].assetPath),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: _MiniCollageTile(assetPath: samples[0].assetPath),
          ),
        ],
      ),
    );
  }
}

class _MiniCollageTile extends StatelessWidget {
  const _MiniCollageTile({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 84,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.13),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Image.asset(assetPath, fit: BoxFit.cover, cacheWidth: 160),
      ),
    );
  }
}

class _WarmStudioBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Rich warm ambient sunlit room tones mimicking a real camera view
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF42362C), Color(0xFF282423), Color(0xFF1A1B20)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle tabletop / horizon plane
    final surfacePaint = Paint()
      ..color = AppColors.sunbeam.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.32),
      surfacePaint,
    );

    // Soft window sunlight glow in upper right
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.65, -0.55),
        radius: 0.9,
        colors: [
          AppColors.sunbeam.withValues(alpha: 0.33),
          AppColors.coralVibrant.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glowPaint);

    // Faint framing circles in the room background
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.46),
      math.min(size.width, size.height) * 0.28,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OpticalHorizonDialPainter extends CustomPainter {
  const _OpticalHorizonDialPainter({
    required this.tiltDegrees,
    required this.isLevel,
  });

  final double tiltDegrees;
  final bool isLevel;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.46);
    final radius = 44.0;
    final activeColor = isLevel ? AppColors.studioMint : Colors.white;

    // Outer optical calibration ring
    final ringPaint = Paint()
      ..color = activeColor.withValues(alpha: isLevel ? 0.65 : 0.25)
      ..strokeWidth = isLevel ? 2.0 : 1.3
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, ringPaint);

    // Top/bottom fixed cardinal ticks
    final tickPaint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - radius - 10, center.dy),
      Offset(center.dx - radius - 2, center.dy),
      tickPaint,
    );
    canvas.drawLine(
      Offset(center.dx + radius + 2, center.dy),
      Offset(center.dx + radius + 10, center.dy),
      tickPaint,
    );

    // Center spirit dot
    canvas.drawCircle(
      center,
      isLevel ? 4.5 : 3.5,
      Paint()..color = activeColor,
    );

    // Rotating artificial horizon bars
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-tiltDegrees * 0.0174533);

    final wingPaint = Paint()
      ..color = activeColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(const Offset(-72, 0), const Offset(-20, 0), wingPaint);
    canvas.drawLine(const Offset(20, 0), const Offset(72, 0), wingPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OpticalHorizonDialPainter oldDelegate) {
    return oldDelegate.tiltDegrees != tiltDegrees ||
        oldDelegate.isLevel != isLevel;
  }
}

class _ViewfinderCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const m = 14.0;
    const len = 16.0;

    canvas.drawLine(const Offset(m, m), const Offset(m + len, m), paint);
    canvas.drawLine(const Offset(m, m), const Offset(m, m + len), paint);

    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m - len, m),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m, m + len),
      paint,
    );

    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m + len, size.height - m),
      paint,
    );
    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m, size.height - m - len),
      paint,
    );

    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m - len, size.height - m),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m, size.height - m - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
