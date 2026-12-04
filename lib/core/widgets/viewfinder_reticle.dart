import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_typography.dart';

/// Draws delicate optical L-shaped corner brackets (and optional rule-of-thirds
/// guide hairlines) over any camera or reference frame without intercepting
/// pointer input.
class ViewfinderBracketsOverlay extends StatelessWidget {
  const ViewfinderBracketsOverlay({
    super.key,
    this.inset = 10.0,
    this.bracketLength = 14.0,
    this.strokeWidth = 1.6,
    this.color = const Color(0xCCFFFFFF),
    this.showThirdsGrid = false,
  });

  final double inset;
  final double bracketLength;
  final double strokeWidth;
  final Color color;
  final bool showThirdsGrid;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ViewfinderBracketsPainter(
          inset: inset,
          bracketLength: bracketLength,
          strokeWidth: strokeWidth,
          color: color,
          showThirdsGrid: showThirdsGrid,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ViewfinderBracketsPainter extends CustomPainter {
  const _ViewfinderBracketsPainter({
    required this.inset,
    required this.bracketLength,
    required this.strokeWidth,
    required this.color,
    required this.showThirdsGrid,
  });

  final double inset;
  final double bracketLength;
  final double strokeWidth;
  final Color color;
  final bool showThirdsGrid;

  @override
  void paint(Canvas canvas, Size size) {
    final double l = inset;
    final double t = inset;
    final double r = (size.width - inset).clamp(inset, size.width);
    final double b = (size.height - inset).clamp(inset, size.height);
    final double arm = bracketLength.clamp(4.0, size.shortestSide * 0.25);

    if (showThirdsGrid) {
      final gridPaint = Paint()
        ..color = color.withValues(alpha: 0.22)
        ..strokeWidth = 0.75;
      final thirdW = size.width / 3;
      final thirdH = size.height / 3;
      canvas.drawLine(
        Offset(thirdW, 0),
        Offset(thirdW, size.height),
        gridPaint,
      );
      canvas.drawLine(
        Offset(thirdW * 2, 0),
        Offset(thirdW * 2, size.height),
        gridPaint,
      );
      canvas.drawLine(Offset(0, thirdH), Offset(size.width, thirdH), gridPaint);
      canvas.drawLine(
        Offset(0, thirdH * 2),
        Offset(size.width, thirdH * 2),
        gridPaint,
      );
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + arm)
        ..lineTo(l, t)
        ..lineTo(l + arm, t),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(r - arm, t)
        ..lineTo(r, t)
        ..lineTo(r, t + arm),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l, b - arm)
        ..lineTo(l, b)
        ..lineTo(l + arm, b),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(r - arm, b)
        ..lineTo(r, b)
        ..lineTo(r, b - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ViewfinderBracketsPainter oldDelegate) =>
      oldDelegate.inset != inset ||
      oldDelegate.bracketLength != bracketLength ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color ||
      oldDelegate.showThirdsGrid != showThirdsGrid;
}

/// Dark translucent monospace optical tag placed over viewfinder previews and
/// reference cards for authentic framing telemetry (`3:4`, `GHOST 35%`, etc.).
class StudioTelemetryChip extends StatelessWidget {
  const StudioTelemetryChip({
    super.key,
    required this.label,
    this.icon,
    this.accentDotColor,
  });

  final String label;
  final IconData? icon;
  final Color? accentDotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xBF0E0E11),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (accentDotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: accentDotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 11, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoTelemetry(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
