import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/studio_action_icons.dart';

/// Smooth, subtle, studio-grade Optical Focus-Pull Cross-Dissolve (`380ms`) for
/// switching between a Recreation photo and its Original Reference photo.
///
/// Uses pure GPU-composited `Opacity` + micro optical focus-pull scale
/// (`1.024 -> 1.000`) with a constant widget tree from `t = 0.0` to `t = 1.0`,
/// eliminating all `ShaderMask` / `saveLayer` frame drops and end-of-animation
/// staggers while keeping the transition calm, seamless, and premium.
class RecreationReferenceStage extends StatefulWidget {
  const RecreationReferenceStage({
    super.key,
    required this.recreationWidget,
    required this.referenceWidget,
    required this.showingReference,
    required this.onToggleReference,
    this.onTryInCamera,
    this.showControls = true,
    this.topControlInset = 14.0,
  });

  final Widget recreationWidget;
  final Widget referenceWidget;
  final bool showingReference;
  final VoidCallback onToggleReference;
  final VoidCallback? onTryInCamera;
  final bool showControls;
  final double topControlInset;

  @override
  State<RecreationReferenceStage> createState() =>
      _RecreationReferenceStageState();
}

class _RecreationReferenceStageState extends State<RecreationReferenceStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 360),
      value: widget.showingReference ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant RecreationReferenceStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showingReference != widget.showingReference) {
      if (AppMotion.reduceMotion(context)) {
        _controller.value = widget.showingReference ? 1.0 : 0.0;
      } else if (widget.showingReference) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final double t = Curves.easeInOutCubic.transform(_controller.value);
        // Subtle camera focus-pull breathing scale: outgoing gently eases out,
        // incoming gently locks into crisp 1.000 focus.
        final double recScale = reduceMotion ? 1.0 : 1.0 + (0.018 * t);
        final double refScale = reduceMotion ? 1.0 : 1.024 - (0.024 * t);
        final double midBreath = reduceMotion ? 0.0 : math.sin(t * math.pi);

        return Stack(
          fit: StackFit.expand,
          children: [
            // Base layer: Recreation photo (always mounted, zero tree-swap hiccup).
            Transform.scale(scale: recScale, child: widget.recreationWidget),

            // Top layer: Reference photo gliding smoothly in via pure GPU-composited Opacity.
            IgnorePointer(
              ignoring: true,
              child: Opacity(
                opacity: t,
                child: Transform.scale(
                  scale: refScale,
                  child: widget.referenceWidget,
                ),
              ),
            ),

            // Whisper-subtle optical exposure breath at transition midpoint.
            if (midBreath > 0.01)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.05,
                      colors: [
                        Colors.white.withValues(alpha: 0.09 * midBreath),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            if (widget.showControls) ...[
              // Clean, label-free stacked-print Reference/Recreation thumbnail.
              Positioned(
                top: widget.topControlInset,
                left: 14,
                child: Semantics(
                  button: true,
                  label: widget.showingReference
                      ? 'Showing original reference. Tap to switch back to recreation'
                      : 'Tap thumbnail to reveal original reference photo',
                  child: SpringPressable(
                    pressedScale: 0.92,
                    onTap: widget.onToggleReference,
                    child: _StackedPrintThumbnail(
                      progress: t,
                      showingReference: widget.showingReference,
                      referenceImage: widget.referenceWidget,
                      recreationImage: widget.recreationWidget,
                    ),
                  ),
                ),
              ),

              // Minimal, label-free sleek camera icon button for recreating in Shotti.
              if (widget.onTryInCamera != null)
                Positioned(
                  top: widget.topControlInset - 5,
                  right: 9,
                  child: Semantics(
                    button: true,
                    label: 'Recreate this shot in camera',
                    child: Tooltip(
                      message: 'Recreate in camera',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: widget.onTryInCamera,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.34),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.36),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: StudioActionIcon(
                                  type: StudioActionIconType.recreateCamera,
                                  color: Colors.white,
                                  size: 20,
                                  strokeWidth: 1.65,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// Public thumb-reachable two-print swap control synced to a `380ms`
/// optical focus-pull cross-dissolve.
class StackedPrintSwapThumb extends StatelessWidget {
  const StackedPrintSwapThumb({
    super.key,
    required this.showingReference,
    required this.referenceImage,
    required this.recreationImage,
    required this.onToggle,
    this.scale = 1.0,
  });

  final bool showingReference;
  final Widget referenceImage;
  final Widget recreationImage;
  final VoidCallback onToggle;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 380),
    );
    return Semantics(
      button: true,
      label: showingReference
          ? 'Showing original reference. Tap to switch back to recreation'
          : 'Tap thumbnail to reveal original reference photo',
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onToggle,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: showingReference ? 1.0 : 0.0),
          duration: duration,
          curve: Curves.easeInOutCubic,
          builder: (context, progress, _) {
            return _StackedPrintThumbnail(
              progress: progress,
              showingReference: showingReference,
              referenceImage: referenceImage,
              recreationImage: recreationImage,
              scale: scale,
            );
          },
        ),
      ),
    );
  }
}

/// Smooth two-print layered thumbnail swap synced to the 380ms optical dissolve.
class _StackedPrintThumbnail extends StatelessWidget {
  const _StackedPrintThumbnail({
    required this.progress,
    required this.showingReference,
    required this.referenceImage,
    required this.recreationImage,
    this.scale = 1.0,
  });

  final double progress;
  final bool showingReference;
  final Widget referenceImage;
  final Widget recreationImage;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final bool refOnTop = progress < 0.5;
    final double arc = math.sin(progress * math.pi);

    Widget buildPrint(Widget image, {required double opacity}) {
      return Opacity(
        opacity: opacity,
        child: Container(
          width: 44 * scale,
          height: 56 * scale,
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(13 * scale),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11 * scale),
            child: image,
          ),
        ),
      );
    }

    final Widget refCard = Transform.translate(
      offset: Offset(arc * -8.5 * scale, progress * 2.5 * scale),
      child: Transform.rotate(
        angle: -0.045 * progress,
        child: Transform.scale(
          scale: 1.0 - (0.07 * progress),
          child: buildPrint(referenceImage, opacity: 1.0 - (0.16 * progress)),
        ),
      ),
    );

    final Widget recCard = Transform.translate(
      offset: Offset(arc * 8.5 * scale, (1.0 - progress) * 2.5 * scale),
      child: Transform.rotate(
        angle: 0.045 * (1.0 - progress),
        child: Transform.scale(
          scale: 0.93 + (0.07 * progress),
          child: buildPrint(recreationImage, opacity: 0.84 + (0.16 * progress)),
        ),
      ),
    );

    return SizedBox(
      width: 50 * scale,
      height: 68 * scale,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (refOnTop) ...[recCard, refCard] else ...[refCard, recCard],
          Positioned(
            bottom: 0,
            child: Container(
              key: const Key('stage_state_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.86),
                  width: 1.0,
                ),
              ),
              child: Text(
                !showingReference ? 'REF' : 'SHOT',
                style: AppTypography.monoTelemetry(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
