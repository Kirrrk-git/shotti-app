import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_pill_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/fanned_photo_stack.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

/// Page 0: Warm sunlit Coral-Clay introduction showcase with fanned Polaroid
/// examples, centered emblem seam badge, and clear primary/sign-in actions.
class OnboardingIntroBeat extends StatelessWidget {
  const OnboardingIntroBeat({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
    required this.onSkip,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final pairs = OnboardingShowcaseData.pairs;
    final List<String> heroAssets = [
      pairs[0].recreatedAsset,
      pairs[1].referenceAsset,
      pairs[2].recreatedAsset,
    ];

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const OnboardingBlushHalo(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isCompact = constraints.maxHeight <= 680;
                    final double cardWidth = isCompact ? 92.0 : 112.0;
                    final double cardHeight = isCompact ? 120.0 : 146.0;

                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        isCompact ? 8 : 14,
                        24,
                        isCompact ? 12 : 20,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              (constraints.maxHeight - (isCompact ? 20 : 34))
                                  .clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusFull,
                                    ),
                                    border: Border.all(
                                      color: AppColors.blushBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    'shotti',
                                    style: textTheme.titleSmall?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                OnboardingSkipButton(onPressed: onSkip),
                              ],
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: isCompact ? 4 : 12,
                              ),
                              child: Center(
                                child: Stack(
                                  alignment: Alignment.topCenter,
                                  clipBehavior: Clip.none,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 26.0,
                                      ),
                                      child: FannedPhotoStack(
                                        imageAssets: heroAssets,
                                        cardWidth: cardWidth,
                                        cardHeight: cardHeight,
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      child: SeamLogoBadge(
                                        size: 64,
                                        onTap: HapticFeedback.lightImpact,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const ClayStepIndicator(
                                  currentIndex: 0,
                                  totalCount: 5,
                                ),
                                SizedBox(height: isCompact ? 12 : 16),
                                Text(
                                  'Capture the shot you pictured.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.displaySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: isCompact ? 8 : 10),
                                Text(
                                  'Align any reference photo right on your camera, capture clean shots, and share recreations with friends.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                SizedBox(height: isCompact ? 16 : 24),
                                ClayPillButton(
                                  key: const Key(
                                    'onboarding_intro_get_started',
                                  ),
                                  label: 'Get Started',
                                  showArrowBadge: true,
                                  onPressed: onGetStarted,
                                ),
                                SizedBox(height: isCompact ? 4 : 8),
                                TextButton(
                                  key: const Key(
                                    'onboarding_intro_sign_in_button',
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    onSignIn();
                                  },
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(
                                      AppTheme.minTouchTarget,
                                      AppTheme.minTouchTarget,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      text: 'Already have an account? ',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      children: const [
                                        TextSpan(
                                          text: 'Sign in',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }
}
