import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';

/// Shared soft radial `#FFE0F1` blush wash anchored at the top of light
/// onboarding beats (`Intro`, `Social Studio`, and `Finale`).
class OnboardingBlushHalo extends StatelessWidget {
  const OnboardingBlushHalo({
    super.key,
    this.topOffset = -40.0,
    this.height = 360.0,
    this.center = const Alignment(0, -0.1),
    this.radius = 0.85,
  });

  final double topOffset;
  final double height;
  final AlignmentGeometry center;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: topOffset,
      left: 0,
      right: 0,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: center,
              radius: radius,
              colors: [
                AppColors.clayBlushBg,
                AppColors.clayBlushBg.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Accessible `48x48` circular back button shared across onboarding beats.
class OnboardingBackButton extends StatelessWidget {
  const OnboardingBackButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  void _handleTap() {
    HapticFeedback.selectionClick();
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: 'Back',
      onTap: onPressed == null ? null : _handleTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed == null ? null : _handleTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            child: const SizedBox(
              width: AppTheme.minTouchTarget,
              height: AppTheme.minTouchTarget,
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
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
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

/// Accessible `48x48` top-right Skip button shared across onboarding beats.
class OnboardingSkipButton extends StatelessWidget {
  const OnboardingSkipButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        minimumSize: const Size(
          AppTheme.minTouchTarget,
          AppTheme.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: const Text('Skip'),
    );
  }
}
