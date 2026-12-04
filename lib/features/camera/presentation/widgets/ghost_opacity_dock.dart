import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Minimal horizontal guide-opacity slider with a quick visibility eye toggle
/// at the start and a crisp `%` readout bubble tracking above the thumb.
class GhostOpacityDock extends StatefulWidget {
  const GhostOpacityDock({
    super.key,
    required this.transform,
    required this.onOpacityChanged,
    required this.onToggleVisibility,
    this.onOpacityChangeEnd,
  });

  final OverlayTransform transform;
  final ValueChanged<double> onOpacityChanged;
  final VoidCallback onToggleVisibility;
  final ValueChanged<double>? onOpacityChangeEnd;

  @override
  State<GhostOpacityDock> createState() => _GhostOpacityDockState();
}

class _GhostOpacityDockState extends State<GhostOpacityDock> {
  int _lastHapticPercent = -1;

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
    final isVisible = widget.transform.isVisible;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        height: 62,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Semantics(
              button: true,
              toggled: !isVisible,
              label: isVisible
                  ? 'Hide reference guide'
                  : 'Show reference guide',
              child: Tooltip(
                message: isVisible ? 'Hide guide' : 'Show guide',
                child: Material(
                  type: MaterialType.transparency,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const Key('camera_opacity_eye_button'),
                    customBorder: const CircleBorder(),
                    canRequestFocus: false,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    splashColor: Colors.white.withValues(alpha: 0.18),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onToggleVisibility();
                    },
                    child: SizedBox(
                      width: 44,
                      height: 48,
                      child: Center(
                        child: AnimatedContainer(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.state,
                          ),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isVisible
                                ? const Color(0x7828282C)
                                : AppColors.coralVibrant.withValues(
                                    alpha: 0.22,
                                  ),
                            border: Border.all(
                              color: isVisible
                                  ? Colors.white.withValues(alpha: 0.12)
                                  : AppColors.coralVibrant.withValues(
                                      alpha: 0.65,
                                    ),
                              width: 0.8,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isVisible
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            size: 17,
                            color: isVisible
                                ? Colors.white.withValues(alpha: 0.94)
                                : AppColors.coralVibrant,
                          ),
                        ),
                      ),
                    ),
                  ),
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
                    height: 62,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Positioned(
                          top: 0,
                          left: bubbleLeft,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: isVisible ? 1.0 : 0.45,
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              child: _FloatingPercentBubble(percent: pct),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 48,
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: isVisible ? 1.0 : 0.45,
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 4.0,
                                  activeTrackColor: AppColors.lavender400,
                                  inactiveTrackColor: Colors.white.withValues(
                                    alpha: 0.24,
                                  ),
                                  thumbColor: Colors.white,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 8.5,
                                    elevation: 3,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 18.0,
                                  ),
                                ),
                                child: Slider(
                                  key: const Key('camera_opacity_slider'),
                                  value: widget.transform.opacity,
                                  min: OverlayTransform.minOpacity,
                                  max: OverlayTransform.maxOpacity,
                                  semanticFormatterCallback: (v) =>
                                      '${(v * 100).round()}% guide opacity',
                                  onChanged: _handleOpacityChanged,
                                  onChangeEnd: widget.onOpacityChangeEnd,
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
            const SizedBox(width: 44),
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
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTypography.tabularFigures,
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
