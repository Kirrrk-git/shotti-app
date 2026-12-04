import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Top progress bar for onboarding with Duolingo-style glossy progress rail,
/// crisp back navigation, tabular step pill, and accessible `Skip` action.
class OnboardingStepHeader extends StatelessWidget {
  const OnboardingStepHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.onBack,
    required this.onSkip,
  });

  /// 1-based step index for learning beats (`1..totalSteps`).
  final int currentStep;
  final int totalSteps;
  final VoidCallback? onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final double ratio = totalSteps <= 0
        ? 1.0
        : (currentStep / totalSteps).clamp(0.0, 1.0);
    final Duration duration = AppMotion.resolveDuration(
      context,
      AppMotion.transition,
    );

    return Row(
      children: [
        if (onBack != null)
          Semantics(
            button: true,
            label: 'Back',
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onBack!.call();
              },
              borderRadius: BorderRadius.circular(999),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.divider, width: 1.5),
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          const SizedBox(width: 12),
        const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            label: 'Step $currentStep of $totalSteps',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double targetWidth = (constraints.maxWidth * ratio).clamp(
                  20.0,
                  constraints.maxWidth,
                );
                return Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppMotion.easeOutExpo,
                      width: targetWidth,
                      height: 14,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryVibrant],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(6, 2.5, 6, 0),
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.divider),
          ),
          child: Text(
            '$currentStep/$totalSteps',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          height: 48,
          child: TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              onSkip();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(48, 48),
            ),
            child: const Text('Skip'),
          ),
        ),
      ],
    );
  }
}
