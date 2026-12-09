import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/_clay_pressable_lip.dart';
import 'package:shotti_app/core/widgets/clay/clay_arch_split.dart';
import 'package:shotti_app/core/widgets/clay/clay_arrow_squircle_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/clay_surface.dart';
import 'package:shotti_app/core/widgets/clay/tilted_avatar_cluster.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

/// Page 3: Interactive social recreation card with tactile reaction toggles,
/// friend challenge avatar cluster, and pure-white [ClayArchSplit] sheet.
class OnboardingSocialBeat extends StatefulWidget {
  const OnboardingSocialBeat({
    super.key,
    required this.onBack,
    required this.onSkip,
    required this.onNext,
  });

  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  State<OnboardingSocialBeat> createState() => _OnboardingSocialBeatState();
}

class _OnboardingSocialBeatState extends State<OnboardingSocialBeat> {
  static const List<String> _challengeAvatars = [
    'assets/demo_gallery/demo_headphones_portrait.jpg',
    'assets/demo_gallery/demo_botanical_shadow.jpg',
    'assets/demo_gallery/demo_pastel_clouds.jpg',
  ];

  bool _liked = false;
  bool _saved = false;
  bool _shared = false;

  void _toggleLike() {
    HapticFeedback.selectionClick();
    setState(() => _liked = !_liked);
  }

  void _toggleSave() {
    HapticFeedback.selectionClick();
    setState(() => _saved = !_saved);
  }

  void _toggleShare() {
    HapticFeedback.selectionClick();
    setState(() => _shared = !_shared);
  }

  @override
  Widget build(BuildContext context) {
    final MatchedPhotoPair challengePair = OnboardingShowcaseData.pairs[3];
    final TextTheme textTheme = Theme.of(context).textTheme;
    final EdgeInsets safePadding = MediaQuery.paddingOf(context);

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const OnboardingBlushHalo(
            topOffset: -36.0,
            height: 400.0,
            center: Alignment(0, -0.12),
            radius: 0.9,
          ),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isCompact = constraints.maxHeight <= 680;
                    final double postHeight = isCompact ? 186.0 : 226.0;

                    return ClayArchSplit(
                      minTopHeight: isCompact ? 276.0 : 336.0,
                      archRise: isCompact ? 26.0 : 34.0,
                      archColor: AppColors.surface,
                      rimColor: AppColors.clayBlushBg,
                      seamBadge: const SeamLogoBadge(),
                      topChild: Padding(
                        padding: EdgeInsets.fromLTRB(
                          18,
                          isCompact ? 4 : 8,
                          18,
                          isCompact ? 34 : 42,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTopNavRow(),
                            SizedBox(height: isCompact ? 6 : 10),
                            _buildInteractivePostStage(
                              challengePair: challengePair,
                              postHeight: postHeight,
                              isCompact: isCompact,
                            ),
                            SizedBox(height: isCompact ? 8 : 12),
                            _buildChallengesFooter(),
                          ],
                        ),
                      ),
                      bottomChild: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          isCompact ? 4 : 10,
                          24,
                          (isCompact ? 14 : 22) + safePadding.bottom,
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
                                color: AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusFull,
                                ),
                                border: Border.all(
                                  color: AppColors.blushBorder,
                                ),
                              ),
                              child: Text(
                                'Step 03 · Share & Save',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            SizedBox(height: isCompact ? 8 : 12),
                            Text(
                              'Post, like, save & spark challenges',
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            Text(
                              'Share side-by-side stories, bookmark inspiration for later, and join weekly friend challenges.',
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            SizedBox(height: isCompact ? 12 : 18),
                            ClayArrowSquircleButton(
                              key: const Key('onboarding_social_next'),
                              tone: ClaySquircleTone.onLight,
                              onPressed: widget.onNext,
                            ),
                            SizedBox(height: isCompact ? 10 : 14),
                            const ClayStepIndicator(
                              currentIndex: 3,
                              totalCount: 5,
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

  Widget _buildTopNavRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OnboardingBackButton(onPressed: widget.onBack),
        OnboardingSkipButton(onPressed: widget.onSkip),
      ],
    );
  }

  Widget _buildInteractivePostStage({
    required MatchedPhotoPair challengePair,
    required double postHeight,
    required bool isCompact,
  }) {
    final double pipWidth = isCompact ? 54.0 : 62.0;
    final double pipHeight = isCompact ? 68.0 : 78.0;

    return Stack(
      alignment: Alignment.centerRight,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 26),
          child: ClaySurface(
            borderRadius: 24.0,
            lipHeight: 3.5,
            lipColor: AppColors.warmLip,
            padding: const EdgeInsets.all(6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: postHeight,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      challengePair.recreatedAsset,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: AppColors.surfaceSoft),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.10),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.64),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    // Mini Picture-in-Picture reference corner tag
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: pipWidth,
                            height: pipHeight,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white,
                                width: 2.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.clayWarmShadow,
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              challengePair.referenceAsset,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: AppColors.clayBlushBg,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cameraSurfaceOverlay,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFull,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Reference',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 3),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 11,
                                    color: AppColors.studioMint,
                                  ),
                                ),
                                Text(
                                  'Recreated',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Bottom-left creator handle pill
                    Positioned(
                      left: 10,
                      bottom: 10,
                      right: 34,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cameraSurfaceOverlay,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusFull,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_rounded,
                                size: 12,
                                color: AppColors.blush,
                              ),
                              SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '@aira.light',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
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
          ),
        ),
        // Right-edge vertical stack of 3 tactile clay reaction buttons
        Positioned(
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ClayReactionButton(
                key: const Key('social_beat_like_button'),
                icon: _liked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: _liked ? '129' : '128',
                semanticLabel: _liked
                    ? 'Unlike post, 129 likes'
                    : 'Like post, 128 likes',
                active: _liked,
                activeColor: AppColors.primary,
                activeLipColor: AppColors.primaryPressed,
                onTap: _toggleLike,
              ),
              const SizedBox(height: 6),
              _ClayReactionButton(
                key: const Key('social_beat_save_button'),
                icon: _saved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                label: _saved ? 'Saved' : 'Save',
                semanticLabel: _saved ? 'Saved post' : 'Save post',
                active: _saved,
                activeColor: AppColors.primary,
                activeLipColor: AppColors.primaryPressed,
                onTap: _toggleSave,
              ),
              const SizedBox(height: 6),
              _ClayReactionButton(
                key: const Key('social_beat_share_button'),
                icon: _shared ? Icons.ios_share_rounded : Icons.share_outlined,
                label: _shared ? 'Shared' : 'Share',
                semanticLabel: _shared ? 'Shared post' : 'Share post',
                active: _shared,
                activeColor: AppColors.success,
                activeLipColor: const Color(0xFF0A5950),
                onTap: _toggleShare,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChallengesFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Flexible(
          child: TiltedAvatarCluster(
            avatarAssets: _challengeAvatars,
            label: 'Daily Challenges · Recreate with friends',
          ),
        ),
        const SizedBox(width: 8),
        const ShottiMascot.state(ShottiPose.poseHeartful, size: 42),
      ],
    );
  }
}

class _ClayReactionButton extends StatelessWidget {
  const _ClayReactionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.active,
    required this.activeColor,
    required this.activeLipColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final bool active;
  final Color activeColor;
  final Color activeLipColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color faceColor = active ? activeColor : AppColors.surface;
    final Color lipColor = active ? activeLipColor : AppColors.warmLip;
    final Color borderColor = active ? activeLipColor : AppColors.divider;
    final Color foregroundColor = active ? Colors.white : AppColors.textPrimary;

    return ClayPressableLip(
      onPressed: onTap,
      semanticLabel: semanticLabel,
      semanticToggled: active,
      borderRadius: 16.0,
      lipHeight: 3.0,
      faceColor: faceColor,
      lipColor: lipColor,
      borderColor: borderColor,
      constraints: const BoxConstraints(
        minWidth: 54.0,
        minHeight: AppTheme.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: foregroundColor),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
