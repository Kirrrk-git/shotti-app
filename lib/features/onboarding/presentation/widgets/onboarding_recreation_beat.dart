import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_arrow_squircle_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/split_compare_preview.dart';

/// Page 1: Interactive before-and-after recreation showcase paired with a
/// satin coral-berry [ClayArchSplit] sheet and step controls.
class OnboardingRecreationBeat extends StatefulWidget {
  const OnboardingRecreationBeat({
    super.key,
    required this.onBack,
    required this.onSkip,
    required this.onNext,
  });

  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  State<OnboardingRecreationBeat> createState() =>
      _OnboardingRecreationBeatState();
}

class _OnboardingRecreationBeatState extends State<OnboardingRecreationBeat> {
  int _activeIndex = 0;
  double _splitFraction = 0.56;

  void _selectCategory(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeIndex = index;
      _splitFraction = 0.56;
    });
  }

  void _updateSplitFromDelta(double dx, double width) {
    if (width <= 0) return;
    setState(() {
      _splitFraction = (_splitFraction + dx / width).clamp(0.06, 0.94);
    });
  }

  void _toggleCompareSnap() {
    HapticFeedback.selectionClick();
    setState(() {
      _splitFraction = _splitFraction < 0.35
          ? 0.56
          : _splitFraction < 0.72
          ? 0.88
          : 0.14;
    });
  }

  IconData _iconForPair(String id) {
    return switch (id) {
      'portrait' => Icons.person_outline_rounded,
      'flatlay' => Icons.local_cafe_outlined,
      'architecture' => Icons.location_city_outlined,
      _ => Icons.flag_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final List<MatchedPhotoPair> pairs = OnboardingShowcaseData.pairs;
    final MatchedPhotoPair activePair = pairs[_activeIndex];
    final TextTheme textTheme = Theme.of(context).textTheme;
    final EdgeInsets safePadding = MediaQuery.paddingOf(context);

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isCompact = constraints.maxHeight <= 680;
                final double previewHeight = isCompact ? 204.0 : 252.0;

                return ClayArchSplit(
                  minTopHeight: isCompact ? 280.0 : 340.0,
                  archRise: isCompact ? 28.0 : 36.0,
                  archGradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.clayLip,
                      AppColors.primary,
                      AppColors.primaryPressed,
                    ],
                  ),
                  rimColor: AppColors.claySpecular.withValues(alpha: 0.72),
                  seamBadge: const SeamLogoBadge(),
                  topChild: Padding(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      isCompact ? 6 : 10,
                      18,
                      isCompact ? 36 : 42,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OnboardingBackButton(onPressed: widget.onBack),
                            OnboardingSkipButton(onPressed: widget.onSkip),
                          ],
                        ),
                        SizedBox(height: isCompact ? 4 : 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(pairs.length, (i) {
                              final MatchedPhotoPair pair = pairs[i];
                              final bool selected = i == _activeIndex;
                              return Padding(
                                padding: EdgeInsets.only(
                                  right: i < pairs.length - 1 ? 8 : 0,
                                ),
                                child: Semantics(
                                  button: true,
                                  selected: selected,
                                  excludeSemantics: true,
                                  label: '${pair.label} matched example',
                                  onTap: () => _selectCategory(i),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => _selectCategory(i),
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusFull,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: AppTheme.minTouchTarget,
                                          minWidth: AppTheme.minTouchTarget,
                                        ),
                                        child: Center(
                                          widthFactor: 1.0,
                                          child: AnimatedContainer(
                                            duration: AppMotion.resolveDuration(
                                              context,
                                              AppMotion.state,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? AppColors.primary
                                                  : AppColors.surface,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppTheme.radiusFull,
                                                  ),
                                              border: Border.all(
                                                color: selected
                                                    ? AppColors.primaryPressed
                                                    : AppColors.divider,
                                                width: 1.4,
                                              ),
                                              boxShadow: selected
                                                  ? const [
                                                      BoxShadow(
                                                        color: AppColors
                                                            .clayWarmShadow,
                                                        blurRadius: 8,
                                                        offset: Offset(0, 3),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  _iconForPair(pair.id),
                                                  size: 16,
                                                  color: selected
                                                      ? Colors.white
                                                      : AppColors.textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  pair.label,
                                                  style: textTheme.labelMedium
                                                      ?.copyWith(
                                                        color: selected
                                                            ? Colors.white
                                                            : AppColors
                                                                  .textPrimary,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                              ],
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
                        ),
                        SizedBox(height: isCompact ? 6 : 10),
                        AnimatedSwitcher(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.transition,
                          ),
                          child: SplitComparePreview(
                            key: ValueKey('recreation_pair_${activePair.id}'),
                            sliderKey: const Key('versatility_compare_slider'),
                            pair: activePair,
                            splitFraction: _splitFraction,
                            height: previewHeight,
                            hintText: activePair.caption,
                            onDragDelta: _updateSplitFromDelta,
                            onTapToggle: _toggleCompareSnap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  bottomChild: Padding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      isCompact ? 6 : 12,
                      24,
                      (isCompact ? 16 : 24) + safePadding.bottom,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.clayBerryInk.withValues(
                              alpha: 0.30,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusFull,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            'Step 01 · Recreate',
                            style: textTheme.labelMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 10 : 14),
                        Text(
                          'Match any angle & pose',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: isCompact ? 6 : 8),
                        Text(
                          'Slide to compare before and after, then pick any vibe as your live camera guide.',
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.94),
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: isCompact ? 14 : 20),
                        ClayArrowSquircleButton(
                          key: const Key('onboarding_recreation_next'),
                          tone: ClaySquircleTone.onCoral,
                          onPressed: widget.onNext,
                        ),
                        SizedBox(height: isCompact ? 12 : 16),
                        ClayStepIndicator(
                          currentIndex: 1,
                          totalCount: 5,
                          activeColor: Colors.white,
                          inactiveColor: Colors.white.withValues(alpha: 0.40),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
