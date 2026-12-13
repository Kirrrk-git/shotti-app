import 'dart:math' as math;
import 'dart:ui' as ui;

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
    this.inactiveColor = AppColors.navInactive,
    this.outlineOnly = false,
    this.selectionProgress,
  });

  final StudioNavTab tab;
  final bool isSelected;
  final double size;
  final Color activeColor;
  final Color inactiveColor;
  final bool outlineOnly;

  /// Optional continuous selection progress (`0.0` = unselected, `1.0` = active)
  /// used to cross-fade outline and solid fill cleanly during tab glides.
  final double? selectionProgress;

  @override
  Widget build(BuildContext context) {
    final double progress = (selectionProgress ?? (isSelected ? 1.0 : 0.0))
        .clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MinimalNavIconPainter(
          tab: tab,
          isSelected: isSelected,
          activeColor: activeColor,
          inactiveColor: inactiveColor,
          outlineOnly: outlineOnly,
          selectionProgress: progress,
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
    required this.outlineOnly,
    required this.selectionProgress,
  });

  final StudioNavTab tab;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final bool outlineOnly;
  final double selectionProgress;

  static const double _outlineWidth = 1.55;
  static const double _activeOutlineWidth = 1.85;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double t = selectionProgress.clamp(0.0, 1.0);
    final Color lerpedColor = Color.lerp(inactiveColor, activeColor, t)!;

    final Paint thinStroke = Paint()
      ..color = outlineOnly
          ? lerpedColor
          : lerpedColor.withValues(alpha: (1.0 - (t * 0.90)).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineOnly
          ? (ui.lerpDouble(_outlineWidth, _activeOutlineWidth, t) ??
                _outlineWidth)
          : _outlineWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint solidFill = Paint()
      ..color = activeColor.withValues(alpha: t)
      ..style = PaintingStyle.fill;

    final bool drawStroke = outlineOnly || t < 0.99;
    final bool drawFill = !outlineOnly && t > 0.01;

    switch (tab) {
      case StudioNavTab.studio:
        _paintVaultDrawer(
          canvas,
          w,
          h,
          thinStroke,
          solidFill,
          drawStroke,
          drawFill,
        );
        break;
      case StudioNavTab.references:
        _paintDiscoverCards(
          canvas,
          w,
          h,
          thinStroke,
          solidFill,
          drawStroke,
          drawFill,
        );
        break;
      case StudioNavTab.together:
        _paintFriends(
          canvas,
          w,
          h,
          thinStroke,
          solidFill,
          drawStroke,
          drawFill,
        );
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

  void _paintVaultDrawer(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
    bool drawStroke,
    bool drawFill,
  ) {
    // Archive drawer / vault box matching minimalist soft-cornered aesthetic.
    final RRect outerBox = RRect.fromLTRBR(
      w * 0.17,
      h * 0.15,
      w * 0.83,
      h * 0.85,
      Radius.circular(w * 0.17),
    );

    if (drawStroke) {
      canvas.drawRRect(outerBox, thinStroke);
      canvas.drawLine(
        Offset(w * 0.17, h * 0.44),
        Offset(w * 0.83, h * 0.44),
        thinStroke,
      );
      canvas.drawLine(
        Offset(w * 0.41, h * 0.295),
        Offset(w * 0.59, h * 0.295),
        thinStroke,
      );
      canvas.drawLine(
        Offset(w * 0.37, h * 0.645),
        Offset(w * 0.63, h * 0.645),
        thinStroke,
      );
    }

    if (drawFill) {
      final Path outerPath = Path()..addRRect(outerBox);
      final Path cutouts = Path()
        ..addRRect(
          RRect.fromLTRBR(
            w * 0.15,
            h * 0.41,
            w * 0.85,
            h * 0.475,
            Radius.circular(h * 0.03),
          ),
        )
        ..addRRect(
          RRect.fromLTRBR(
            w * 0.38,
            h * 0.262,
            w * 0.62,
            h * 0.328,
            Radius.circular(h * 0.033),
          ),
        )
        ..addRRect(
          RRect.fromLTRBR(
            w * 0.34,
            h * 0.612,
            w * 0.66,
            h * 0.682,
            Radius.circular(h * 0.035),
          ),
        );
      final Path carvedVault = Path.combine(
        PathOperation.difference,
        outerPath,
        cutouts,
      );
      canvas.drawPath(carvedVault, solidFill);
    }
  }

  void _paintDiscoverCards(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
    bool drawStroke,
    bool drawFill,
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

    if (drawStroke) {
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

    if (drawFill) {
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
    }
  }

  void _paintFriends(
    Canvas canvas,
    double w,
    double h,
    Paint thinStroke,
    Paint solidFill,
    bool drawStroke,
    bool drawFill,
  ) {
    final Offset centerHead = Offset(w * 0.50, h * 0.28);
    final double centerHeadR = w * 0.135;
    final Path centerBody = _buildShoulderDome(
      centerX: w * 0.50,
      halfWidth: w * 0.215,
      topY: h * 0.50,
      bottomY: h * 0.84,
      cornerRadius: w * 0.095,
    );

    final Offset leftHead = Offset(w * 0.215, h * 0.365);
    final double leftHeadR = w * 0.102;
    final Path leftBodyFull = _buildShoulderDome(
      centerX: w * 0.215,
      halfWidth: w * 0.155,
      topY: h * 0.54,
      bottomY: h * 0.78,
      cornerRadius: w * 0.075,
    );

    final Offset rightHead = Offset(w * 0.785, h * 0.365);
    final double rightHeadR = w * 0.102;
    final Path rightBodyFull = _buildShoulderDome(
      centerX: w * 0.785,
      halfWidth: w * 0.155,
      topY: h * 0.54,
      bottomY: h * 0.78,
      cornerRadius: w * 0.075,
    );

    if (drawStroke) {
      final Path outsideCenterBody = Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, w, h)),
        centerBody,
      );
      canvas.drawCircle(leftHead, leftHeadR, thinStroke);
      canvas.drawCircle(rightHead, rightHeadR, thinStroke);
      canvas.save();
      canvas.clipPath(outsideCenterBody);
      canvas.drawPath(leftBodyFull, thinStroke);
      canvas.drawPath(rightBodyFull, thinStroke);
      canvas.restore();

      canvas.drawCircle(centerHead, centerHeadR, thinStroke);
      canvas.drawPath(centerBody, thinStroke);
    }

    if (drawFill) {
      final double bodyGap = w * 0.05;
      final Path centerBodyMask = _buildShoulderDome(
        centerX: w * 0.50,
        halfWidth: w * 0.215 + bodyGap,
        topY: h * 0.50 - bodyGap,
        bottomY: h * 0.84 + bodyGap,
        cornerRadius: w * 0.11,
      );
      final Path leftBodyClipped = Path.combine(
        PathOperation.difference,
        leftBodyFull,
        centerBodyMask,
      );
      final Path rightBodyClipped = Path.combine(
        PathOperation.difference,
        rightBodyFull,
        centerBodyMask,
      );

      canvas.drawCircle(leftHead, leftHeadR, solidFill);
      canvas.drawPath(leftBodyClipped, solidFill);
      canvas.drawCircle(rightHead, rightHeadR, solidFill);
      canvas.drawPath(rightBodyClipped, solidFill);
      canvas.drawCircle(centerHead, centerHeadR, solidFill);
      canvas.drawPath(centerBody, solidFill);
    }
  }

  @override
  bool shouldRepaint(covariant _MinimalNavIconPainter oldDelegate) {
    return oldDelegate.tab != tab ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.outlineOnly != outlineOnly ||
        oldDelegate.selectionProgress != selectionProgress;
  }
}
