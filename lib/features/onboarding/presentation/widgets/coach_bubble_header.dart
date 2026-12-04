import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';

/// Duolingo-style mascot + pointed speech bubble header used on interactive steps.
///
/// The buddy reacts to step selection and can always be tapped to trigger an
/// affectionate shutter snap + sparkle without obscuring any copy.
class CoachBubbleHeader extends StatelessWidget {
  const CoachBubbleHeader({
    super.key,
    required this.pose,
    required this.title,
    required this.subtitle,
    this.reactionBadge,
    this.onMascotTap,
  });

  final ShottiPose pose;
  final String title;
  final String subtitle;
  final String? reactionBadge;
  final VoidCallback? onMascotTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Duration duration = AppMotion.resolveDuration(
      context,
      AppMotion.state,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: ShottiMascot.state(
            pose,
            size: 68,
            animate: true,
            interactive: true,
            showSparkle: false,
            glow: true,
            onTap: () {
              HapticFeedback.selectionClick();
              onMascotTap?.call();
            },
            semanticLabel: 'Shotti pocket camera buddy. Tap to interact.',
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Bottom warm sand lip under bubble for tactile depth.
              Positioned.fill(
                top: 3,
                bottom: -3,
                left: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.warmLip,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.divider, width: 1.6),
                ),
                child: AnimatedSwitcher(
                  duration: duration,
                  switchInCurve: AppMotion.easeOutExpo,
                  switchOutCurve: AppMotion.easeOutExpo,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.0, 0.06),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    key: ValueKey('$title::$subtitle::$reactionBadge'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (reactionBadge != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            reactionBadge!,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        title,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.32,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Left pointed tail connecting speech bubble to mascot.
              const Positioned(
                left: 0,
                top: 26,
                child: SizedBox(
                  width: 11,
                  height: 16,
                  child: CustomPaint(painter: _SpeechTailPainter()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Path fillPath = Path()
      ..moveTo(size.width + 1, 0)
      ..lineTo(0, size.height * 0.5)
      ..lineTo(size.width + 1, size.height)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = AppColors.surface);

    final Path borderPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(1, size.height * 0.5)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      borderPath,
      Paint()
        ..color = AppColors.divider
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechTailPainter oldDelegate) => false;
}
