import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

/// Shared icon-matched Blush Studio color constants for onboarding.
const Color kOnboardingPopPink = AppColors.primary;
const Color kOnboardingVibrantPink = AppColors.clayHighlight;
const Color kOnboardingSatinBody = AppColors.clayBody;
const Color kOnboardingInk = AppColors.textPrimary;
const Color kOnboardingMutedInk = AppColors.textSecondary;
const Color kOnboardingSoftSurface = AppColors.surfaceSoft;

/// Calm static rich-pastel ambient backdrop aligned with the Shotti app icon.
///
/// Uses gentle stationary blush and sunlit peach washes with zero continuous
/// animation loops so scrolling, sliders, and shutters stay crisp on 8 GB devices.
class OnboardingPastelAtmosphere extends StatelessWidget {
  const OnboardingPastelAtmosphere({super.key, this.pageProgress = 0.0});

  final double pageProgress;

  @override
  Widget build(BuildContext context) {
    final double warmMix = (pageProgress / 2.0).clamp(0.0, 1.0);
    final Color topTint = Color.lerp(
      AppColors.pastelWashTop,
      AppColors.pastelWashWarm,
      warmMix * 0.35,
    )!;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.74, -0.78),
                  radius: 1.08,
                  colors: [
                    topTint.withValues(alpha: 0.68),
                    AppColors.roseTint.withValues(alpha: 0.34),
                    AppColors.background.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.82, 0.72),
                  radius: 1.05,
                  colors: [
                    AppColors.pastelWashWarm.withValues(alpha: 0.62),
                    AppColors.primaryTint.withValues(alpha: 0.18),
                    AppColors.background.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.46, 1.0],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Top brand header + accessible Skip control for onboarding.
class OnboardingTopChrome extends StatelessWidget {
  const OnboardingTopChrome({
    super.key,
    required this.onSkip,
    this.showSkip = true,
  });

  final VoidCallback onSkip;
  final bool showSkip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Semantics(
          header: true,
          label: 'Shotti',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('onboarding_brand_emblem'),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: AppColors.primaryTint,
                  border: Border.all(
                    color: AppColors.blushBorder.withValues(alpha: 0.8),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.clayWarmShadow,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/brand/shotti_app_icon.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.camera_alt_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'shotti',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        if (showSkip)
          Semantics(
            button: true,
            label: 'Skip onboarding',
            child: InkWell(
              key: const Key('onboarding_skip_button'),
              onTap: onSkip,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                constraints: const BoxConstraints(minWidth: 56, minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.studioBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Skip',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
        else
          const SizedBox(height: 44),
      ],
    );
  }
}

/// Editorial headline + concise subcopy styled for narrow mobile screens.
class OnboardingEditorialCopy extends StatelessWidget {
  const OnboardingEditorialCopy({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.headlineMedium?.copyWith(
            color: kOnboardingInk,
            fontSize: 22,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: kOnboardingMutedInk,
              fontSize: 13.5,
              height: 1.32,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Beat 0: Interactive before/after split reveal comparing reference & recreation.
class OnboardingCompareStage extends StatefulWidget {
  const OnboardingCompareStage({super.key});

  @override
  State<OnboardingCompareStage> createState() => _OnboardingCompareStageState();
}

class _OnboardingCompareStageState extends State<OnboardingCompareStage> {
  double _split = 0.52;

  MatchedPhotoPair get _pair => OnboardingShowcaseData.pairs.first;

  void _updateFromLocalPosition(Offset localPosition, double width) {
    if (width <= 0) return;
    setState(() {
      _split = (localPosition.dx / width).clamp(0.14, 0.86);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 340.0;
        final double maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final double cardHeight = math.min(maxHeight, 360.0);
        final double cardWidth = math.min(maxWidth, cardHeight * 0.78);

        return Center(
          child: SizedBox(
            width: cardWidth,
            height: cardHeight,
            child: Semantics(
              label: 'Interactive comparison between reference photo and recreated shot',
              child: GestureDetector(
                key: const Key('onboarding_compare_stage'),
                onHorizontalDragUpdate: (details) =>
                    _updateFromLocalPosition(details.localPosition, cardWidth),
                onTapDown: (details) =>
                    _updateFromLocalPosition(details.localPosition, cardWidth),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.studioBorder,
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.clayWarmShadow,
                        blurRadius: 22,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          _pair.recreatedAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.surfaceWarm,
                            child: Center(
                              child: Icon(
                                Icons.camera_alt_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        ClipRect(
                          clipper: _CurtainClipper(fraction: _split),
                          child: Image.asset(
                            _pair.referenceAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppColors.primaryTint,
                              child: Center(
                                child: Icon(
                                  Icons.photo_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Positioned(
                          left: 10,
                          top: 10,
                          child: _StageBadgePill(
                            label: 'REF',
                            color: AppColors.primary,
                          ),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: _StageBadgePill(
                            label: 'SHOT',
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.84,
                            ),
                          ),
                        ),
                        Positioned(
                          left: (cardWidth - 12) * _split - 1,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 2,
                            color: Colors.white.withValues(alpha: 0.94),
                          ),
                        ),
                        Positioned(
                          left: (cardWidth - 12) * _split - 15,
                          top: (cardHeight - 12) * 0.5 - 15,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.clayHighlight,
                                  AppColors.clayBody,
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white,
                                width: 2.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.clayWarmShadow,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.compare_arrows_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Drag to compare',
                                style: textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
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
          ),
        );
      },
    );
  }
}

/// Beat 1: Interactive mini-guide teaching Ghost vs Outline, opacity, and clean capture.
class OnboardingMiniGuideStage extends StatefulWidget {
  const OnboardingMiniGuideStage({super.key});

  @override
  State<OnboardingMiniGuideStage> createState() =>
      _OnboardingMiniGuideStageState();
}

class _OnboardingMiniGuideStageState extends State<OnboardingMiniGuideStage> {
  bool _isOutlineMode = false;
  double _opacity = 0.48;
  bool _isFlashing = false;
  bool _hasCapturedSample = false;

  MatchedPhotoPair get _pair => OnboardingShowcaseData.pairs[1];

  Future<void> _triggerMiniShutter() async {
    final bool reduce = AppMotion.reduceMotion(context);
    if (!reduce) {
      setState(() {
        _isFlashing = true;
        _hasCapturedSample = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      setState(() => _isFlashing = false);
      return;
    }
    setState(() => _hasCapturedSample = true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const Key('onboarding_mini_guide_stage'),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.studioBorder, width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.clayWarmShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    _pair.recreatedAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.surfaceWarm),
                  ),
                  if (_isOutlineMode)
                    CustomPaint(
                      painter: _MiniGuideOutlinePainter(opacity: _opacity),
                      child: Center(
                        child: Opacity(
                          opacity: (_opacity * 0.55).clamp(0.1, 0.55),
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.clayHighlight,
                                width: 2.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Opacity(
                      opacity: _opacity,
                      child: Image.asset(
                        _pair.referenceAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.primaryTint),
                      ),
                    ),
                  if (_isFlashing) const ColoredBox(color: Color(0xCCFFFFFF)),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: _StageBadgePill(
                      label: _isOutlineMode ? 'OUTLINE' : 'GHOST',
                      color: AppColors.textPrimary.withValues(alpha: 0.78),
                    ),
                  ),
                  if (_hasCapturedSample)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.86,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 13,
                                color: AppColors.studioMint,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Saved clean · Guide stays off your photo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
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
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _MiniModeChip(
                key: const Key('onboarding_guide_mode_ghost'),
                label: 'Ghost',
                selected: !_isOutlineMode,
                onTap: () => setState(() => _isOutlineMode = false),
              ),
              const SizedBox(width: 6),
              _MiniModeChip(
                key: const Key('onboarding_guide_mode_outline'),
                label: 'Outline',
                selected: _isOutlineMode,
                onTap: () => setState(() => _isOutlineMode = true),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: AppColors.clayHighlight,
                    inactiveTrackColor: AppColors.primaryTint,
                    thumbColor: AppColors.primary,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 7,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                  ),
                  child: Slider(
                    key: const Key('onboarding_guide_opacity_slider'),
                    value: _opacity,
                    min: 0.15,
                    max: 0.85,
                    onChanged: (value) => setState(() => _opacity = value),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Test clean capture shutter',
                child: InkWell(
                  key: const Key('onboarding_mini_shutter'),
                  onTap: _triggerMiniShutter,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.clayHighlight, AppColors.clayLip],
                      ),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.clayWarmShadow,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Beat 2: Actionable first-session start with 3 clear choices.
class OnboardingActionStartStage extends StatelessWidget {
  const OnboardingActionStartStage({
    super.key,
    required this.isBusy,
    required this.onPickPhoto,
    required this.onTrySample,
    required this.onOpenStudio,
  });

  final bool isBusy;
  final VoidCallback onPickPhoto;
  final VoidCallback onTrySample;
  final VoidCallback onOpenStudio;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isTightHeight =
            constraints.maxHeight.isFinite && constraints.maxHeight < 290;

        return SingleChildScrollView(
          key: const Key('onboarding_action_start_stage'),
          physics: const BouncingScrollPhysics(),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(isTightHeight ? 12 : 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.studioBorder, width: 1.1),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.clayWarmShadow,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isTightHeight ? 52 : 64,
                  height: isTightHeight ? 52 : 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: AppColors.primaryTint,
                    border: Border.all(color: AppColors.blushBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/brand/shotti_app_icon.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                SizedBox(height: isTightHeight ? 8 : 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Ready for your first take',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(height: isTightHeight ? 10 : 14),
                AppButton(
                  key: const Key('onboarding_pick_photo_cta'),
                  label: 'Pick a Photo',
                  icon: Icons.photo_library_outlined,
                  isFullWidth: true,
                  isLoading: isBusy,
                  onPressed: isBusy ? null : onPickPhoto,
                ),
                const SizedBox(height: 8),
                AppButton(
                  key: const Key('onboarding_try_sample_cta'),
                  label: 'Try a Sample',
                  icon: Icons.auto_awesome_outlined,
                  variant: AppButtonVariant.secondary,
                  isFullWidth: true,
                  onPressed: isBusy ? null : onTrySample,
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    key: const Key('onboarding_open_studio_cta'),
                    onPressed: isBusy ? null : onOpenStudio,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      foregroundColor: AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: Text(
                      'Open Studio',
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Bottom navigation bar for onboarding Beats 0-1 (progress dots + Next CTA).
class OnboardingBottomMorphBar extends StatelessWidget {
  const OnboardingBottomMorphBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onNext,
    required this.onSelectPage,
  });

  final int currentPage;
  final int totalPages;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final bool isLast = currentPage >= totalPages - 1;

    return Row(
      children: [
        OnboardingBreadcrumbDots(
          count: totalPages,
          activeIndex: currentPage,
          onSelect: onSelectPage,
        ),
        const Spacer(),
        if (!isLast)
          AppButton(
            key: const Key('onboarding_primary_cta'),
            label: 'Next',
            icon: Icons.arrow_forward_rounded,
            onPressed: onNext,
          ),
      ],
    );
  }
}

/// Interactive step dot indicator sized to 3 onboarding beats.
class OnboardingBreadcrumbDots extends StatelessWidget {
  const OnboardingBreadcrumbDots({
    super.key,
    required this.count,
    required this.activeIndex,
    required this.onSelect,
  });

  final int count;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(count, (index) {
        final bool active = index == activeIndex;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              width: active ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.blushBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _StageBadgePill extends StatelessWidget {
  const _StageBadgePill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _MiniModeChip extends StatelessWidget {
  const _MiniModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTint : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.studioBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: selected ? AppColors.primary : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MiniGuideOutlinePainter extends CustomPainter {
  const _MiniGuideOutlinePainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = Colors.white.withValues(
        alpha: (opacity + 0.12).clamp(0.15, 0.9),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final double thirdW = size.width / 3;
    final double thirdH = size.height / 3;

    canvas.drawLine(
      Offset(thirdW, 10),
      Offset(thirdW, size.height - 10),
      stroke,
    );
    canvas.drawLine(
      Offset(thirdW * 2, 10),
      Offset(thirdW * 2, size.height - 10),
      stroke,
    );
    canvas.drawLine(
      Offset(10, thirdH),
      Offset(size.width - 10, thirdH),
      stroke,
    );
    canvas.drawLine(
      Offset(10, thirdH * 2),
      Offset(size.width - 10, thirdH * 2),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniGuideOutlinePainter oldDelegate) {
    return oldDelegate.opacity != opacity;
  }
}

class _CurtainClipper extends CustomClipper<Rect> {
  const _CurtainClipper({required this.fraction});

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * fraction, size.height);
  }

  @override
  bool shouldReclip(covariant _CurtainClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}
