import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

enum StudioNavTab { home, explore, challenges, friends, profile }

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
  });

  final StudioNavTab tab;
  final bool isSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MinimalNavIconPainter(
          tab: tab,
          isSelected: isSelected,
          activeColor: AppColors.textPrimary,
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
      case StudioNavTab.home:
        _paintHome(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.explore:
        _paintDiscoverCards(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.challenges:
        _paintChallenges(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.friends:
        _paintFriends(canvas, w, h, thinStroke, solidFill);
        break;
      case StudioNavTab.profile:
        _paintProfile(canvas, w, h, thinStroke, solidFill);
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

  void _paintChallenges(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
  ) {
    // Soft-edged minimalist trophy cup for Challenges.
    final Path cup = Path()
      ..moveTo(w * 0.31, h * 0.16)
      ..lineTo(w * 0.69, h * 0.16)
      ..quadraticBezierTo(w * 0.74, h * 0.16, w * 0.74, h * 0.22)
      ..lineTo(w * 0.73, h * 0.38)
      ..cubicTo(w * 0.73, h * 0.55, w * 0.63, h * 0.63, w * 0.50, h * 0.63)
      ..cubicTo(w * 0.37, h * 0.63, w * 0.27, h * 0.55, w * 0.27, h * 0.38)
      ..lineTo(w * 0.26, h * 0.22)
      ..quadraticBezierTo(w * 0.26, h * 0.16, w * 0.31, h * 0.16)
      ..close();

    final Path leftHandle = Path()
      ..moveTo(w * 0.26, h * 0.24)
      ..cubicTo(w * 0.14, h * 0.24, w * 0.13, h * 0.44, w * 0.28, h * 0.46);

    final Path rightHandle = Path()
      ..moveTo(w * 0.74, h * 0.24)
      ..cubicTo(w * 0.86, h * 0.24, w * 0.87, h * 0.44, w * 0.72, h * 0.46);

    if (isSelected) {
      final Paint handlePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(leftHandle, handlePaint);
      canvas.drawPath(rightHandle, handlePaint);
      canvas.drawPath(cup, solidFill);

      // Soft stem + rounded base pill.
      canvas.drawLine(
        Offset(w * 0.50, h * 0.62),
        Offset(w * 0.50, h * 0.78),
        handlePaint..strokeWidth = 2.2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.81),
            width: w * 0.38,
            height: h * 0.10,
          ),
          Radius.circular(h * 0.05),
        ),
        solidFill,
      );
    } else {
      canvas.drawPath(leftHandle, thinStroke);
      canvas.drawPath(rightHandle, thinStroke);
      canvas.drawPath(cup, thinStroke);
      canvas.drawLine(
        Offset(w * 0.50, h * 0.63),
        Offset(w * 0.50, h * 0.81),
        thinStroke,
      );
      canvas.drawLine(
        Offset(w * 0.33, h * 0.82),
        Offset(w * 0.67, h * 0.82),
        thinStroke,
      );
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

  void _paintProfile(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
  ) {
    final Offset headCenter = Offset(w * 0.50, h * 0.30);
    final double headRadius = w * 0.16;
    final Path shoulders = _buildShoulderDome(
      centerX: w * 0.50,
      halfWidth: w * 0.275,
      topY: h * 0.54,
      bottomY: h * 0.85,
      cornerRadius: w * 0.105,
    );

    final Paint paint = isSelected ? solidFill : thinStroke;
    canvas.drawCircle(headCenter, headRadius, paint);
    canvas.drawPath(shoulders, paint);
  }

  @override
  bool shouldRepaint(covariant _MinimalNavIconPainter oldDelegate) {
    return oldDelegate.tab != tab ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
