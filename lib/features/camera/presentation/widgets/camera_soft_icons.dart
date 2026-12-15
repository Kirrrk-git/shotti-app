import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Soft-rounded, editorial vector icon set for Shotti's Camera & Darkroom Review.
///
/// Mirrors the tactile `StrokeCap.round`, `StrokeJoin.round`, and organic bezier
/// curvature of Shotti's main Studio, Discover, and Vault icons so the viewfinder
/// and post-capture review feel unmistakably crafted for Shotti.
enum CameraSoftIconType {
  back,
  chevronRight,
  chevronDown,
  close,
  flashOn,
  flashOff,
  tools,
  flipLens,
  timer,
  grid,
  lock,
  unlock,
  more,
  mirror,
  matchFrame,
  reset,
  peekOn,
  peekOff,
  guideStack,
  gallery,
  retake,
  tone,
  share,
  diptych,
  check,
  camera,
  circle,
  compareArrows,
  trash,
}

class CameraSoftIcon extends StatelessWidget {
  const CameraSoftIcon({
    super.key,
    required this.type,
    required this.color,
    this.size = 22.0,
    this.strokeWidth = 1.75,
  });

  final CameraSoftIconType type;
  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _CameraSoftIconPainter(
          type: type,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _CameraSoftIconPainter extends CustomPainter {
  const _CameraSoftIconPainter({
    required this.type,
    required this.color,
    required this.strokeWidth,
  });

  final CameraSoftIconType type;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double s = size.shortestSide;
    final double sw = strokeWidth * (s / 22.0);

    final Paint strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case CameraSoftIconType.back:
        _paintBack(canvas, w, h, strokePaint);
      case CameraSoftIconType.chevronRight:
        _paintChevronRight(canvas, w, h, strokePaint);
      case CameraSoftIconType.chevronDown:
        _paintChevronDown(canvas, w, h, strokePaint);
      case CameraSoftIconType.close:
        _paintClose(canvas, w, h, strokePaint);
      case CameraSoftIconType.flashOn:
        _paintFlash(canvas, w, h, strokePaint, fillPaint, isOff: false);
      case CameraSoftIconType.flashOff:
        _paintFlash(canvas, w, h, strokePaint, fillPaint, isOff: true);
      case CameraSoftIconType.tools:
        _paintTools(canvas, w, h, strokePaint, fillPaint);
      case CameraSoftIconType.flipLens:
        _paintFlipLens(canvas, w, h, strokePaint);
      case CameraSoftIconType.timer:
        _paintTimer(canvas, w, h, strokePaint);
      case CameraSoftIconType.grid:
        _paintGrid(canvas, w, h, strokePaint);
      case CameraSoftIconType.lock:
        _paintLock(canvas, w, h, strokePaint, fillPaint, isLocked: true);
      case CameraSoftIconType.unlock:
        _paintLock(canvas, w, h, strokePaint, fillPaint, isLocked: false);
      case CameraSoftIconType.more:
        _paintMore(canvas, w, h, fillPaint);
      case CameraSoftIconType.mirror:
        _paintMirror(canvas, w, h, strokePaint, fillPaint);
      case CameraSoftIconType.matchFrame:
        _paintMatchFrame(canvas, w, h, strokePaint);
      case CameraSoftIconType.reset:
        _paintReset(canvas, w, h, strokePaint);
      case CameraSoftIconType.peekOn:
        _paintPeek(canvas, w, h, strokePaint, fillPaint, isOff: false);
      case CameraSoftIconType.peekOff:
        _paintPeek(canvas, w, h, strokePaint, fillPaint, isOff: true);
      case CameraSoftIconType.guideStack:
        _paintGuideStack(canvas, w, h, strokePaint, fillPaint);
      case CameraSoftIconType.gallery:
        _paintGallery(canvas, w, h, strokePaint, fillPaint);
      case CameraSoftIconType.retake:
        _paintRetake(canvas, w, h, strokePaint);
      case CameraSoftIconType.tone:
        _paintTone(canvas, w, h, strokePaint);
      case CameraSoftIconType.share:
        _paintShare(canvas, w, h, strokePaint);
      case CameraSoftIconType.diptych:
        _paintDiptych(canvas, w, h, strokePaint);
      case CameraSoftIconType.check:
        _paintCheck(canvas, w, h, strokePaint);
      case CameraSoftIconType.camera:
        _paintCamera(canvas, w, h, strokePaint);
      case CameraSoftIconType.circle:
        _paintCircle(canvas, w, h, strokePaint);
      case CameraSoftIconType.compareArrows:
        _paintCompareArrows(canvas, w, h, strokePaint);
      case CameraSoftIconType.trash:
        _paintTrash(canvas, w, h, strokePaint);
    }
  }

  void _paintBack(Canvas canvas, double w, double h, Paint strokePaint) {
    final Path chevron = Path()
      ..moveTo(w * 0.62, h * 0.22)
      ..quadraticBezierTo(w * 0.44, h * 0.40, w * 0.36, h * 0.475)
      ..quadraticBezierTo(w * 0.33, h * 0.50, w * 0.36, h * 0.525)
      ..quadraticBezierTo(w * 0.44, h * 0.60, w * 0.62, h * 0.78);
    canvas.drawPath(chevron, strokePaint);
  }

  void _paintChevronRight(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
  ) {
    final Path chevron = Path()
      ..moveTo(w * 0.38, h * 0.22)
      ..quadraticBezierTo(w * 0.56, h * 0.40, w * 0.64, h * 0.475)
      ..quadraticBezierTo(w * 0.67, h * 0.50, w * 0.64, h * 0.525)
      ..quadraticBezierTo(w * 0.56, h * 0.60, w * 0.38, h * 0.78);
    canvas.drawPath(chevron, strokePaint);
  }

  void _paintChevronDown(Canvas canvas, double w, double h, Paint strokePaint) {
    final Path chevron = Path()
      ..moveTo(w * 0.22, h * 0.38)
      ..quadraticBezierTo(w * 0.40, h * 0.56, w * 0.475, h * 0.64)
      ..quadraticBezierTo(w * 0.50, h * 0.67, w * 0.525, h * 0.64)
      ..quadraticBezierTo(w * 0.60, h * 0.56, w * 0.78, h * 0.38);
    canvas.drawPath(chevron, strokePaint);
  }

  void _paintClose(Canvas canvas, double w, double h, Paint strokePaint) {
    canvas.drawLine(
      Offset(w * 0.27, h * 0.27),
      Offset(w * 0.73, h * 0.73),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.73, h * 0.27),
      Offset(w * 0.27, h * 0.73),
      strokePaint,
    );
  }

  void _paintFlash(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint, {
    required bool isOff,
  }) {
    // Classic balanced lightning silhouette with subtle soft-rounded corners
    final Path bolt = Path()
      ..moveTo(w * 0.54, h * 0.14)
      ..lineTo(w * 0.28, h * 0.50)
      ..quadraticBezierTo(w * 0.25, h * 0.53, w * 0.30, h * 0.53)
      ..lineTo(w * 0.48, h * 0.53)
      ..lineTo(w * 0.43, h * 0.85)
      ..quadraticBezierTo(w * 0.42, h * 0.88, w * 0.45, h * 0.85)
      ..lineTo(w * 0.72, h * 0.50)
      ..quadraticBezierTo(w * 0.75, h * 0.47, w * 0.70, h * 0.47)
      ..lineTo(w * 0.52, h * 0.47)
      ..lineTo(w * 0.57, h * 0.15)
      ..quadraticBezierTo(w * 0.58, h * 0.12, w * 0.54, h * 0.14)
      ..close();

    if (!isOff) {
      canvas.drawPath(bolt, fillPaint);
      final Paint softEdge = Paint()
        ..color = strokePaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokePaint.strokeWidth * 0.45
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(bolt, softEdge);
      return;
    }

    canvas.saveLayer(Offset.zero & Size(w, h), Paint());
    canvas.drawPath(bolt, strokePaint);
    final Paint knockout = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokePaint.strokeWidth * 2.4;
    canvas.drawLine(
      Offset(w * 0.20, h * 0.20),
      Offset(w * 0.80, h * 0.80),
      knockout,
    );
    canvas.drawLine(
      Offset(w * 0.20, h * 0.20),
      Offset(w * 0.80, h * 0.80),
      strokePaint,
    );
    canvas.restore();
  }

  void _paintTools(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final double topY = h * 0.34;
    final double botY = h * 0.66;
    final double topKnobX = w * 0.64;
    final double botKnobX = w * 0.36;
    final double r = w * 0.085;

    // Top track split around pill knob
    canvas.drawLine(
      Offset(w * 0.18, topY),
      Offset(topKnobX - r * 1.35, topY),
      strokePaint,
    );
    canvas.drawLine(
      Offset(topKnobX + r * 1.35, topY),
      Offset(w * 0.82, topY),
      strokePaint,
    );
    canvas.drawCircle(Offset(topKnobX, topY), r, strokePaint);

    // Bottom track split around pill knob
    canvas.drawLine(
      Offset(w * 0.18, botY),
      Offset(botKnobX - r * 1.35, botY),
      strokePaint,
    );
    canvas.drawLine(
      Offset(botKnobX + r * 1.35, botY),
      Offset(w * 0.82, botY),
      strokePaint,
    );
    canvas.drawCircle(Offset(botKnobX, botY), r, strokePaint);
  }

  void _paintFlipLens(Canvas canvas, double w, double h, Paint strokePaint) {
    final Offset center = Offset(w * 0.50, h * 0.50);
    final double radius = w * 0.32;
    final Rect oval = Rect.fromCircle(center: center, radius: radius);

    const double topStart = -math.pi * 0.86;
    const double sweep = math.pi * 0.72;
    canvas.drawArc(oval, topStart, sweep, false, strokePaint);
    _drawArcChevron(
      canvas,
      center: center,
      radius: radius,
      endAngle: topStart + sweep,
      wingLength: w * 0.14,
      paint: strokePaint,
    );

    const double bottomStart = math.pi * 0.14;
    canvas.drawArc(oval, bottomStart, sweep, false, strokePaint);
    _drawArcChevron(
      canvas,
      center: center,
      radius: radius,
      endAngle: bottomStart + sweep,
      wingLength: w * 0.14,
      paint: strokePaint,
    );
  }

  void _drawArcChevron(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double endAngle,
    required double wingLength,
    required Paint paint,
    bool counterClockwise = false,
  }) {
    final Offset tip = Offset(
      center.dx + radius * math.cos(endAngle),
      center.dy + radius * math.sin(endAngle),
    );
    final double backChordAngle = counterClockwise
        ? endAngle + (102 * math.pi / 180)
        : endAngle - (102 * math.pi / 180);
    const double halfOpenAngle = 42 * math.pi / 180;
    final Offset w1 = Offset(
      tip.dx + wingLength * math.cos(backChordAngle + halfOpenAngle),
      tip.dy + wingLength * math.sin(backChordAngle + halfOpenAngle),
    );
    final Offset w2 = Offset(
      tip.dx + wingLength * math.cos(backChordAngle - halfOpenAngle),
      tip.dy + wingLength * math.sin(backChordAngle - halfOpenAngle),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w1.dx, w1.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(w2.dx, w2.dy),
      paint,
    );
  }

  Path _roundedTrianglePath(Offset a, Offset b, Offset c, double radius) {
    Offset towards(Offset from, Offset to, double dist) {
      final Offset delta = to - from;
      final double len = delta.distance;
      if (len == 0) return from;
      return from + delta * (math.min(dist / len, 0.45));
    }

    final Offset abStart = towards(a, b, radius);
    final Offset acStart = towards(a, c, radius);
    final Offset baStart = towards(b, a, radius);
    final Offset bcStart = towards(b, c, radius);
    final Offset cbStart = towards(c, b, radius);
    final Offset caStart = towards(c, a, radius);

    return Path()
      ..moveTo(abStart.dx, abStart.dy)
      ..lineTo(baStart.dx, baStart.dy)
      ..quadraticBezierTo(b.dx, b.dy, bcStart.dx, bcStart.dy)
      ..lineTo(cbStart.dx, cbStart.dy)
      ..quadraticBezierTo(c.dx, c.dy, caStart.dx, caStart.dy)
      ..lineTo(acStart.dx, acStart.dy)
      ..quadraticBezierTo(a.dx, a.dy, abStart.dx, abStart.dy)
      ..close();
  }

  void _paintTimer(Canvas canvas, double w, double h, Paint strokePaint) {
    final Offset center = Offset(w * 0.50, h * 0.55);
    final double radius = w * 0.31;
    canvas.drawCircle(center, radius, strokePaint);
    // Soft top crown stem
    canvas.drawLine(
      Offset(w * 0.42, h * 0.15),
      Offset(w * 0.58, h * 0.15),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.15),
      Offset(w * 0.50, h * 0.24),
      strokePaint,
    );
    // Angled hand
    canvas.drawLine(
      center,
      Offset(center.dx + radius * 0.46, center.dy - radius * 0.46),
      strokePaint,
    );
  }

  void _paintGrid(Canvas canvas, double w, double h, Paint strokePaint) {
    final double x1 = w * 0.36;
    final double x2 = w * 0.64;
    final double y1 = h * 0.36;
    final double y2 = h * 0.64;
    final double min = w * 0.18;
    final double max = w * 0.82;

    canvas.drawLine(Offset(x1, min), Offset(x1, max), strokePaint);
    canvas.drawLine(Offset(x2, min), Offset(x2, max), strokePaint);
    canvas.drawLine(Offset(min, y1), Offset(max, y1), strokePaint);
    canvas.drawLine(Offset(min, y2), Offset(max, y2), strokePaint);
  }

  void _paintLock(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint, {
    required bool isLocked,
  }) {
    final RRect body = RRect.fromLTRBR(
      w * 0.24,
      h * 0.46,
      w * 0.76,
      h * 0.84,
      Radius.circular(w * 0.13),
    );
    canvas.drawRRect(body, strokePaint);

    // Subtle keyhole dot inside body
    canvas.drawCircle(Offset(w * 0.50, h * 0.65), w * 0.05, fillPaint);

    final Path shackle = Path()
      ..moveTo(w * 0.34, h * 0.46)
      ..lineTo(w * 0.34, h * 0.33)
      ..cubicTo(
        w * 0.34,
        h * 0.17,
        w * 0.66,
        h * 0.17,
        w * 0.66,
        isLocked ? h * 0.33 : h * 0.27,
      );
    if (isLocked) {
      shackle.lineTo(w * 0.66, h * 0.46);
    }
    canvas.drawPath(shackle, strokePaint);
  }

  void _paintMore(Canvas canvas, double w, double h, Paint fillPaint) {
    final double r = w * 0.072;
    final double cy = h * 0.50;
    canvas.drawCircle(Offset(w * 0.24, cy), r, fillPaint);
    canvas.drawCircle(Offset(w * 0.50, cy), r, fillPaint);
    canvas.drawCircle(Offset(w * 0.76, cy), r, fillPaint);
  }

  void _paintMirror(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    // Center symmetry axis (3 dashed segments)
    final double axisX = w * 0.50;
    canvas.drawLine(
      Offset(axisX, h * 0.16),
      Offset(axisX, h * 0.28),
      strokePaint,
    );
    canvas.drawLine(
      Offset(axisX, h * 0.43),
      Offset(axisX, h * 0.57),
      strokePaint,
    );
    canvas.drawLine(
      Offset(axisX, h * 0.72),
      Offset(axisX, h * 0.84),
      strokePaint,
    );

    // Left filled + stroked right-angled triangle
    final Path leftTriangle = _roundedTrianglePath(
      Offset(w * 0.37, h * 0.27),
      Offset(w * 0.17, h * 0.71),
      Offset(w * 0.37, h * 0.71),
      w * 0.045,
    );
    canvas.drawPath(leftTriangle, fillPaint);
    canvas.drawPath(leftTriangle, strokePaint);

    // Right mirrored stroked right-angled triangle
    final Path rightTriangle = _roundedTrianglePath(
      Offset(w * 0.63, h * 0.27),
      Offset(w * 0.83, h * 0.71),
      Offset(w * 0.63, h * 0.71),
      w * 0.045,
    );
    canvas.drawPath(rightTriangle, strokePaint);
  }

  void _paintMatchFrame(Canvas canvas, double w, double h, Paint strokePaint) {
    // Outer rounded frame with opposing inner fit-to-frame L-brackets
    final RRect frame = RRect.fromLTRBR(
      w * 0.14,
      h * 0.21,
      w * 0.86,
      h * 0.79,
      Radius.circular(w * 0.13),
    );
    canvas.drawRRect(frame, strokePaint);

    canvas.drawPath(
      Path()
        ..moveTo(w * 0.30, h * 0.46)
        ..lineTo(w * 0.30, h * 0.35)
        ..lineTo(w * 0.42, h * 0.35),
      strokePaint,
    );

    canvas.drawPath(
      Path()
        ..moveTo(w * 0.70, h * 0.54)
        ..lineTo(w * 0.70, h * 0.65)
        ..lineTo(w * 0.58, h * 0.65),
      strokePaint,
    );
  }

  void _paintReset(Canvas canvas, double w, double h, Paint strokePaint) {
    final Offset center = Offset(w * 0.50, h * 0.50);
    final double radius = w * 0.31;
    const double start = -math.pi * 0.78;
    const double sweep = math.pi * 1.56;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      strokePaint,
    );
    _drawArcChevron(
      canvas,
      center: center,
      radius: radius,
      endAngle: start,
      wingLength: w * 0.145,
      paint: strokePaint,
      counterClockwise: true,
    );
  }

  void _paintPeek(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint, {
    required bool isOff,
  }) {
    final Path almond = Path()
      ..moveTo(w * 0.14, h * 0.50)
      ..cubicTo(w * 0.28, h * 0.26, w * 0.72, h * 0.26, w * 0.86, h * 0.50)
      ..cubicTo(w * 0.72, h * 0.74, w * 0.28, h * 0.74, w * 0.14, h * 0.50)
      ..close();

    if (!isOff) {
      canvas.drawPath(almond, strokePaint);
      canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.115, fillPaint);
      return;
    }

    canvas.saveLayer(Offset.zero & Size(w, h), Paint());
    canvas.drawPath(almond, strokePaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.115, fillPaint);
    final Paint knockout = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokePaint.strokeWidth * 2.4;
    canvas.drawLine(
      Offset(w * 0.21, h * 0.21),
      Offset(w * 0.79, h * 0.79),
      knockout,
    );
    canvas.drawLine(
      Offset(w * 0.21, h * 0.21),
      Offset(w * 0.79, h * 0.79),
      strokePaint,
    );
    canvas.restore();
  }

  void _paintGuideStack(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    Path rotatedCard(Offset center, double angleDeg) {
      final RRect rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.44, height: h * 0.58),
        Radius.circular(w * 0.12),
      );
      final Matrix4 matrix = Matrix4.identity()
        ..translateByDouble(center.dx, center.dy, 0.0, 1.0)
        ..rotateZ(angleDeg * math.pi / 180);
      return (Path()..addRRect(rrect)).transform(matrix.storage);
    }

    final Path backCard = rotatedCard(Offset(w * 0.39, h * 0.53), -11);
    final Path frontCard = rotatedCard(Offset(w * 0.60, h * 0.48), 8);

    // Subtle translucent back print + crisp front print matching Shotti's Discover card pair
    canvas.drawPath(
      backCard,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokePaint.strokeWidth * 0.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      frontCard,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(frontCard, strokePaint);
  }

  void _paintGallery(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final RRect frame = RRect.fromLTRBR(
      w * 0.16,
      h * 0.19,
      w * 0.84,
      h * 0.81,
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(frame, strokePaint);
    // Gentle curved horizon hill
    final Path hill = Path()
      ..moveTo(w * 0.19, h * 0.69)
      ..cubicTo(w * 0.34, h * 0.49, w * 0.46, h * 0.50, w * 0.59, h * 0.64)
      ..quadraticBezierTo(w * 0.70, h * 0.55, w * 0.82, h * 0.66);
    canvas.drawPath(hill, strokePaint);
    // Soft sun dot
    canvas.drawCircle(Offset(w * 0.66, h * 0.37), w * 0.065, fillPaint);
  }

  void _paintRetake(Canvas canvas, double w, double h, Paint strokePaint) {
    final Offset center = Offset(w * 0.51, h * 0.50);
    final double radius = w * 0.31;
    const double start = -math.pi * 0.78;
    const double sweep = math.pi * 1.62;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      strokePaint,
    );
    final Offset tip = Offset(
      center.dx + radius * math.cos(start),
      center.dy + radius * math.sin(start),
    );
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx - w * 0.01, tip.dy - h * 0.15)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(tip.dx + w * 0.15, tip.dy + h * 0.03),
      strokePaint,
    );
  }

  void _paintTone(Canvas canvas, double w, double h, Paint strokePaint) {
    // Creative tri-lens interlocking aperture mark
    final double r = w * 0.185;
    canvas.drawCircle(Offset(w * 0.50, h * 0.35), r, strokePaint);
    canvas.drawCircle(Offset(w * 0.35, h * 0.61), r, strokePaint);
    canvas.drawCircle(Offset(w * 0.65, h * 0.61), r, strokePaint);
  }

  void _paintShare(Canvas canvas, double w, double h, Paint strokePaint) {
    // Soft curved tray
    final Path tray = Path()
      ..moveTo(w * 0.22, h * 0.55)
      ..lineTo(w * 0.22, h * 0.71)
      ..quadraticBezierTo(w * 0.22, h * 0.82, w * 0.33, h * 0.82)
      ..lineTo(w * 0.67, h * 0.82)
      ..quadraticBezierTo(w * 0.78, h * 0.82, w * 0.78, h * 0.71)
      ..lineTo(w * 0.78, h * 0.55);
    canvas.drawPath(tray, strokePaint);

    // Upward rounded arrow
    canvas.drawLine(
      Offset(w * 0.50, h * 0.63),
      Offset(w * 0.50, h * 0.20),
      strokePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.35, h * 0.34)
        ..quadraticBezierTo(w * 0.45, h * 0.24, w * 0.50, h * 0.20)
        ..quadraticBezierTo(w * 0.55, h * 0.24, w * 0.65, h * 0.34),
      strokePaint,
    );
  }

  void _paintDiptych(Canvas canvas, double w, double h, Paint strokePaint) {
    // Two side-by-side soft rounded photo frames inside subtle outer spacing
    final RRect leftFrame = RRect.fromLTRBR(
      w * 0.14,
      h * 0.22,
      w * 0.46,
      h * 0.78,
      Radius.circular(w * 0.09),
    );
    final RRect rightFrame = RRect.fromLTRBR(
      w * 0.54,
      h * 0.22,
      w * 0.86,
      h * 0.78,
      Radius.circular(w * 0.09),
    );
    canvas.drawRRect(leftFrame, strokePaint);
    canvas.drawRRect(rightFrame, strokePaint);
  }

  void _paintCheck(Canvas canvas, double w, double h, Paint strokePaint) {
    final Path path = Path()
      ..moveTo(w * 0.23, h * 0.53)
      ..quadraticBezierTo(w * 0.34, h * 0.65, w * 0.42, h * 0.72)
      ..quadraticBezierTo(w * 0.56, h * 0.52, w * 0.77, h * 0.30);
    canvas.drawPath(path, strokePaint);
  }

  void _paintCamera(Canvas canvas, double w, double h, Paint strokePaint) {
    final double l = w * 0.14;
    final double r = w * 0.86;
    final double top = h * 0.32;
    final double bot = h * 0.80;
    final double corner = w * 0.14;

    final Path body = Path()
      ..moveTo(l + corner, top)
      ..lineTo(w * 0.30, top)
      ..cubicTo(w * 0.34, top, w * 0.36, h * 0.20, w * 0.40, h * 0.20)
      ..lineTo(w * 0.60, h * 0.20)
      ..cubicTo(w * 0.64, h * 0.20, w * 0.66, top, w * 0.70, top)
      ..lineTo(r - corner, top)
      ..quadraticBezierTo(r, top, r, top + corner)
      ..lineTo(r, bot - corner)
      ..quadraticBezierTo(r, bot, r - corner, bot)
      ..lineTo(l + corner, bot)
      ..quadraticBezierTo(l, bot, l, bot - corner)
      ..lineTo(l, top + corner)
      ..quadraticBezierTo(l, top, l + corner, top)
      ..close();

    canvas.drawPath(body, strokePaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.56), w * 0.135, strokePaint);
  }

  void _paintCircle(Canvas canvas, double w, double h, Paint strokePaint) {
    // Two gentle overlapping profiles / circle mark
    canvas.drawCircle(Offset(w * 0.38, h * 0.36), w * 0.13, strokePaint);
    canvas.drawCircle(Offset(w * 0.65, h * 0.38), w * 0.11, strokePaint);

    final Path frontShoulder = Path()
      ..moveTo(w * 0.18, h * 0.78)
      ..cubicTo(w * 0.18, h * 0.60, w * 0.58, h * 0.60, w * 0.58, h * 0.78);
    final Path backShoulder = Path()
      ..moveTo(w * 0.60, h * 0.65)
      ..cubicTo(w * 0.70, h * 0.61, w * 0.83, h * 0.66, w * 0.83, h * 0.78);
    canvas.drawPath(frontShoulder, strokePaint);
    canvas.drawPath(backShoulder, strokePaint);
  }

  void _paintCompareArrows(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
  ) {
    // Left soft chevron
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.39, h * 0.34)
        ..quadraticBezierTo(w * 0.27, h * 0.46, w * 0.24, h * 0.50)
        ..quadraticBezierTo(w * 0.27, h * 0.54, w * 0.39, h * 0.66),
      strokePaint,
    );
    // Right soft chevron
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.61, h * 0.34)
        ..quadraticBezierTo(w * 0.73, h * 0.46, w * 0.76, h * 0.50)
        ..quadraticBezierTo(w * 0.73, h * 0.54, w * 0.61, h * 0.66),
      strokePaint,
    );
  }

  void _paintTrash(Canvas canvas, double w, double h, Paint strokePaint) {
    // Top lid bar and curved handle arch
    canvas.drawLine(
      Offset(w * 0.20, h * 0.28),
      Offset(w * 0.80, h * 0.28),
      strokePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.38, h * 0.28)
        ..lineTo(w * 0.38, h * 0.22)
        ..quadraticBezierTo(w * 0.38, h * 0.17, w * 0.44, h * 0.17)
        ..lineTo(w * 0.56, h * 0.17)
        ..quadraticBezierTo(w * 0.62, h * 0.17, w * 0.62, h * 0.22)
        ..lineTo(w * 0.62, h * 0.28),
      strokePaint,
    );
    // Tapered rounded bin body
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.27, h * 0.28)
        ..lineTo(w * 0.305, h * 0.73)
        ..quadraticBezierTo(w * 0.31, h * 0.80, w * 0.38, h * 0.80)
        ..lineTo(w * 0.62, h * 0.80)
        ..quadraticBezierTo(w * 0.69, h * 0.80, w * 0.695, h * 0.73)
        ..lineTo(w * 0.73, h * 0.28),
      strokePaint,
    );
    // Inner ribs
    canvas.drawLine(
      Offset(w * 0.43, h * 0.43),
      Offset(w * 0.44, h * 0.67),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.57, h * 0.43),
      Offset(w * 0.56, h * 0.67),
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CameraSoftIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
