import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';

/// Minimal monochrome horizontal guide-opacity slider with a left
/// hold-to-peek-live eye button and a live `%` readout centered cleanly
/// directly above the slider thumb circle both at rest and while sliding.
class GhostOpacityDock extends StatefulWidget {
  const GhostOpacityDock({
    super.key,
    required this.transform,
    required this.onOpacityChanged,
    this.onOpacityChangeEnd,
    this.isPeekingLive = false,
    this.onPeekLiveChanged,
  });

  final OverlayTransform transform;
  final ValueChanged<double> onOpacityChanged;
  final ValueChanged<double>? onOpacityChangeEnd;
  final bool isPeekingLive;
  final ValueChanged<bool>? onPeekLiveChanged;

  @override
  State<GhostOpacityDock> createState() => _GhostOpacityDockState();
}

class _GhostOpacityDockState extends State<GhostOpacityDock> {
  int _lastHapticPercent = -1;
  bool _isSliding = false;

  void _handleOpacityChanged(double value) {
    widget.onOpacityChanged(value);
    final pct = (value * 100).round();
    if (_lastHapticPercent != pct && pct % 5 == 0) {
      _lastHapticPercent = pct;
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = (widget.transform.opacity * 100).round();
    final isDimmed = widget.isPeekingLive || !widget.transform.isVisible;
    final sliderOpacity = isDimmed ? 0.45 : 1.0;
    final stateDuration = AppMotion.resolveDuration(context, AppMotion.state);
    final pressDuration = AppMotion.resolveDuration(context, AppMotion.press);
    final reduceMotion = AppMotion.reduceMotion(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 276),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 10, 0),
          child: SizedBox(
            height: 56,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Left: Hold-to-peek-live button (center aligned 24px from bottom)
                Semantics(
                  button: true,
                  toggled: widget.isPeekingLive,
                  label: 'Hold to peek live camera without guide',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onPeekLiveChanged?.call(!widget.isPeekingLive);
                  },
                  child: ExcludeSemantics(
                    child: Listener(
                      key: const Key('camera_peek_live_button'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (_) {
                        HapticFeedback.selectionClick();
                        widget.onPeekLiveChanged?.call(true);
                      },
                      onPointerUp: (_) => widget.onPeekLiveChanged?.call(false),
                      onPointerCancel: (_) =>
                          widget.onPeekLiveChanged?.call(false),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: ClipOval(
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 14,
                                sigmaY: 14,
                              ),
                              child: AnimatedContainer(
                                duration: stateDuration,
                                curve: AppMotion.easeOutExpo,
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.isPeekingLive
                                      ? AppColors.darkroomPorcelain
                                      : AppColors.darkroomScrim,
                                ),
                                alignment: Alignment.center,
                                child: CameraSoftIcon(
                                  type: widget.isPeekingLive
                                      ? CameraSoftIconType.peekOff
                                      : CameraSoftIconType.peekOn,
                                  size: 17,
                                  color: widget.isPeekingLive
                                      ? AppColors.darkroomCanvas
                                      : Colors.white.withValues(alpha: 0.94),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Center: Opacity slider with gliding % readout directly above the thumb
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const horizontalPad = 14.0;
                      const readoutWidth = 38.0;
                      final usableWidth =
                          (constraints.maxWidth - horizontalPad * 2).clamp(
                            1.0,
                            1000.0,
                          );
                      final range =
                          OverlayTransform.maxOpacity -
                          OverlayTransform.minOpacity;
                      final t =
                          ((widget.transform.opacity -
                                      OverlayTransform.minOpacity) /
                                  range)
                              .clamp(0.0, 1.0);
                      final thumbX = horizontalPad + t * usableWidth;
                      final readoutLeft = (thumbX - readoutWidth / 2).clamp(
                        0.0,
                        (constraints.maxWidth - readoutWidth).clamp(
                          0.0,
                          1000.0,
                        ),
                      );

                      return SizedBox(
                        height: 56,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              top: 2,
                              left: readoutLeft,
                              child: IgnorePointer(
                                child: AnimatedScale(
                                  scale: (_isSliding && !reduceMotion)
                                      ? 1.12
                                      : 1.0,
                                  duration: pressDuration,
                                  curve: AppMotion.easeOutExpo,
                                  child: _ThumbPercentReadout(
                                    width: readoutWidth,
                                    percent: pct,
                                    dimmed: isDimmed,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 48,
                              child: AnimatedOpacity(
                                opacity: sliderOpacity,
                                duration: stateDuration,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 2.5,
                                    activeTrackColor:
                                        AppColors.darkroomPorcelain,
                                    inactiveTrackColor: Colors.white.withValues(
                                      alpha: 0.22,
                                    ),
                                    thumbColor: Colors.white,
                                    overlayColor: Colors.white.withValues(
                                      alpha: 0.14,
                                    ),
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7.0,
                                      elevation: 2,
                                    ),
                                    overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14.0,
                                    ),
                                  ),
                                  child: Slider(
                                    key: const Key('camera_opacity_slider'),
                                    value: widget.transform.opacity,
                                    min: OverlayTransform.minOpacity,
                                    max: OverlayTransform.maxOpacity,
                                    semanticFormatterCallback: (v) =>
                                        '${(v * 100).round()}% guide opacity',
                                    onChangeStart: (_) {
                                      setState(() => _isSliding = true);
                                    },
                                    onChanged: _handleOpacityChanged,
                                    onChangeEnd: (value) {
                                      setState(() => _isSliding = false);
                                      widget.onOpacityChangeEnd?.call(value);
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbPercentReadout extends StatelessWidget {
  const _ThumbPercentReadout({
    required this.width,
    required this.percent,
    required this.dimmed,
  });

  final double width;
  final int percent;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Center(
        child: Text(
          '$percent%',
          maxLines: 1,
          softWrap: false,
          style:
              AppTypography.monoTelemetry(
                color: dimmed
                    ? Colors.white.withValues(alpha: 0.48)
                    : Colors.white.withValues(alpha: 0.96),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ).copyWith(
                height: 1.0,
                shadows: const [
                  Shadow(color: Colors.black87, blurRadius: 6),
                  Shadow(color: Colors.black54, blurRadius: 2),
                ],
              ),
        ),
      ),
    );
  }
}
