import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Minimal horizontal guide-opacity slider with a transient `%` bubble while
/// dragging and a right hold-to-peek-live button.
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
    final sliderOpacity = (widget.transform.isVisible && !widget.isPeekingLive)
        ? 1.0
        : 0.45;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: 48,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 36,
              child: Text(
                '$pct%',
                maxLines: 1,
                softWrap: false,
                style: AppTypography.monoTelemetry(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: widget.isPeekingLive
                      ? AppColors.studioMint
                      : Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const horizontalPad = 18.0;
                  const bubbleWidth = 46.0;
                  final usableWidth = (constraints.maxWidth - horizontalPad * 2)
                      .clamp(1.0, 1000.0);
                  final range =
                      OverlayTransform.maxOpacity - OverlayTransform.minOpacity;
                  final t =
                      ((widget.transform.opacity -
                                  OverlayTransform.minOpacity) /
                              range)
                          .clamp(0.0, 1.0);
                  final thumbX = horizontalPad + t * usableWidth;
                  final bubbleLeft = (thumbX - bubbleWidth / 2).clamp(
                    0.0,
                    (constraints.maxWidth - bubbleWidth).clamp(0.0, 1000.0),
                  );

                  return SizedBox(
                    height: 44,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        if (_isSliding)
                          Positioned(
                            top: -24,
                            left: bubbleLeft,
                            child: IgnorePointer(
                              child: _FloatingPercentBubble(percent: pct),
                            ),
                          ),
                        Positioned.fill(
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: sliderOpacity,
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3.5,
                                  activeTrackColor: AppColors.clayHighlight,
                                  inactiveTrackColor: Colors.white.withValues(
                                    alpha: 0.24,
                                  ),
                                  thumbColor: Colors.white,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 8.0,
                                    elevation: 2,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 16.0,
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
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Semantics(
              button: true,
              toggled: widget.isPeekingLive,
              label: 'Hold to peek live camera without guide',
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onPeekLiveChanged?.call(!widget.isPeekingLive);
              },
              child: ExcludeSemantics(
                child: Tooltip(
                  message: 'Hold to peek live',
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
                        child: AnimatedContainer(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.state,
                          ),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.isPeekingLive
                                ? AppColors.studioMint.withValues(alpha: 0.26)
                                : const Color(0x7828282C),
                            border: Border.all(
                              color: widget.isPeekingLive
                                  ? AppColors.studioMint.withValues(alpha: 0.85)
                                  : Colors.white.withValues(alpha: 0.14),
                              width: 0.8,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            widget.isPeekingLive
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 17,
                            color: widget.isPeekingLive
                                ? AppColors.studioMint
                                : Colors.white.withValues(alpha: 0.94),
                          ),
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
    );
  }
}

class _FloatingPercentBubble extends StatelessWidget {
  const _FloatingPercentBubble({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 21,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            '$percent%',
            maxLines: 1,
            softWrap: false,
            style: AppTypography.monoTelemetry(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(10, 4.5),
          painter: _BubbleCaretPainter(
            color: Colors.white.withValues(alpha: 0.94),
          ),
        ),
      ],
    );
  }
}

class _BubbleCaretPainter extends CustomPainter {
  const _BubbleCaretPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _BubbleCaretPainter oldDelegate) =>
      oldDelegate.color != color;
}
