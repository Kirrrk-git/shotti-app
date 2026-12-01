import 'package:flutter/material.dart';

/// Renders subtle rule-of-thirds composition grid lines.
class ViewfinderGridOverlay extends StatelessWidget {
  const ViewfinderGridOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(painter: _RuleOfThirdsPainter()));
  }
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.0;

    final oneThirdW = size.width / 3;
    final twoThirdW = size.width * 2 / 3;
    final oneThirdH = size.height / 3;
    final twoThirdH = size.height * 2 / 3;

    // Vertical lines
    canvas.drawLine(
      Offset(oneThirdW, 0),
      Offset(oneThirdW, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(twoThirdW, 0),
      Offset(twoThirdW, size.height),
      paint,
    );

    // Horizontal lines
    canvas.drawLine(Offset(0, oneThirdH), Offset(size.width, oneThirdH), paint);
    canvas.drawLine(Offset(0, twoThirdH), Offset(size.width, twoThirdH), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
