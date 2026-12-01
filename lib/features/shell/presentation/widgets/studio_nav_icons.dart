import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

enum StudioNavTab { home, explore, friends, profile }

/// Bespoke studio icons matching the 4 reference screens.
class StudioNavIcon extends StatelessWidget {
  const StudioNavIcon({
    super.key,
    required this.tab,
    required this.isSelected,
    this.size = 22,
  });

  final StudioNavTab tab;
  final bool isSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (tab == StudioNavTab.home) {
      return Icon(
        isSelected ? Icons.home_rounded : Icons.home_outlined,
        size: size + 2,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      );
    }
    if (tab == StudioNavTab.explore) {
      return Icon(
        isSelected ? Icons.explore_rounded : Icons.explore_outlined,
        size: size + 1,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StudioNavIconPainter(tab: tab, isSelected: isSelected),
      ),
    );
  }
}

class _StudioNavIconPainter extends CustomPainter {
  const _StudioNavIconPainter({required this.tab, required this.isSelected});

  final StudioNavTab tab;
  final bool isSelected;

  @override
  void paint(Canvas canvas, Size size) {
    final activeColor = AppColors.primary;
    final inactiveColor = AppColors.textSecondary;
    final color = isSelected ? activeColor : inactiveColor;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSelected ? 2.0 : 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    switch (tab) {
      case StudioNavTab.home:
        final house = Path()
          ..moveTo(w * 0.50, h * 0.12)
          ..lineTo(w * 0.86, h * 0.43)
          ..lineTo(w * 0.86, h * 0.81)
          ..quadraticBezierTo(w * 0.86, h * 0.88, w * 0.77, h * 0.88)
          ..lineTo(w * 0.23, h * 0.88)
          ..quadraticBezierTo(w * 0.14, h * 0.88, w * 0.14, h * 0.81)
          ..lineTo(w * 0.14, h * 0.43)
          ..close();

        if (isSelected) {
          canvas.drawPath(house, fill);
          // Door cutout in white
          final door = RRect.fromRectAndCorners(
            Rect.fromCenter(
              center: Offset(w * 0.50, h * 0.72),
              width: w * 0.22,
              height: h * 0.30,
            ),
            topLeft: Radius.circular(w * 0.08),
            topRight: Radius.circular(w * 0.08),
          );
          canvas.drawRRect(door, Paint()..color = Colors.white);
        } else {
          canvas.drawPath(house, stroke);
        }
        break;

      case StudioNavTab.explore:
        final ringCenter = Offset(w * 0.50, h * 0.50);
        final r = w * 0.39;
        if (isSelected) {
          canvas.drawCircle(
            ringCenter,
            r,
            Paint()..color = activeColor.withValues(alpha: 0.14),
          );
        }
        canvas.drawCircle(ringCenter, r, stroke);

        final diamond = Path();
        const angle = -math.pi / 4;
        final tip = w * 0.23;
        final side = w * 0.09;
        Offset rot(double dx, double dy) {
          return Offset(
            ringCenter.dx + dx * math.cos(angle) - dy * math.sin(angle),
            ringCenter.dy + dx * math.sin(angle) + dy * math.cos(angle),
          );
        }

        final top = rot(0, -tip);
        final right = rot(side, 0);
        final bottom = rot(0, tip);
        final left = rot(-side, 0);
        diamond
          ..moveTo(top.dx, top.dy)
          ..lineTo(right.dx, right.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..lineTo(left.dx, left.dy)
          ..close();

        canvas.drawPath(
          diamond,
          Paint()
            ..color = color
            ..style = isSelected ? PaintingStyle.fill : PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeJoin = StrokeJoin.round,
        );
        break;

      case StudioNavTab.friends:
        final headLeft = Offset(w * 0.37, h * 0.35);
        final headRadius = w * 0.145;
        canvas.drawCircle(headLeft, headRadius, stroke);

        final bodyLeft = Path()
          ..moveTo(w * 0.13, h * 0.84)
          ..quadraticBezierTo(w * 0.14, h * 0.58, w * 0.37, h * 0.58)
          ..quadraticBezierTo(w * 0.60, h * 0.58, w * 0.61, h * 0.84);
        canvas.drawPath(bodyLeft, stroke);

        final headRight = Offset(w * 0.69, h * 0.39);
        canvas.drawCircle(headRight, w * 0.115, stroke);

        final bodyRight = Path()
          ..moveTo(w * 0.66, h * 0.61)
          ..quadraticBezierTo(w * 0.86, h * 0.62, w * 0.88, h * 0.84);
        canvas.drawPath(bodyRight, stroke);
        break;

      case StudioNavTab.profile:
        final headCenter = Offset(w * 0.50, h * 0.33);
        final headRadius = w * 0.175;
        if (isSelected) {
          canvas.drawCircle(headCenter, headRadius, fill);
        } else {
          canvas.drawCircle(headCenter, headRadius, stroke);
        }

        final shoulders = Path()
          ..moveTo(w * 0.18, h * 0.85)
          ..quadraticBezierTo(w * 0.20, h * 0.58, w * 0.50, h * 0.58)
          ..quadraticBezierTo(w * 0.80, h * 0.58, w * 0.82, h * 0.85);
        if (isSelected) {
          final closed = Path.from(shoulders)..close();
          canvas.drawPath(closed, fill);
        } else {
          canvas.drawPath(shoulders, stroke);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _StudioNavIconPainter oldDelegate) {
    return oldDelegate.tab != tab || oldDelegate.isSelected != isSelected;
  }
}
