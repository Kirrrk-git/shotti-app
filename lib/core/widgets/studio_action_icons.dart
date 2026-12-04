import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Soft-edged custom vector action icons matching Shotti's minimalist navbar craft.
///
/// All paths use `StrokeCap.round`, `StrokeJoin.round`, and gently rounded corners
/// so no icon feels overly sharp or harsh.
enum StudioActionIconType {
  heart,
  repostLoop,
  comment,
  bookmark,
  closeX,
  search,
  burgerMenu,
  bell,
  recreateCamera,
}

class StudioActionIcon extends StatelessWidget {
  const StudioActionIcon({
    super.key,
    required this.type,
    required this.color,
    this.size = 24,
    this.isFilled = false,
    this.strokeWidth = 1.85,
  });

  final StudioActionIconType type;
  final Color color;
  final double size;
  final bool isFilled;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StudioActionIconPainter(
          type: type,
          color: color,
          isFilled: isFilled,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _StudioActionIconPainter extends CustomPainter {
  const _StudioActionIconPainter({
    required this.type,
    required this.color,
    required this.isFilled,
    required this.strokeWidth,
  });

  final StudioActionIconType type;
  final Color color;
  final bool isFilled;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case StudioActionIconType.heart:
        _paintHeart(canvas, w, h, strokePaint, fillPaint);
        break;
      case StudioActionIconType.repostLoop:
        _paintRepostLoop(canvas, w, h, strokePaint);
        break;
      case StudioActionIconType.comment:
        _paintComment(canvas, w, h, strokePaint, fillPaint);
        break;
      case StudioActionIconType.bookmark:
        _paintBookmark(canvas, w, h, strokePaint, fillPaint);
        break;
      case StudioActionIconType.closeX:
        _paintCloseX(canvas, w, h, strokePaint);
        break;
      case StudioActionIconType.search:
        _paintSearch(canvas, w, h, strokePaint);
        break;
      case StudioActionIconType.burgerMenu:
        _paintBurgerMenu(canvas, w, h, strokePaint);
        break;
      case StudioActionIconType.bell:
        _paintBell(canvas, w, h, strokePaint, fillPaint);
        break;
      case StudioActionIconType.recreateCamera:
        _paintRecreateCamera(canvas, w, h, strokePaint, fillPaint);
        break;
    }
  }

  void _paintHeart(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final Path heart = Path()
      ..moveTo(w * 0.50, h * 0.84)
      ..cubicTo(w * 0.45, h * 0.82, w * 0.14, h * 0.62, w * 0.14, h * 0.37)
      ..cubicTo(w * 0.14, h * 0.21, w * 0.26, h * 0.14, w * 0.38, h * 0.16)
      ..cubicTo(w * 0.44, h * 0.17, w * 0.48, h * 0.22, w * 0.50, h * 0.26)
      ..cubicTo(w * 0.52, h * 0.22, w * 0.56, h * 0.17, w * 0.62, h * 0.16)
      ..cubicTo(w * 0.74, h * 0.14, w * 0.86, h * 0.21, w * 0.86, h * 0.37)
      ..cubicTo(w * 0.86, h * 0.62, w * 0.55, h * 0.82, w * 0.50, h * 0.84)
      ..close();

    canvas.drawPath(heart, isFilled ? fillPaint : strokePaint);
  }

  void _paintRepostLoop(Canvas canvas, double w, double h, Paint strokePaint) {
    // Symmetric 2-arrow circular loop where each chevron straddles its arriving arc
    // at an exact +/- 42 degree offset so neither wing collides with the arc body.
    final Offset center = Offset(w * 0.50, h * 0.50);
    final double radius = w * 0.33;
    final Rect oval = Rect.fromCircle(center: center, radius: radius);

    const double topStart = -math.pi * 0.86; // ~205 deg
    const double sweep = math.pi * 0.72; // ~130 deg -> ends at ~-25 deg
    canvas.drawArc(oval, topStart, sweep, false, strokePaint);
    _drawSymmetricArcChevron(
      canvas,
      center: center,
      radius: radius,
      endAngle: topStart + sweep,
      wingLength: w * 0.145,
      paint: strokePaint,
    );

    const double bottomStart = math.pi * 0.14; // ~25 deg
    canvas.drawArc(oval, bottomStart, sweep, false, strokePaint);
    _drawSymmetricArcChevron(
      canvas,
      center: center,
      radius: radius,
      endAngle: bottomStart + sweep,
      wingLength: w * 0.145,
      paint: strokePaint,
    );
  }

  void _drawSymmetricArcChevron(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double endAngle,
    required double wingLength,
    required Paint paint,
  }) {
    final Offset tip = Offset(
      center.dx + radius * math.cos(endAngle),
      center.dy + radius * math.sin(endAngle),
    );
    // The arriving clockwise arc chord approaches from `endAngle - 90 deg - 12 deg`
    // due to circle curvature; centering both wings equally (+/- 42 deg) around that
    // chord gives crisp, open, balanced arrowheads on both sides of the loop.
    final double backChordAngle = endAngle - (102 * math.pi / 180);
    const double halfOpenAngle = 42 * math.pi / 180;

    final Offset outerWing = Offset(
      tip.dx + wingLength * math.cos(backChordAngle + halfOpenAngle),
      tip.dy + wingLength * math.sin(backChordAngle + halfOpenAngle),
    );
    final Offset innerWing = Offset(
      tip.dx + wingLength * math.cos(backChordAngle - halfOpenAngle),
      tip.dy + wingLength * math.sin(backChordAngle - halfOpenAngle),
    );

    final Path chevron = Path()
      ..moveTo(outerWing.dx, outerWing.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(innerWing.dx, innerWing.dy);
    canvas.drawPath(chevron, paint);
  }

  void _paintComment(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final Path bubble = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..cubicTo(w * 0.72, h * 0.16, w * 0.86, h * 0.30, w * 0.86, h * 0.49)
      ..cubicTo(w * 0.86, h * 0.68, w * 0.72, h * 0.81, w * 0.50, h * 0.81)
      ..cubicTo(w * 0.43, h * 0.81, w * 0.37, h * 0.80, w * 0.31, h * 0.78)
      ..quadraticBezierTo(w * 0.22, h * 0.84, w * 0.17, h * 0.83)
      ..quadraticBezierTo(w * 0.16, h * 0.80, w * 0.20, h * 0.70)
      ..cubicTo(w * 0.16, h * 0.64, w * 0.14, h * 0.57, w * 0.14, h * 0.49)
      ..cubicTo(w * 0.14, h * 0.30, w * 0.28, h * 0.16, w * 0.50, h * 0.16)
      ..close();

    canvas.drawPath(bubble, isFilled ? fillPaint : strokePaint);
  }

  void _paintBookmark(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final Path mark = Path()
      ..moveTo(w * 0.30, h * 0.16)
      ..lineTo(w * 0.70, h * 0.16)
      ..quadraticBezierTo(w * 0.78, h * 0.16, w * 0.78, h * 0.25)
      ..lineTo(w * 0.78, h * 0.79)
      ..quadraticBezierTo(w * 0.78, h * 0.86, w * 0.72, h * 0.82)
      ..lineTo(w * 0.54, h * 0.70)
      ..quadraticBezierTo(w * 0.50, h * 0.67, w * 0.46, h * 0.70)
      ..lineTo(w * 0.28, h * 0.82)
      ..quadraticBezierTo(w * 0.22, h * 0.86, w * 0.22, h * 0.79)
      ..lineTo(w * 0.22, h * 0.25)
      ..quadraticBezierTo(w * 0.22, h * 0.16, w * 0.30, h * 0.16)
      ..close();

    canvas.drawPath(mark, isFilled ? fillPaint : strokePaint);
  }

  void _paintCloseX(Canvas canvas, double w, double h, Paint strokePaint) {
    canvas.drawLine(
      Offset(w * 0.26, h * 0.26),
      Offset(w * 0.74, h * 0.74),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.74, h * 0.26),
      Offset(w * 0.26, h * 0.74),
      strokePaint,
    );
  }

  void _paintSearch(Canvas canvas, double w, double h, Paint strokePaint) {
    final Offset center = Offset(w * 0.45, h * 0.45);
    final double radius = w * 0.27;
    const double diag = math.sqrt1_2;
    canvas.drawCircle(center, radius, strokePaint);
    canvas.drawLine(
      Offset(center.dx + radius * diag, center.dy + radius * diag),
      Offset(w * 0.83, h * 0.83),
      strokePaint,
    );
  }

  void _paintBurgerMenu(Canvas canvas, double w, double h, Paint strokePaint) {
    canvas.drawLine(
      Offset(w * 0.18, h * 0.28),
      Offset(w * 0.82, h * 0.28),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.18, h * 0.50),
      Offset(w * 0.82, h * 0.50),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.32, h * 0.72),
      Offset(w * 0.82, h * 0.72),
      strokePaint,
    );
  }

  void _paintBell(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    final Path bell = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..cubicTo(w * 0.33, h * 0.16, w * 0.24, h * 0.29, w * 0.24, h * 0.48)
      ..lineTo(w * 0.24, h * 0.57)
      ..quadraticBezierTo(w * 0.24, h * 0.65, w * 0.18, h * 0.70)
      ..quadraticBezierTo(w * 0.16, h * 0.73, w * 0.22, h * 0.73)
      ..lineTo(w * 0.78, h * 0.73)
      ..quadraticBezierTo(w * 0.84, h * 0.73, w * 0.82, h * 0.70)
      ..quadraticBezierTo(w * 0.76, h * 0.65, w * 0.76, h * 0.57)
      ..lineTo(w * 0.76, h * 0.48)
      ..cubicTo(w * 0.76, h * 0.29, w * 0.67, h * 0.16, w * 0.50, h * 0.16)
      ..close();

    canvas.drawPath(bell, isFilled ? fillPaint : strokePaint);

    // Soft curved clapper underneath.
    final Path clapper = Path()
      ..moveTo(w * 0.41, h * 0.81)
      ..quadraticBezierTo(w * 0.50, h * 0.88, w * 0.59, h * 0.81);
    canvas.drawPath(clapper, strokePaint);
  }

  void _paintRecreateCamera(
    Canvas canvas,
    double w,
    double h,
    Paint strokePaint,
    Paint fillPaint,
  ) {
    // Sleek minimalist soft-edged camera body + circular lens ring for "Recreate this shot".
    final Path body = Path()
      ..moveTo(w * 0.24, h * 0.30)
      ..lineTo(w * 0.34, h * 0.30)
      ..lineTo(w * 0.39, h * 0.21)
      ..quadraticBezierTo(w * 0.41, h * 0.18, w * 0.45, h * 0.18)
      ..lineTo(w * 0.55, h * 0.18)
      ..quadraticBezierTo(w * 0.59, h * 0.18, w * 0.61, h * 0.21)
      ..lineTo(w * 0.66, h * 0.30)
      ..lineTo(w * 0.76, h * 0.30)
      ..quadraticBezierTo(w * 0.86, h * 0.30, w * 0.86, h * 0.40)
      ..lineTo(w * 0.86, h * 0.70)
      ..quadraticBezierTo(w * 0.86, h * 0.80, w * 0.76, h * 0.80)
      ..lineTo(w * 0.24, h * 0.80)
      ..quadraticBezierTo(w * 0.14, h * 0.80, w * 0.14, h * 0.70)
      ..lineTo(w * 0.14, h * 0.40)
      ..quadraticBezierTo(w * 0.14, h * 0.30, w * 0.24, h * 0.30)
      ..close();

    canvas.drawPath(body, strokePaint);
    // Clean circular lens in the center.
    canvas.drawCircle(Offset(w * 0.50, h * 0.55), w * 0.145, strokePaint);
    // Tiny subtle viewfinder indicator dot at upper-right.
    canvas.drawCircle(Offset(w * 0.73, h * 0.41), w * 0.032, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _StudioActionIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.color != color ||
        oldDelegate.isFilled != isFilled ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
