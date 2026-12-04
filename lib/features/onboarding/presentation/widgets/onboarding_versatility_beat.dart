import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/coach_bubble_header.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/split_compare_preview.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/tactile_3d_button.dart';

/// Beat 2: Versatility showcase featuring interactive split-slider previews
/// where users can slide across real layout-matched pairs to reveal the
/// recreated shot underneath.
class OnboardingVersatilityBeat extends StatefulWidget {
  const OnboardingVersatilityBeat({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  State<OnboardingVersatilityBeat> createState() =>
      _OnboardingVersatilityBeatState();
}

class _OnboardingVersatilityBeatState extends State<OnboardingVersatilityBeat> {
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

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CoachBubbleHeader(
                  pose: ShottiPose.poseHeartful,
                  title: 'Match any style',
                  subtitle: activePair.caption,
                ),
                const SizedBox(height: 12),
                // Crisp style switcher pills (browse freely without locking choice)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(pairs.length, (i) {
                      final pair = pairs[i];
                      final bool selected = i == _activeIndex;
                      return Padding(
                        padding: EdgeInsets.only(
                          right: i < pairs.length - 1 ? 8 : 0,
                        ),
                        child: Semantics(
                          button: true,
                          selected: selected,
                          label: '${pair.label} matched example',
                          child: InkWell(
                            onTap: () => _selectCategory(i),
                            borderRadius: BorderRadius.circular(999),
                            child: AnimatedContainer(
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              constraints: const BoxConstraints(minHeight: 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primaryPressed
                                      : AppColors.divider,
                                  width: 1.4,
                                ),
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
                                    style: textTheme.labelMedium?.copyWith(
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: AppMotion.resolveDuration(
                    context,
                    AppMotion.transition,
                  ),
                  child: SplitComparePreview(
                    key: ValueKey('versatility_pair_${activePair.id}'),
                    sliderKey: const Key('versatility_compare_slider'),
                    pair: activePair,
                    splitFraction: _splitFraction,
                    height: 256,
                    hintText: 'Slide to reveal recreated photo',
                    onDragDelta: _updateSplitFromDelta,
                    onTapToggle: _toggleCompareSnap,
                  ),
                ),
                const SizedBox(height: 8),
                // Synced tactile scrubber slider below preview
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Reference',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            activeTrackColor: AppColors.primary,
                            inactiveTrackColor: AppColors.divider,
                            thumbColor: AppColors.primaryVibrant,
                            overlayColor: AppColors.primaryTint,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8,
                            ),
                          ),
                          child: Slider(
                            key: const Key('versatility_scrub_slider'),
                            value: _splitFraction.clamp(0.06, 0.94),
                            min: 0.06,
                            max: 0.94,
                            onChanged: (value) {
                              setState(() => _splitFraction = value);
                            },
                          ),
                        ),
                      ),
                      Text(
                        'Recreated',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Tactile3DButton(
            label: 'Continue',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: widget.onContinue,
          ),
        ),
      ],
    );
  }
}
