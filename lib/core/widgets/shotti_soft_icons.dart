import 'package:flutter/material.dart';

/// Soft-cornered search magnifying glass with a larger lens and short rounded handle.
class ShottiSearchIcon extends StatelessWidget {
  const ShottiSearchIcon({
    super.key,
    required this.size,
    required this.color,
    this.strokeWidth = 1.9,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ShottiSearchPainter(color: color, strokeWidth: strokeWidth),
      ),
    );
  }
}

class _ShottiSearchPainter extends CustomPainter {
  const _ShottiSearchPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (s / 22.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(s * 0.43, s * 0.43);
    final radius = s * 0.355;
    canvas.drawCircle(center, radius, paint);

    canvas.drawLine(
      Offset(s * 0.69, s * 0.69),
      Offset(s * 0.88, s * 0.88),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ShottiSearchPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Zero-sharp-corner bookmark pill-ribbon with smoothly rounded top shoulders
/// and curved bottom lobes cradling a soft concave arch.
class ShottiBookmarkIcon extends StatelessWidget {
  const ShottiBookmarkIcon({
    super.key,
    required this.filled,
    required this.size,
    required this.color,
    this.strokeWidth = 1.85,
    this.shadowColor,
  });

  final bool filled;
  final double size;
  final Color color;
  final double strokeWidth;
  final Color? shadowColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ShottiBookmarkPainter(
          filled: filled,
          color: color,
          strokeWidth: strokeWidth,
          shadowColor: shadowColor,
        ),
      ),
    );
  }
}

class _ShottiBookmarkPainter extends CustomPainter {
  const _ShottiBookmarkPainter({
    required this.filled,
    required this.color,
    required this.strokeWidth,
    this.shadowColor,
  });

  final bool filled;
  final Color color;
  final double strokeWidth;
  final Color? shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      // Start on left side below rounded top-left shoulder
      ..moveTo(w * 0.21, h * 0.30)
      // Smooth top-left corner onto gently convex top edge
      ..cubicTo(w * 0.21, h * 0.14, w * 0.27, h * 0.11, w * 0.50, h * 0.11)
      // Smooth top-right corner down right flank
      ..cubicTo(w * 0.73, h * 0.11, w * 0.79, h * 0.14, w * 0.79, h * 0.30)
      ..lineTo(w * 0.79, h * 0.74)
      // Rounded bottom-right lobe curving softly into concave bottom arch
      ..cubicTo(w * 0.79, h * 0.89, w * 0.69, h * 0.91, w * 0.61, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.73, w * 0.39, h * 0.84)
      // Rounded bottom-left lobe back up left flank
      ..cubicTo(w * 0.31, h * 0.91, w * 0.21, h * 0.89, w * 0.21, h * 0.74)
      ..close();

    final scaledStroke = strokeWidth * (size.shortestSide / 22.0);
    if (shadowColor != null) {
      final shadowPaint = Paint()
        ..color = shadowColor!
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = scaledStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawPath(path.shift(const Offset(0, 1.4)), shadowPaint);
    }

    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = scaledStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ShottiBookmarkPainter oldDelegate) {
    return oldDelegate.filled != filled ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.shadowColor != shadowColor;
  }
}

/// Solo person profile icon matching the soft rounded shoulder-dome aesthetic
/// of Shotti's navigation icons.
class ShottiProfileIcon extends StatelessWidget {
  const ShottiProfileIcon({
    super.key,
    required this.size,
    required this.color,
    this.filled = false,
    this.strokeWidth = 1.75,
  });

  final double size;
  final Color color;
  final bool filled;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ShottiProfilePainter(
          color: color,
          filled: filled,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _ShottiProfilePainter extends CustomPainter {
  const _ShottiProfilePainter({
    required this.color,
    required this.filled,
    required this.strokeWidth,
  });

  final Color color;
  final bool filled;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final cx = w * 0.50;
    final headCenter = Offset(cx, h * 0.30);
    final headRadius = w * 0.165;

    final halfWidth = w * 0.32;
    final topY = h * 0.56;
    final bottomY = h * 0.88;
    final cornerRadius = w * 0.135;

    final torso = Path()
      ..moveTo(cx - halfWidth, bottomY - cornerRadius)
      ..lineTo(cx - halfWidth, topY + halfWidth * 0.42)
      ..cubicTo(
        cx - halfWidth,
        topY + halfWidth * 0.10,
        cx - halfWidth * 0.44,
        topY,
        cx,
        topY,
      )
      ..cubicTo(
        cx + halfWidth * 0.44,
        topY,
        cx + halfWidth,
        topY + halfWidth * 0.10,
        cx + halfWidth,
        topY + halfWidth * 0.42,
      )
      ..lineTo(cx + halfWidth, bottomY - cornerRadius)
      ..quadraticBezierTo(
        cx + halfWidth,
        bottomY,
        cx + halfWidth - cornerRadius,
        bottomY,
      )
      ..lineTo(cx - halfWidth + cornerRadius, bottomY)
      ..quadraticBezierTo(
        cx - halfWidth,
        bottomY,
        cx - halfWidth,
        bottomY - cornerRadius,
      )
      ..close();

    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (size.shortestSide / 24.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(headCenter, headRadius, paint);
    canvas.drawPath(torso, paint);
  }

  @override
  bool shouldRepaint(covariant _ShottiProfilePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.filled != filled ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Sculpted retro-modern viewfinder camera silhouette with a crisp lens ring
/// cutout for the main Camera orb button.
class ShottiCameraIcon extends StatelessWidget {
  const ShottiCameraIcon({
    super.key,
    required this.size,
    this.color = Colors.white,
    this.shadowColor,
  });

  final double size;
  final Color color;
  final Color? shadowColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ShottiCameraPainter(color: color, shadowColor: shadowColor),
      ),
    );
  }
}

class _ShottiCameraPainter extends CustomPainter {
  const _ShottiCameraPainter({required this.color, this.shadowColor});

  final Color color;
  final Color? shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final left = w * 0.08;
    final right = w * 0.92;
    final bodyTop = h * 0.30;
    final bodyBottom = h * 0.84;
    final r = w * 0.18;

    final body = Path()
      ..moveTo(left + r, bodyTop)
      // Smooth rise into sculpted prism/viewfinder crown
      ..lineTo(w * 0.27, bodyTop)
      ..cubicTo(w * 0.32, bodyTop, w * 0.33, h * 0.16, w * 0.38, h * 0.16)
      ..lineTo(w * 0.62, h * 0.16)
      ..cubicTo(w * 0.67, h * 0.16, w * 0.68, bodyTop, w * 0.73, bodyTop)
      ..lineTo(right - r, bodyTop)
      // Top-right corner
      ..quadraticBezierTo(right, bodyTop, right, bodyTop + r)
      ..lineTo(right, bodyBottom - r)
      // Bottom-right corner
      ..quadraticBezierTo(right, bodyBottom, right - r, bodyBottom)
      ..lineTo(left + r, bodyBottom)
      // Bottom-left corner
      ..quadraticBezierTo(left, bodyBottom, left, bodyBottom - r)
      ..lineTo(left, bodyTop + r)
      // Top-left corner
      ..quadraticBezierTo(left, bodyTop, left + r, bodyTop)
      ..close();

    if (shadowColor != null) {
      canvas.drawPath(
        body.shift(const Offset(0, 1.5)),
        Paint()
          ..color = shadowColor!
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(
      body,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    final clearPaint = Paint()..blendMode = BlendMode.clear;
    final lensCenter = Offset(w * 0.50, h * 0.57);
    canvas.drawCircle(lensCenter, w * 0.195, clearPaint);
    canvas.drawCircle(
      lensCenter,
      w * 0.095,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(Offset(w * 0.765, h * 0.425), w * 0.042, clearPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShottiCameraPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.shadowColor != shadowColor;
  }
}
