import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';

/// Tap-to-focus four-corner reticle with an adjacent vertical brightness slider,
/// rotating monochrome half-white/half-dark sun thumb, and top AE lock toggle.
class FocusExposureReticle extends StatelessWidget {
  const FocusExposureReticle({
    super.key,
    required this.viewportSize,
    required this.focalPoint,
    required this.exposureNormalized,
    required this.isExposureLocked,
    required this.showLockControl,
    required this.pulseId,
    required this.isVisible,
    required this.isActivelyDragging,
    required this.onExposureDelta,
    required this.onDragStateChanged,
    required this.onToggleLock,
  });

  final Size viewportSize;
  final Offset focalPoint;
  final double exposureNormalized;
  final bool isExposureLocked;
  final bool showLockControl;
  final int pulseId;
  final bool isVisible;
  final bool isActivelyDragging;
  final ValueChanged<double> onExposureDelta;
  final ValueChanged<bool> onDragStateChanged;
  final VoidCallback onToggleLock;

  static const double _reticleSize = 62.0;
  static const double _sliderColWidth = 48.0;
  static const double _colGap = 10.0;
  static const double _trackHeight = 118.0;
  static const double _thumbSize = 18.0;
  static const double _lockBtnSize = 48.0;
  static const double _lockGap = 4.0;
  static const double _lockHeaderHeight = _lockBtnSize + _lockGap;
  static const double _totalHeight = _lockHeaderHeight + _trackHeight;
  // Vertical offset from top of slider column to neutral (0.0) center of the sun icon.
  static const double _sunDefaultCenterY =
      _lockHeaderHeight + (_trackHeight / 2.0);
  static const double _reticleTopInset =
      _sunDefaultCenterY - (_reticleSize / 2.0);

  @override
  Widget build(BuildContext context) {
    final placeSliderOnLeft = focalPoint.dx > viewportSize.width - 106.0;
    const totalWidth = _reticleSize + _colGap + _sliderColWidth;

    final maxLeft = (viewportSize.width - totalWidth - 8.0).clamp(8.0, 9999.0);
    final double left;
    if (placeSliderOnLeft) {
      left = (focalPoint.dx - (_sliderColWidth + _colGap + _reticleSize / 2))
          .clamp(8.0, maxLeft);
    } else {
      left = (focalPoint.dx - _reticleSize / 2).clamp(8.0, maxLeft);
    }

    final maxTop = (viewportSize.height - _totalHeight - 8.0).clamp(
      8.0,
      9999.0,
    );
    final top = (focalPoint.dy - _sunDefaultCenterY).clamp(8.0, maxTop);

    final opacity = isVisible ? 1.0 : (isExposureLocked ? 0.54 : 0.0);

    final reticleWidget = Padding(
      padding: const EdgeInsets.only(top: _reticleTopInset),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(pulseId),
        tween: Tween(begin: 1.22, end: 1.0),
        duration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 220),
        ),
        curve: AppMotion.easeOutExpo,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: SizedBox(
          width: _reticleSize,
          height: _reticleSize,
          child: CustomPaint(
            painter: _FocusReticlePainter(
              color: AppColors.darkroomGold,
              isLocked: isExposureLocked,
            ),
          ),
        ),
      ),
    );

    final lockVisible = showLockControl || isExposureLocked;

    final sliderAndLockColumn = SizedBox(
      width: _sliderColWidth,
      height: _totalHeight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _sliderColWidth,
            height: _lockHeaderHeight,
            child: lockVisible
                ? Semantics(
                    button: true,
                    toggled: isExposureLocked,
                    label: isExposureLocked
                        ? 'Unlock brightness'
                        : 'Lock brightness',
                    child: GestureDetector(
                      key: const Key('camera_exposure_lock_button'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onToggleLock();
                      },
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              boxShadow: [
                                BoxShadow(color: Colors.black54, blurRadius: 6),
                              ],
                            ),
                            child: CameraSoftIcon(
                              type: isExposureLocked
                                  ? CameraSoftIconType.lock
                                  : CameraSoftIconType.unlock,
                              size: 18,
                              color: isExposureLocked
                                  ? AppColors.darkroomGold
                                  : Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Semantics(
            slider: true,
            label: 'Exposure compensation',
            value: '${(exposureNormalized * 2.0).toStringAsFixed(1)} EV',
            onIncrease: () => onExposureDelta(0.1),
            onDecrease: () => onExposureDelta(-0.1),
            child: GestureDetector(
              key: const Key('camera_exposure_slider'),
              behavior: HitTestBehavior.opaque,
              onVerticalDragDown: (_) => onDragStateChanged(true),
              onVerticalDragStart: (_) => onDragStateChanged(true),
              onVerticalDragUpdate: (details) {
                // Fine, gradual incremental control (~220px per EV half-range).
                final delta = -details.delta.dy / 220.0;
                onExposureDelta(delta);
              },
              onVerticalDragEnd: (_) => onDragStateChanged(false),
              onVerticalDragCancel: () => onDragStateChanged(false),
              child: SizedBox(
                width: _sliderColWidth,
                height: _trackHeight,
                child: Builder(
                  builder: (context) {
                    final t = ((1.0 - exposureNormalized) / 2.0).clamp(
                      0.0,
                      1.0,
                    );
                    final thumbTop = t * (_trackHeight - _thumbSize);
                    final showLine =
                        isActivelyDragging || exposureNormalized.abs() > 0.02;
                    // Rotate sun rays smoothly across full 360° per half-EV span.
                    final rayAngleRadians = -exposureNormalized * math.pi * 2.0;

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: showLine ? 0.92 : 0.44,
                          child: SizedBox(
                            width: _sliderColWidth,
                            height: _trackHeight,
                            child: CustomPaint(
                              painter: _SplitSliderTrackPainter(
                                thumbTop: thumbTop,
                                thumbSize: _thumbSize,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: thumbTop,
                          child: SizedBox(
                            width: _thumbSize,
                            height: _thumbSize,
                            child: CustomPaint(
                              painter: _ContrastSunPainter(
                                rayAngleRadians: rayAngleRadians,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        ignoring: !isVisible && !isExposureLocked,
        child: AnimatedOpacity(
          opacity: opacity,
          duration: AppMotion.resolveDuration(context, AppMotion.state),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: placeSliderOnLeft
                ? [
                    sliderAndLockColumn,
                    const SizedBox(width: _colGap),
                    reticleWidget,
                  ]
                : [
                    reticleWidget,
                    const SizedBox(width: _colGap),
                    sliderAndLockColumn,
                  ],
          ),
        ),
      ),
    );
  }
}

/// Thin two-segment track that stops cleanly above & below the sun icon without passing through it.
class _SplitSliderTrackPainter extends CustomPainter {
  const _SplitSliderTrackPainter({
    required this.thumbTop,
    required this.thumbSize,
  });

  final double thumbTop;
  final double thumbSize;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2.0;
    const trackInset = 4.0;
    const sunGap = 4.5;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;

    void drawSegment(double y1, double y2) {
      if (y2 - y1 <= 2.0) return;
      final p1 = Offset(centerX, y1);
      final p2 = Offset(centerX, y2);
      canvas.drawLine(p1, p2, shadowPaint);
      canvas.drawLine(p1, p2, linePaint);
    }

    drawSegment(trackInset, thumbTop - sunGap);
    drawSegment(thumbTop + thumbSize + sunGap, size.height - trackInset);
  }

  @override
  bool shouldRepaint(covariant _SplitSliderTrackPainter oldDelegate) =>
      oldDelegate.thumbTop != thumbTop || oldDelegate.thumbSize != thumbSize;
}

/// Crisp half-white / half-transparent sun with short rotating rays.
class _ContrastSunPainter extends CustomPainter {
  const _ContrastSunPainter({required this.rayAngleRadians});

  final double rayAngleRadians;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final coreRadius = size.width * 0.25;
    final rayInner = size.width * 0.36;
    final rayOuter = size.width * 0.44;

    final rayShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;

    final rayPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;

    // 1. Shorter rotating rays around the center sun disc
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rayAngleRadians);
    const rayCount = 8;
    for (int i = 0; i < rayCount; i++) {
      final angle = (i * math.pi * 2.0) / rayCount;
      final p1 = Offset(math.cos(angle) * rayInner, math.sin(angle) * rayInner);
      final p2 = Offset(math.cos(angle) * rayOuter, math.sin(angle) * rayOuter);
      canvas.drawLine(p1, p2, rayShadow);
      canvas.drawLine(p1, p2, rayPaint);
    }
    canvas.restore();

    // 2. Half-white, half-transparent center disc with crisp outline shadow
    final coreRect = Rect.fromCircle(center: center, radius: coreRadius);
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawArc(
      coreRect,
      math.pi / 2,
      math.pi,
      true,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _ContrastSunPainter oldDelegate) =>
      oldDelegate.rayAngleRadians != rayAngleRadians;
}

class _FocusReticlePainter extends CustomPainter {
  const _FocusReticlePainter({required this.color, required this.isLocked});

  final Color color;
  final bool isLocked;

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = isLocked ? 3.2 : 2.8;

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = isLocked ? 2.15 : 1.75;

    const inset = 2.0;
    const arm = 13.0;
    const curve = 6.0;
    final right = size.width - inset;
    final bottom = size.height - inset;

    final corners = Path()
      ..moveTo(inset, inset + arm)
      ..lineTo(inset, inset + curve)
      ..quadraticBezierTo(inset, inset, inset + curve, inset)
      ..lineTo(inset + arm, inset)
      ..moveTo(right - arm, inset)
      ..lineTo(right - curve, inset)
      ..quadraticBezierTo(right, inset, right, inset + curve)
      ..lineTo(right, inset + arm)
      ..moveTo(right, bottom - arm)
      ..lineTo(right, bottom - curve)
      ..quadraticBezierTo(right, bottom, right - curve, bottom)
      ..lineTo(right - arm, bottom)
      ..moveTo(inset + arm, bottom)
      ..lineTo(inset + curve, bottom)
      ..quadraticBezierTo(inset, bottom, inset, bottom - curve)
      ..lineTo(inset, bottom - arm);

    canvas.drawPath(corners, shadowPaint);
    canvas.drawPath(corners, linePaint);
  }

  @override
  bool shouldRepaint(covariant _FocusReticlePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isLocked != isLocked;
}
