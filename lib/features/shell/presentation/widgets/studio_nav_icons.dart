import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

enum StudioNavTab { studio, references, together }

/// Minimalist studio navigation icons across mobile dock and wide rail.
///
/// Active and inactive states share identical geometry with soft rounded edges:
/// active tabs fill cleanly in dark ink (`AppColors.textPrimary`), while
/// unselected tabs use a crisp `1.55dp` thin outline (`AppColors.navInactive`).
class StudioNavIcon extends StatelessWidget {
  const StudioNavIcon({
    super.key,
    required this.tab,
    required this.isSelected,
    this.size = 24,
    this.activeColor = AppColors.primary,
  });

  final StudioNavTab tab;
  final bool isSelected;
  final double size;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MinimalNavIconPainter(
          tab: tab,
          isSelected: isSelected,
          activeColor: activeColor,
          inactiveColor: AppColors.navInactive,
        ),
      ),
    );
  }
}

class _MinimalNavIconPainter extends CustomPainter {
  const _MinimalNavIconPainter({
    required this.tab,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
  });

  final StudioNavTab tab;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;

  static const double _outlineWidth = 1.55;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Color color = isSelected ? activeColor : inactiveColor;

    final Paint thinStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _outlineWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint solidFill = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;

    switch (tab) {
      case StudioNavTab.studio:
        _paintHome(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.references:
        _paintDiscoverCards(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.together:
        _paintFriends(canvas, w, h, thinStroke, solidFill);
        break;
    }
  }

  /// Builds a friendly rounded-corner shoulder arch matching the Friends/Profile icon style.
  Path _buildShoulderDome({
    required double centerX,
    required double halfWidth,
    required double topY,
    required double bottomY,
    required double cornerRadius,
  }) {
    final double left = centerX - halfWidth;
    final double right = centerX + halfWidth;
    final double r = cornerRadius;
    final double height = bottomY - topY;
    return Path()
      ..moveTo(left + r, bottomY)
      ..lineTo(right - r, bottomY)
      ..quadraticBezierTo(right, bottomY, right, bottomY - r)
      ..cubicTo(
        right,
        topY + height * 0.20,
        centerX + halfWidth * 0.62,
        topY,
        centerX,
        topY,
      )
      ..cubicTo(
        centerX - halfWidth * 0.62,
        topY,
        left,
        topY + height * 0.20,
        left,
        bottomY - r,
      )
      ..quadraticBezierTo(left, bottomY, left + r, bottomY)
      ..close();
  }

  Path _rotatedRoundedCard({
    required Offset center,
    required double width,
    required double height,
    required double radius,
    required double angleRadians,
  }) {
    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Radius.circular(radius),
    );
    final Path local = Path()..addRRect(rrect);
    final Matrix4 matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0.0, 1.0)
      ..rotateZ(angleRadians);
    return local.transform(matrix.storage);
  }

  void _paintHome(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
  ) {
    // Soft-edged minimalist house: gently rounded roof peak, eaves, and base corners.
    final Path house = Path()
      ..moveTo(w * 0.44, h * 0.19)
      ..quadraticBezierTo(w * 0.50, h * 0.14, w * 0.56, h * 0.19)
      ..lineTo(w * 0.80, h * 0.39)
      ..quadraticBezierTo(w * 0.84, h * 0.425, w * 0.84, h * 0.48)
      ..lineTo(w * 0.84, h * 0.76)
      ..quadraticBezierTo(w * 0.84, h * 0.85, w * 0.75, h * 0.85)
      ..lineTo(w * 0.25, h * 0.85)
      ..quadraticBezierTo(w * 0.16, h * 0.85, w * 0.16, h * 0.76)
      ..lineTo(w * 0.16, h * 0.48)
      ..quadraticBezierTo(w * 0.16, h * 0.425, w * 0.20, h * 0.39)
      ..close();

    canvas.drawPath(house, isSelected ? solidFill : thinStroke);
  }

  void _paintDiscoverCards(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
  ) {
    // Two overlapping, slightly tilted soft-edged rounded cards (swipe stack icon).
    final double cardW = w * 0.48;
    final double cardH = h * 0.62;
    final double cardR = w * 0.125;

    final Path backCard = _rotatedRoundedCard(
      center: Offset(w * 0.39, h * 0.53),
      width: cardW,
      height: cardH,
      radius: cardR,
      angleRadians: -13 * math.pi / 180,
    );

    final Path frontCard = _rotatedRoundedCard(
      center: Offset(w * 0.59, h * 0.48),
      width: cardW,
      height: cardH,
      radius: cardR,
      angleRadians: 8 * math.pi / 180,
    );

    if (isSelected) {
      final Path frontMask = _rotatedRoundedCard(
        center: Offset(w * 0.59, h * 0.48),
        width: cardW + w * 0.115,
        height: cardH + h * 0.115,
        radius: cardR + w * 0.03,
        angleRadians: 8 * math.pi / 180,
      );
      final Path visibleBack = Path.combine(
        PathOperation.difference,
        backCard,
        frontMask,
      );
      canvas.drawPath(visibleBack, solidFill);
      canvas.drawPath(frontCard, solidFill);
    } else {
      final Path outsideFront = Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, w, h)),
        frontCard,
      );
      canvas.save();
      canvas.clipPath(outsideFront);
      canvas.drawPath(backCard, thinStroke);
      canvas.restore();

      canvas.drawPath(frontCard, thinStroke);
    }
  }

  void _paintFriends(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
  ) {
    final Offset frontHead = Offset(w * 0.34, h * 0.30);
    final double frontHeadR = w * 0.16;
    final Path frontBody = _buildShoulderDome(
      centerX: w * 0.34,
      halfWidth: w * 0.245,
      topY: h * 0.54,
      bottomY: h * 0.85,
      cornerRadius: w * 0.105,
    );

    final Offset backHead = Offset(w * 0.70, h * 0.32);
    final double backHeadR = w * 0.13;
    final Path backBodyFull = _buildShoulderDome(
      centerX: w * 0.69,
      halfWidth: w * 0.215,
      topY: h * 0.50,
      bottomY: h * 0.77,
      cornerRadius: w * 0.095,
    );

    if (isSelected) {
      final double bodyGap = w * 0.055;
      final Path frontBodyMask = _buildShoulderDome(
        centerX: w * 0.34,
        halfWidth: w * 0.245 + bodyGap,
        topY: h * 0.54 - bodyGap,
        bottomY: h * 0.85 + bodyGap,
        cornerRadius: w * 0.115,
      );
      final Path backBodyClipped = Path.combine(
        PathOperation.difference,
        backBodyFull,
        frontBodyMask,
      );

      canvas.drawCircle(backHead, backHeadR, solidFill);
      canvas.drawPath(backBodyClipped, solidFill);
      canvas.drawCircle(frontHead, frontHeadR, solidFill);
      canvas.drawPath(frontBody, solidFill);
    } else {
      final Path outsideFrontBody = Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, w, h)),
        frontBody,
      );
      canvas.drawCircle(backHead, backHeadR, thinStroke);
      canvas.save();
      canvas.clipPath(outsideFrontBody);
      canvas.drawPath(backBodyFull, thinStroke);
      canvas.restore();

      canvas.drawCircle(frontHead, frontHeadR, thinStroke);
      canvas.drawPath(frontBody, thinStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _MinimalNavIconPainter oldDelegate) {
    return oldDelegate.tab != tab ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
