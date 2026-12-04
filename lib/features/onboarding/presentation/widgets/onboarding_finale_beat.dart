import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/split_compare_preview.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/tactile_3d_button.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Beat 4 Finale: Exploding dual-side cannon confetti celebration paired with
/// an interactive swipe / split-wipe comparator proving near-identical clean saves.
class OnboardingFinaleBeat extends StatefulWidget {
  const OnboardingFinaleBeat({
    super.key,
    required this.isCompleting,
    required this.onStartShooting,
    required this.onExploreHome,
  });

  final bool isCompleting;
  final VoidCallback onStartShooting;
  final VoidCallback onExploreHome;

  @override
  State<OnboardingFinaleBeat> createState() => _OnboardingFinaleBeatState();
}

class _OnboardingFinaleBeatState extends State<OnboardingFinaleBeat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;
  late final List<_ConfettiPiece> _pieces;

  int _pairIndex = 1; // Default to matching Flat-Lay pair
  double _splitFraction = 0.50;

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
          ? 0.50
          : _splitFraction < 0.72
          ? 0.84
          : 0.16;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<MatchedPhotoPair> pairs = OnboardingShowcaseData.pairs;
    final MatchedPhotoPair pair = pairs[_pairIndex];
    final bool reduce = AppMotion.reduceMotion(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShottiMascot.state(
                          ShottiPose.actNailedIt,
                          size: 74,
                          animate: true,
                          interactive: true,
                          showSparkle: false,
                          glow: true,
                          onTap: _replayConfetti,
                          semanticLabel:
                              'Shotti celebrating. Tap for confetti.',
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ready to shoot',
                                style: textTheme.headlineSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Drag across to compare match quality.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Compact style pills for comparing real layout-matched pairs
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(pairs.length, (i) {
                          final bool selected = i == _pairIndex;
                          return Padding(
                            padding: EdgeInsets.only(
                              right: i < pairs.length - 1 ? 8 : 0,
                            ),
                            child: Semantics(
                              button: true,
                              selected: selected,
                              label: 'Compare ${pairs[i].label} photo pair',
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _pairIndex = i;
                                    _splitFraction = 0.50;
                                  });
                                },
                                borderRadius: BorderRadius.circular(999),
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
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primaryTint
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.divider,
                                      width: selected ? 1.6 : 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    pairs[i].label,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Interactive Swipe / Split-Wipe Comparison Frame
                    SplitComparePreview(
                      sliderKey: const Key('finale_compare_slider'),
                      pair: pair,
                      splitFraction: _splitFraction,
                      height: 298,
                      onDragDelta: _updateSplitFromDelta,
                      onTapToggle: _toggleCompareSnap,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Tactile3DButton(
                    label: 'Start Shooting',
                    leadingIcon: Icons.camera_alt_rounded,
                    onPressed: widget.isCompleting
                        ? null
                        : widget.onStartShooting,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: widget.isCompleting
                          ? null
                          : widget.onExploreHome,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                      ),
                      child: const Text('Explore studio home instead'),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
