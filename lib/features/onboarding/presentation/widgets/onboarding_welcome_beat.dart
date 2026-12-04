import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/tactile_3d_button.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Beat 1: Looping animated mini showcase reel demonstrating Shotti's three core
/// capabilities with layout-matched real photos: recreate references, share
/// with friends, and join challenges.
class OnboardingWelcomeBeat extends StatefulWidget {
  const OnboardingWelcomeBeat({
    super.key,
    required this.onNext,
    required this.onSkip,
  });

  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  State<OnboardingWelcomeBeat> createState() => _OnboardingWelcomeBeatState();
}

class _OnboardingWelcomeBeatState extends State<OnboardingWelcomeBeat>
    with SingleTickerProviderStateMixin {
  static const Duration _reelDuration = Duration(milliseconds: 9000);
  static const List<String> _chapters = ['Recreate', 'Share', 'Challenges'];

  late final AnimationController _reelController;
  bool _isPaused = false;
  int _manualChapterOffset = 0;

  @override
  void initState() {
    super.initState();
    _reelController = AnimationController(vsync: this, duration: _reelDuration);
  }

  bool _didPrecacheAssets = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrecacheAssets && !_isWidgetTest) {
      _didPrecacheAssets = true;
      for (final pair in OnboardingShowcaseData.pairs) {
        precacheImage(
          AssetImage(pair.referenceAsset),
          context,
        ).catchError((_) {});
        precacheImage(
          AssetImage(pair.recreatedAsset),
          context,
        ).catchError((_) {});
      }
    }
    final bool reduce = AppMotion.reduceMotion(context);
    if (!reduce && !_isWidgetTest && !_isPaused) {
      if (!_reelController.isAnimating) {
        _reelController.repeat();
      }
    } else if (_reelController.isAnimating) {
      _reelController.stop();
    }
  }

  @override
  void dispose() {
    _reelController.dispose();
    super.dispose();
  }

  int _activeChapter(double progress) {
    if (_isWidgetTest || AppMotion.reduceMotion(context)) {
      return _manualChapterOffset % 3;
    }
    return (progress * 3).floor().clamp(0, 2);
  }

  double _localSceneProgress(double progress, int chapter) {
    if (_isWidgetTest || AppMotion.reduceMotion(context)) {
      return 0.65;
    }
    return ((progress * 3) - chapter).clamp(0.0, 1.0);
  }

  void _jumpToChapter(int index) {
    HapticFeedback.selectionClick();
    final double target = (index + 0.12) / 3.0;
    setState(() {
      _manualChapterOffset = index;
      _reelController.value = target.clamp(0.0, 0.99);
    });
    if (!_isPaused && !AppMotion.reduceMotion(context) && !_isWidgetTest) {
      _reelController.repeat();
    }
  }

  void _togglePlayPause() {
    HapticFeedback.selectionClick();
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _reelController.stop();
      } else if (!AppMotion.reduceMotion(context) && !_isWidgetTest) {
        _reelController.repeat();
      }
    });
  }

  ShottiPose _mascotPoseForChapter(int chapter) {
    return switch (chapter) {
      0 => ShottiPose.expFocused,
      1 => ShottiPose.poseHeartful,
      _ => ShottiPose.actNailedIt,
    };
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'shotti',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(
                height: 48,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    widget.onSkip();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(48, 48),
                  ),
                  child: const Text('Skip'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            child: AnimatedBuilder(
              animation: _reelController,
              builder: (context, _) {
                final double progress = _reelController.value;
                final int chapter = _activeChapter(progress);
                final double localT = _localSceneProgress(progress, chapter);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cinema-framed animated mini showcase player
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 318,
                          decoration: BoxDecoration(
                            color: AppColors.cameraBackground,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.cameraDivider,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.14,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              GestureDetector(
                                onTap: _togglePlayPause,
                                child: _buildSceneContent(chapter, localT),
                              ),
                              // Top 3-segment reel timeline bar
                              Positioned(
                                top: 10,
                                left: 12,
                                right: 12,
                                child: Row(
                                  children: List.generate(3, (idx) {
                                    final double fill = idx < chapter
                                        ? 1.0
                                        : idx == chapter
                                        ? localT
                                        : 0.0;
                                    return Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: idx < 2 ? 5 : 0,
                                        ),
                                        child: Container(
                                          height: 3.5,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.25,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: FractionallySizedBox(
                                            alignment: Alignment.centerLeft,
                                            widthFactor: fill.clamp(0.0, 1.0),
                                            child: Container(
                                              color: AppColors.primaryVibrant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                              // Play/pause chip top-right inside frame
                              Positioned(
                                top: 14,
                                right: 4,
                                child: Semantics(
                                  button: true,
                                  label: _isPaused
                                      ? 'Play showcase preview'
                                      : 'Pause showcase preview',
                                  child: InkWell(
                                    onTap: _togglePlayPause,
                                    borderRadius: BorderRadius.circular(999),
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color:
                                                AppColors.cameraSurfaceOverlay,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.16,
                                              ),
                                            ),
                                          ),
                                          child: Icon(
                                            _isPaused
                                                ? Icons.play_arrow_rounded
                                                : Icons.pause_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Lively clay mascot perched gracefully at corner
                        Positioned(
                          right: 6,
                          bottom: -14,
                          child: ShottiMascot.state(
                            _mascotPoseForChapter(chapter),
                            size: 74,
                            animate: true,
                            interactive: true,
                            showSparkle: false,
                            glow: true,
                            onTap: () => _jumpToChapter((chapter + 1) % 3),
                            semanticLabel: 'Shotti buddy reacting to reel',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Interactive chapter pills
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: List.generate(_chapters.length, (index) {
                        final bool active = index == chapter;
                        return Semantics(
                          button: true,
                          selected: active,
                          label: '${_chapters[index]} preview clip',
                          child: InkWell(
                            onTap: () => _jumpToChapter(index),
                            borderRadius: BorderRadius.circular(999),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Center(
                                widthFactor: 1.0,
                                child: AnimatedContainer(
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.state,
                                  ),
                                  constraints: const BoxConstraints(
                                    minHeight: 36,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primaryTint
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: active
                                          ? AppColors.primary
                                          : AppColors.divider,
                                      width: active ? 1.6 : 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        switch (index) {
                                          0 => Icons.center_focus_weak_rounded,
                                          1 => Icons.favorite_rounded,
                                          _ => Icons.flag_rounded,
                                        },
                                        size: 14,
                                        color: active
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _chapters[index],
                                        style: textTheme.labelMedium?.copyWith(
                                          color: active
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Frame. Share. Match.',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Recreate shots with friends.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Tactile3DButton(
            label: 'Continue',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: widget.onNext,
          ),
        ),
      ],
    );
  }

  Widget _buildSceneContent(int chapter, double localT) {
    return switch (chapter) {
      0 => _RecreateSceneClip(t: localT),
      1 => _FriendsSceneClip(t: localT),
      _ => _ChallengeSceneClip(t: localT),
    };
  }
}

class _RecreateSceneClip extends StatelessWidget {
  const _RecreateSceneClip({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final MatchedPhotoPair pair = OnboardingShowcaseData.pairs[0];
    final double alignT = Curves.easeOutCubic.transform(
      ((t - 0.12) / 0.42).clamp(0.0, 1.0),
    );
    final double splitStart = Curves.easeOutExpo.transform(
      ((t - 0.62) / 0.25).clamp(0.0, 1.0),
    );
    final double ghostDx = lerpDouble(46.0, 0.0, alignT)!;
    final double ghostOpacity = lerpDouble(0.56, 0.28, alignT)!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Underlying live recreated frame zooming gently
        Transform.scale(
          scale: lerpDouble(1.06, 1.0, alignT)!,
          child: Image.asset(
            pair.recreatedAsset,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
        // Ghost reference aligning smoothly into lock
        if (splitStart < 0.05)
          Transform.translate(
            offset: Offset(ghostDx, 0),
            child: Opacity(
              opacity: ghostOpacity,
              child: Image.asset(
                pair.referenceAsset,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox(),
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SizedBox.expand(
                  child: Image.asset(
                    pair.referenceAsset,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              ),
              Container(width: 2, color: Colors.white),
              Expanded(
                child: SizedBox.expand(
                  child: Image.asset(
                    pair.recreatedAsset,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              ),
            ],
          ),
        // Bottom gradient scrim + short chapter pill
        _ReelBottomBanner(
          tag: splitStart > 0.2 ? 'Side by side match' : 'Line up reference',
          color: splitStart > 0.2
              ? AppColors.studioMint
              : AppColors.primaryVibrant,
          icon: splitStart > 0.2
              ? Icons.check_circle_rounded
              : Icons.center_focus_strong_rounded,
        ),
      ],
    );
  }
}

class _FriendsSceneClip extends StatelessWidget {
  const _FriendsSceneClip({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final MatchedPhotoPair pair = OnboardingShowcaseData.pairs[1];
    final double settle = Curves.easeOutCubic.transform(
      (t / 0.45).clamp(0.0, 1.0),
    );
    final double popT = Curves.easeOutBack.transform(
      ((t - 0.28) / 0.36).clamp(0.0, 1.0),
    );
    final double badgeScale = lerpDouble(0.84, 1.0, popT)!.clamp(0.5, 1.2);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: AppColors.cameraBackground,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 26, 10, 52),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Transform.translate(
                    offset: Offset(lerpDouble(-14, 0, settle)!, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            pair.referenceAsset,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppColors.cameraSurface,
                            ),
                          ),
                          const Positioned(
                            left: 8,
                            top: 8,
                            child: _MiniAvatarLabel(
                              text: 'Maya',
                              bg: AppColors.cameraSurfaceOverlay,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Transform.translate(
                    offset: Offset(lerpDouble(14, 0, settle)!, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            pair.recreatedAsset,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppColors.cameraSurface,
                            ),
                          ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: _MiniAvatarLabel(
                              text: 'You',
                              bg: AppColors.success.withValues(alpha: 0.90),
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
        _ReelBottomBanner(
          tag: 'Maya matched yours',
          color: AppColors.primaryVibrant,
          icon: Icons.favorite_rounded,
          scale: badgeScale,
        ),
      ],
    );
  }
}

class _MiniAvatarLabel extends StatelessWidget {
  const _MiniAvatarLabel({required this.text, required this.bg});

  final String text;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ChallengeSceneClip extends StatelessWidget {
  const _ChallengeSceneClip({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final MatchedPhotoPair pair = OnboardingShowcaseData.pairs[3];
    final double zoom = lerpDouble(1.08, 1.0, Curves.easeOut.transform(t))!;

    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SizedBox.expand(
                child: Transform.scale(
                  scale: zoom,
                  child: Image.asset(
                    pair.referenceAsset,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              ),
            ),
            Container(width: 2, color: Colors.white),
            Expanded(
              child: SizedBox.expand(
                child: Transform.scale(
                  scale: zoom,
                  child: Image.asset(
                    pair.recreatedAsset,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const _ReelBottomBanner(
          tag: 'Garden Pose Challenge',
          color: AppColors.sunbeam,
          icon: Icons.flag_rounded,
        ),
      ],
    );
  }
}

class _ReelBottomBanner extends StatelessWidget {
  const _ReelBottomBanner({
    required this.tag,
    required this.color,
    required this.icon,
    this.scale = 1.0,
  });

  final String tag;
  final Color color;
  final IconData icon;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 22, 86, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
          ),
        ),
        child: Row(
          children: [
            Flexible(
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cameraSurfaceOverlay,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withValues(alpha: 0.85)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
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
    );
  }
}
