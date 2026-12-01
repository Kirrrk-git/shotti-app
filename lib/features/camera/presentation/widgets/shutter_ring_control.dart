import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/camera/presentation/widgets/shutter_button.dart';

/// Combined shutter button and tactile opacity control.
///
/// Features:
/// - Tap center shutter to capture photo.
/// - Long-press & drag on the shutter button to fluidly adjust guide opacity with live percentage indicator.
/// - Dragging perimeter ring also adjusts opacity.
/// - Prevents duplicate captures while capture is busy.
class ShutterRingControl extends StatefulWidget {
  const ShutterRingControl({
    super.key,
    required this.opacity,
    required this.onOpacityChanged,
    required this.onCapture,
    required this.isCapturing,
    required this.isEnabled,
    this.hasActiveReference = false,
  });

  final double opacity;
  final ValueChanged<double> onOpacityChanged;
  final VoidCallback onCapture;
  final bool isCapturing;
  final bool isEnabled;
  final bool hasActiveReference;

  @override
  State<ShutterRingControl> createState() => _ShutterRingControlState();
}

class _ShutterRingControlState extends State<ShutterRingControl>
    with SingleTickerProviderStateMixin {
  double _lastAngle = 0.0;
  bool _isDraggingRing = false;
  bool _isLongPressDragging = false;
  double _startDragY = 0.0;
  double _initialDragOpacity = 0.35;
  int _lastHapticPercent = -1;

  void _handlePanStart(DragStartDetails details, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final touch = details.localPosition;
    final dist = (touch - center).distance;

    // Perimeter ring drag
    if (dist >= 32 && dist <= 64 && widget.hasActiveReference) {
      _isDraggingRing = true;
      _lastAngle = math.atan2(touch.dy - center.dy, touch.dx - center.dx);
      HapticFeedback.selectionClick();
      setState(() {});
    } else {
      _isDraggingRing = false;
    }
  }

  void _handlePanUpdate(DragUpdateDetails details, Size size) {
    if (!_isDraggingRing || !widget.hasActiveReference) return;

    final center = Offset(size.width / 2, size.height / 2);
    final touch = details.localPosition;
    final currentAngle = math.atan2(touch.dy - center.dy, touch.dx - center.dx);

    var delta = currentAngle - _lastAngle;
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    final newOpacity = (widget.opacity + (delta / (math.pi * 1.5))).clamp(
      0.10,
      1.0,
    );
    _applyOpacity(newOpacity);
    _lastAngle = currentAngle;
  }

  void _handlePanEnd(DragEndDetails details) {
    if (_isDraggingRing) {
      _isDraggingRing = false;
      setState(() {});
    }
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    if (!widget.hasActiveReference) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _isLongPressDragging = true;
      _startDragY = details.globalPosition.dy;
      _initialDragOpacity = widget.opacity;
      _lastHapticPercent = (widget.opacity * 100).round();
    });
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!_isLongPressDragging || !widget.hasActiveReference) return;

    // Dragging up (negative dy) increases opacity; dragging down decreases
    final deltaY = _startDragY - details.globalPosition.dy;
    // 160px drag distance spans from 10% to 100%
    final newOpacity = (_initialDragOpacity + (deltaY / 160.0)).clamp(
      0.10,
      1.0,
    );
    _applyOpacity(newOpacity);
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    if (_isLongPressDragging) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isLongPressDragging = false;
      });
    }
  }

  void _handleLongPressCancel() {
    if (_isLongPressDragging) {
      setState(() {
        _isLongPressDragging = false;
      });
    }
  }

  void _applyOpacity(double newOpacity) {
    widget.onOpacityChanged(newOpacity);
    final currentPercent = (newOpacity * 100).round();
    if (_lastHapticPercent != currentPercent && (currentPercent % 5 == 0)) {
      _lastHapticPercent = currentPercent;
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    const size = 96.0;
    final isAdjusting = _isDraggingRing || _isLongPressDragging;
    final percent = (widget.opacity * 100).round();

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Floating live opacity percentage bubble above shutter button
        if (isAdjusting && widget.hasActiveReference)
          Positioned(
            top: -54,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: isAdjusting ? 1.0 : 0.0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.midnight.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: AppColors.ghost.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ghost.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.opacity_rounded,
                      size: 16,
                      color: AppColors.ghost,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Shutter + Interactive Ring
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer ring track and opacity arc painter with perimeter pan gesture
              if (widget.hasActiveReference)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) => _handlePanStart(d, const Size(size, size)),
                  onPanUpdate: (d) =>
                      _handlePanUpdate(d, const Size(size, size)),
                  onPanEnd: _handlePanEnd,
                  child: CustomPaint(
                    size: const Size(size, size),
                    painter: _OpacityRingPainter(
                      opacity: widget.opacity,
                      isDragging: isAdjusting,
                    ),
                  ),
                ),

              // Center shutter capture button with dedicated tap + long-press drag
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.isEnabled ? widget.onCapture : null,
                onLongPressStart: _handleLongPressStart,
                onLongPressMoveUpdate: _handleLongPressMoveUpdate,
                onLongPressEnd: _handleLongPressEnd,
                onLongPressCancel: _handleLongPressCancel,
                child: AnimatedScale(
                  scale: _isLongPressDragging ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: IgnorePointer(
                    child: ShutterButton(
                      onPressed: widget.isEnabled ? widget.onCapture : null,
                      isCapturing: widget.isCapturing,
                      isEnabled: widget.isEnabled,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OpacityRingPainter extends CustomPainter {
  const _OpacityRingPainter({required this.opacity, required this.isDragging});

  final double opacity;
  final bool isDragging;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4.0;

    // Background track ring
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDragging ? 0.25 : 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isDragging ? 6.0 : 4.0
      ..isAntiAlias = true;
    canvas.drawCircle(center, radius, trackPaint);

    // Glowing aura when dragging
    if (isDragging) {
      final glowPaint = Paint()
        ..color = AppColors.ghost.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      final sweepAngle = (2 * math.pi) * opacity.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        glowPaint,
      );
    }

    // Active opacity arc
    final arcPaint = Paint()
      ..color = isDragging ? AppColors.ghost : AppColors.wisp
      ..style = PaintingStyle.stroke
      ..strokeWidth = isDragging ? 6.0 : 4.5
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final sweepAngle = (2 * math.pi) * opacity.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start at 12 o'clock
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OpacityRingPainter oldDelegate) {
    return oldDelegate.opacity != opacity ||
        oldDelegate.isDragging != isDragging;
  }
}
