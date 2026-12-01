import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Tactile frosted orbital dial surrounding the plain center [shutter] button.
///
/// Supports dragging horizontally or tapping between **Ghost** and **Outline**
/// overlay modes, rotating the active icon smoothly into the 12-o'clock slot
/// and briefly displaying the selected mode name right above the dial.
class OrbitalModeDial extends StatefulWidget {
  const OrbitalModeDial({
    super.key,
    required this.activeMode,
    required this.onModeChanged,
    required this.shutter,
  });

  final OverlayDisplayMode activeMode;
  final ValueChanged<OverlayDisplayMode> onModeChanged;
  final Widget shutter;

  static const double dialDiameter = 188.0;
  static const double widgetHeight = 140.0;
  static const double shutterCenterBottomOffset = 46.0;

  @override
  State<OrbitalModeDial> createState() => _OrbitalModeDialState();
}

class _OrbitalModeDialState extends State<OrbitalModeDial> {
  static const double _sectorAngleRad = 0.74;

  late double _dragOffsetRadians;
  bool _isDragging = false;
  bool _showModeBadge = false;
  Timer? _badgeTimer;

  double _targetForMode(OverlayDisplayMode mode) =>
      mode == OverlayDisplayMode.ghost ? 0.0 : -_sectorAngleRad;

  @override
  void initState() {
    super.initState();
    _dragOffsetRadians = _targetForMode(widget.activeMode);
  }

  @override
  void didUpdateWidget(covariant OrbitalModeDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && oldWidget.activeMode != widget.activeMode) {
      _dragOffsetRadians = _targetForMode(widget.activeMode);
      _flashModeBadge();
    }
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  void _flashModeBadge() {
    _badgeTimer?.cancel();
    setState(() => _showModeBadge = true);
    _badgeTimer = Timer(const Duration(milliseconds: 1150), () {
      if (mounted) {
        setState(() => _showModeBadge = false);
      }
    });
  }

  void _selectMode(OverlayDisplayMode mode) {
    if (mode == widget.activeMode) return;
    HapticFeedback.selectionClick();
    widget.onModeChanged(mode);
    _flashModeBadge();
  }

  void _onDragStart(DragStartDetails details) {
    setState(() => _isDragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffsetRadians = (_dragOffsetRadians + details.delta.dx * 0.0115)
          .clamp(-_sectorAngleRad * 1.15, _sectorAngleRad * 0.15);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final nextMode = _dragOffsetRadians < -_sectorAngleRad / 2
        ? OverlayDisplayMode.outline
        : OverlayDisplayMode.ghost;
    setState(() {
      _isDragging = false;
      _dragOffsetRadians = _targetForMode(nextMode);
    });
    if (nextMode != widget.activeMode) {
      HapticFeedback.selectionClick();
      widget.onModeChanged(nextMode);
      _flashModeBadge();
    }
  }

  @override
  Widget build(BuildContext context) {
    const size = OrbitalModeDial.dialDiameter;
    const height = OrbitalModeDial.widgetHeight;
    const center = Offset(
      size / 2,
      height - OrbitalModeDial.shutterCenterBottomOffset,
    );
    const orbitRadius = 64.0;

    final targetRotation = _targetForMode(widget.activeMode);
    final reduceMotion = AppMotion.reduceMotion(context);
    final activeAccent = widget.activeMode == OverlayDisplayMode.ghost
        ? AppColors.studioMint
        : AppColors.lavender400;

    return SizedBox(
      width: size,
      height: height,
      child: GestureDetector(
        key: const Key('camera_mode_dial'),
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            end: _isDragging ? _dragOffsetRadians : targetRotation,
          ),
          duration: (_isDragging || reduceMotion)
              ? Duration.zero
              : AppMotion.resolveDuration(context, AppMotion.transition),
          curve: AppMotion.easeOutExpo,
          builder: (context, rotationRad, _) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Short-lived mode label popup right above the 12-o'clock indicator arc
                Positioned(
                  left: 0,
                  right: 0,
                  top: (center.dy - size / 2) - 34,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedOpacity(
                        opacity: _showModeBadge ? 1.0 : 0.0,
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.state,
                        ),
                        child: AnimatedScale(
                          scale: _showModeBadge ? 1.0 : 0.9,
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.state,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.62),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: activeAccent.withValues(alpha: 0.65),
                                  ),
                                ),
                                child: Text(
                                  '${widget.activeMode.label} mode',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Frosted circular dome behind the shutter
                Positioned(
                  left: 0,
                  top: center.dy - size / 2,
                  width: size,
                  height: size,
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.36),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.12),
                              Colors.black.withValues(alpha: 0.24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Luminous 12-o'clock indicator arc
                Positioned(
                  left: 0,
                  top: center.dy - size / 2,
                  width: size,
                  height: size,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _TopSelectionArcPainter(
                        accentColor: activeAccent,
                      ),
                    ),
                  ),
                ),

                // Ghost (slot 0) and Outline (slot 1) along the upper dial arc
                ...OverlayDisplayMode.values.map((mode) {
                  final slot = mode == OverlayDisplayMode.ghost ? 0 : 1;
                  final angle =
                      -math.pi / 2 + slot * _sectorAngleRad + rotationRad;
                  final x = center.dx + orbitRadius * math.cos(angle);
                  final y = center.dy + orbitRadius * math.sin(angle);
                  final isSelected = widget.activeMode == mode;

                  final itemKey = mode == OverlayDisplayMode.ghost
                      ? const Key('camera_dial_ghost')
                      : const Key('camera_dial_outline');
                  final accent = mode == OverlayDisplayMode.ghost
                      ? AppColors.studioMint
                      : AppColors.lavender400;
                  final color = isSelected
                      ? accent
                      : Colors.white.withValues(alpha: 0.72);

                  return Positioned(
                    left: x - 22,
                    top: y - 22,
                    width: 44,
                    height: 44,
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: '${mode.label} overlay mode',
                      child: Tooltip(
                        message: '${mode.label} mode',
                        child: GestureDetector(
                          key: itemKey,
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectMode(mode),
                          child: Center(
                            child: AnimatedScale(
                              scale: isSelected ? 1.12 : 0.95,
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.state,
                              ),
                              child: mode == OverlayDisplayMode.ghost
                                  ? Icon(
                                      Icons.blur_on_rounded,
                                      size: 22,
                                      color: color,
                                    )
                                  : CustomPaint(
                                      size: const Size(21, 21),
                                      painter: _OutlineContourIconPainter(
                                        color: color,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                // Centered plain Shutter button
                Positioned(
                  left: center.dx - 34,
                  top: center.dy - 34,
                  width: 68,
                  height: 68,
                  child: widget.shutter,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Crisp custom contour silhouette icon representing **Outline** guide mode.
class _OutlineContourIconPainter extends CustomPainter {
  const _OutlineContourIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head contour
    canvas.drawCircle(Offset(w * 0.50, h * 0.30), w * 0.17, stroke);

    // Shoulders / bust contour arc
    final shoulders = Path()
      ..moveTo(w * 0.18, h * 0.84)
      ..cubicTo(w * 0.20, h * 0.56, w * 0.35, h * 0.52, w * 0.50, h * 0.52)
      ..cubicTo(w * 0.65, h * 0.52, w * 0.80, h * 0.56, w * 0.82, h * 0.84);
    canvas.drawPath(shoulders, stroke);

    // Symmetrical 4 right-angle corners framing the contour silhouette
    final tick = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const m = 0.08;
    const arm = 0.18;

    canvas.drawLine(Offset(w * m, h * (m + arm)), Offset(w * m, h * m), tick);
    canvas.drawLine(Offset(w * m, h * m), Offset(w * (m + arm), h * m), tick);

    canvas.drawLine(
      Offset(w * (1 - m - arm), h * m),
      Offset(w * (1 - m), h * m),
      tick,
    );
    canvas.drawLine(
      Offset(w * (1 - m), h * m),
      Offset(w * (1 - m), h * (m + arm)),
      tick,
    );

    canvas.drawLine(
      Offset(w * m, h * (1 - m - arm)),
      Offset(w * m, h * (1 - m)),
      tick,
    );
    canvas.drawLine(
      Offset(w * m, h * (1 - m)),
      Offset(w * (m + arm), h * (1 - m)),
      tick,
    );

    canvas.drawLine(
      Offset(w * (1 - m - arm), h * (1 - m)),
      Offset(w * (1 - m), h * (1 - m)),
      tick,
    );
    canvas.drawLine(
      Offset(w * (1 - m), h * (1 - m - arm)),
      Offset(w * (1 - m), h * (1 - m)),
      tick,
    );
  }

  @override
  bool shouldRepaint(covariant _OutlineContourIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _TopSelectionArcPainter extends CustomPainter {
  const _TopSelectionArcPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(2.5);
    final paint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const sweep = 0.54;
    canvas.drawArc(arcRect, -math.pi / 2 - sweep / 2, sweep, false, paint);
  }

  @override
  bool shouldRepaint(covariant _TopSelectionArcPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
