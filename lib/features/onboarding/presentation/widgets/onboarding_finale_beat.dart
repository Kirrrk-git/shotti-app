import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/clay/clay_pill_button.dart';
import 'package:shotti_app/core/widgets/clay/clay_step_indicator.dart';
import 'package:shotti_app/core/widgets/clay/clay_surface.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/onboarding_chrome.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Page 4 Finale: Blush halo celebrating [ShottiMascot] paired with dual-side
/// cannon confetti and a stacked ghost-deck [ClaySurface] action card.
class OnboardingFinaleBeat extends StatefulWidget {
  const OnboardingFinaleBeat({
    super.key,
    required this.isCompleting,
    required this.onStartShooting,
    required this.onExploreHome,
    this.onSignIn,
    this.onBack,
  });

  final bool isCompleting;
  final VoidCallback onStartShooting;
  final VoidCallback onExploreHome;
  final VoidCallback? onSignIn;
  final VoidCallback? onBack;

  @override
  State<OnboardingFinaleBeat> createState() => _OnboardingFinaleBeatState();
}

class _OnboardingFinaleBeatState extends State<OnboardingFinaleBeat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    _pieces = _generateDualSideConfetti();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduce = AppMotion.reduceMotion(context);
    if (!reduce && !_isWidgetTest) {
      if (_confettiController.value == 0.0 &&
          !_confettiController.isAnimating) {
        _confettiController.forward(from: 0.0);
      }
    } else {
      if (_confettiController.isAnimating) {
        _confettiController.stop();
      }
      _confettiController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _replayConfetti() {
    HapticFeedback.lightImpact();
    if (!AppMotion.reduceMotion(context) && !_isWidgetTest) {
      _confettiController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool reduce = AppMotion.reduceMotion(context);

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const OnboardingBlushHalo(center: Alignment(0, -0.05), radius: 0.88),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isCompact = constraints.maxHeight <= 680;
                    final double verticalPad = isCompact ? 8.0 : 16.0;

                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        verticalPad,
                        20,
                        verticalPad,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - verticalPad * 2)
                              .clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.onBack != null)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: OnboardingBackButton(
                                      onPressed: widget.isCompleting
                                          ? null
                                          : widget.onBack!,
                                    ),
                                  )
                                else
                                  SizedBox(height: isCompact ? 6 : 12),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: isCompact ? 4 : 10,
                                  ),
                                  child: GestureDetector(
                                    onTap: _replayConfetti,
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      width: isCompact ? 104 : 124,
                                      height: isCompact ? 104 : 124,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const RadialGradient(
                                          colors: [
                                            AppColors.claySpecular,
                                            AppColors.clayBlushBg,
                                          ],
                                        ),
                                        border: Border.all(
                                          color: AppColors.blushBorder,
                                          width: 1.5,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: AppColors.clayWarmShadow,
                                            blurRadius: 18,
                                            offset: Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: const ShottiMascot.state(
                                        ShottiPose.actNailedIt,
                                        size: 74,
                                        animate: true,
                                        showSparkle: true,
                                        glow: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: isCompact ? 8 : 14),
                            ClaySurface(
                              stackedGhostLayers: 2,
                              borderRadius: 28,
                              lipHeight: 4.0,
                              lipColor: AppColors.warmLip,
                              padding: EdgeInsets.fromLTRB(
                                isCompact ? 18 : 22,
                                isCompact ? 18 : 24,
                                isCompact ? 18 : 22,
                                isCompact ? 14 : 20,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Center(
                                    child: ClayStepIndicator(
                                      currentIndex: 4,
                                      totalCount: 5,
                                    ),
                                  ),
                                  SizedBox(height: isCompact ? 12 : 16),
                                  Text(
                                    'Ready for your first shot',
                                    textAlign: TextAlign.center,
                                    style: textTheme.headlineMedium?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: isCompact ? 14 : 18),
                                  const _BenefitHighlightRow(
                                    icon: Icons.lock_outline_rounded,
                                    chipColor: AppColors.successTint,
                                    iconColor: AppColors.success,
                                    title: 'Private local camera',
                                    subtitle: 'Photos stay on your device unless you share',
                                  ),
                                  SizedBox(height: isCompact ? 10 : 12),
                                  const _BenefitHighlightRow(
                                    icon: Icons.bookmark_border_rounded,
                                    chipColor: AppColors.primaryTint,
                                    iconColor: AppColors.primary,
                                    title: 'Save & organize inspiration',
                                    subtitle: 'Bookmark angles and side-by-side pairs',
                                  ),
                                  SizedBox(height: isCompact ? 10 : 12),
                                  const _BenefitHighlightRow(
                                    icon: Icons.people_outline_rounded,
                                    chipColor: AppColors.primaryTint,
                                    iconColor: AppColors.primary,
                                    title: 'Optional friend sharing',
                                    subtitle: 'Post recreations and join weekly challenges',
                                  ),
                                  SizedBox(height: isCompact ? 16 : 22),
                                  ClayPillButton(
                                    key: const Key(
                                      'onboarding_finale_start_shooting',
                                    ),
                                    label: 'Start Shooting',
                                    showArrowBadge: true,
                                    tone: ClayPillTone.primary,
                                    onPressed: widget.isCompleting
                                        ? null
                                        : widget.onStartShooting,
                                  ),
                                  SizedBox(height: isCompact ? 10 : 12),
                                  ClayPillButton(
                                    key: const Key(
                                      'onboarding_finale_explore_home',
                                    ),
                                    label: 'Explore Studio Home',
                                    tone: ClayPillTone.cream,
                                    onPressed: widget.isCompleting
                                        ? null
                                        : widget.onExploreHome,
                                  ),
                                  SizedBox(height: isCompact ? 4 : 8),
                                  Center(
                                    child: TextButton(
                                      key: const Key(
                                        'onboarding_finale_sign_in',
                                      ),
                                      onPressed: widget.isCompleting
                                          ? null
                                          : () {
                                              HapticFeedback.selectionClick();
                                              widget.onSignIn?.call();
                                            },
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        minimumSize: const Size(
                                          AppTheme.minTouchTarget,
                                          AppTheme.minTouchTarget,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                      ),
                                      child: Text(
                                        'Sign in or switch account',
                                        textAlign: TextAlign.center,
                                        style: textTheme.labelLarge?.copyWith(
                                          color: widget.isCompleting
                                              ? AppColors.textMuted
                                              : AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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

          // Dual-Side Cannon Confetti Exploding Over Stage
          if (!reduce)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, _) {
                    if (_confettiController.value <= 0.0 ||
                        _confettiController.value >= 1.0) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      painter: _DualConfettiPainter(
                        progress: _confettiController.value,
                        pieces: _pieces,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<_ConfettiPiece> _generateDualSideConfetti() {
    final math.Random rng = math.Random(20261202);
    const List<Color> palette = [
      AppColors.primaryVibrant,
      AppColors.sunbeam,
      AppColors.studioMint,
      AppColors.mascotShutter,
      AppColors.primary,
    ];
    final List<_ConfettiPiece> result = [];
    for (var i = 0; i < 56; i++) {
      final bool fromLeft = i.isEven;
      final double spreadAngle = fromLeft
          ? -math.pi * 0.42 + rng.nextDouble() * math.pi * 0.28
          : -math.pi * 0.58 - rng.nextDouble() * math.pi * 0.28;
      result.add(
        _ConfettiPiece(
          fromLeft: fromLeft,
          startYNorm: 0.72 + rng.nextDouble() * 0.14,
          angle: spreadAngle,
          speed: 0.52 + rng.nextDouble() * 0.55,
          gravity: 0.46 + rng.nextDouble() * 0.20,
          swayAmp: 12.0 + rng.nextDouble() * 20.0,
          swayFreq: 2.0 + rng.nextDouble() * 3.0,
          spinSpeed: (rng.nextBool() ? 1 : -1) * (4.0 + rng.nextDouble() * 6.0),
          width: 7.0 + rng.nextDouble() * 6.0,
          height: 4.5 + rng.nextDouble() * 5.0,
          isCircle: i % 5 == 0,
          color: palette[i % palette.length],
        ),
      );
    }
    return result;
  }
}

class _BenefitHighlightRow extends StatelessWidget {
  const _BenefitHighlightRow({
    required this.icon,
    required this.chipColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color chipColor;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: chipColor,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConfettiPiece {
  const _ConfettiPiece({
    required this.fromLeft,
    required this.startYNorm,
    required this.angle,
    required this.speed,
    required this.gravity,
    required this.swayAmp,
    required this.swayFreq,
    required this.spinSpeed,
    required this.width,
    required this.height,
    required this.isCircle,
    required this.color,
  });

  final bool fromLeft;
  final double startYNorm;
  final double angle;
  final double speed;
  final double gravity;
  final double swayAmp;
  final double swayFreq;
  final double spinSpeed;
  final double width;
  final double height;
  final bool isCircle;
  final Color color;
}

class _DualConfettiPainter extends CustomPainter {
  const _DualConfettiPainter({required this.progress, required this.pieces});

  final double progress;
  final List<_ConfettiPiece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    // Decelerate horizontal launch drag while allowing gentle downward float
    final double dragTime = (1.0 - math.pow(1.0 - progress, 2.2)).clamp(
      0.0,
      1.0,
    );
    final double fade = progress < 0.72
        ? 1.0
        : (1.0 - (progress - 0.72) / 0.28).clamp(0.0, 1.0);

    for (final p in pieces) {
      final double startX = p.fromLeft ? -8.0 : size.width + 8.0;
      final double startY = size.height * p.startYNorm;

      final double vx = math.cos(p.angle) * p.speed * size.width * 1.15;
      final double vy = math.sin(p.angle) * p.speed * size.height * 1.15;

      final double flutter =
          math.sin(progress * math.pi * 2 * p.swayFreq) * p.swayAmp * dragTime;
      final double x = startX + vx * dragTime + flutter;
      final double y =
          startY +
          vy * dragTime +
          0.5 * p.gravity * size.height * 1.45 * progress * progress;

      if (y > size.height + 24 || x < -30 || x > size.width + 30) continue;

      final Paint paint = Paint()..color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * p.spinSpeed);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.width * 0.44, paint);
      } else {
        // Flip scale simulates tumbling ribbon flutter in air
        final double flip = math.cos(progress * p.spinSpeed * 1.7);
        canvas.scale(1.0, flip.abs().clamp(0.25, 1.0));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.width,
              height: p.height,
            ),
            const Radius.circular(2.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DualConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
