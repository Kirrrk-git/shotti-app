import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/mascot/shotti_pose.dart';

/// Semantic facial & body preset derived from [ShottiPose] for [ClayBuddyPainter].
enum ClayBuddyMood {
  cheerfulWink,
  happy,
  focused,
  curious,
  cozyRest,
  inLove,
  celebrating,
}

/// Maps any legacy/new [ShottiPose] to a [ClayBuddyMood] so all screens render
/// the unified Heartbeat clay pocket-camera buddy cleanly.
ClayBuddyMood moodForShottiPose(ShottiPose pose) {
  return switch (pose) {
    ShottiPose.poseHappyWave ||
    ShottiPose.expWink ||
    ShottiPose.expCheeky => ClayBuddyMood.cheerfulWink,
    ShottiPose.actNailedIt ||
    ShottiPose.actSaved ||
    ShottiPose.expExcited ||
    ShottiPose.expProud => ClayBuddyMood.celebrating,
    ShottiPose.expFocused ||
    ShottiPose.actAlign ||
    ShottiPose.actCapture ||
    ShottiPose.actImport => ClayBuddyMood.focused,
    ShottiPose.poseCurious ||
    ShottiPose.posePeekaboo ||
    ShottiPose.poseShyBoo ||
    ShottiPose.expThinking ||
    ShottiPose.expSurprised ||
    ShottiPose.actOpacity => ClayBuddyMood.curious,
    ShottiPose.poseDreamer ||
    ShottiPose.poseCozy ||
    ShottiPose.expSleepy => ClayBuddyMood.cozyRest,
    ShottiPose.poseHeartful || ShottiPose.expInLove => ClayBuddyMood.inLove,
    ShottiPose.poseFloaty ||
    ShottiPose.poseLittleBoo ||
    ShottiPose.poseZoom ||
    ShottiPose.expHappy => ClayBuddyMood.happy,
  };
}

/// High-craft articulated 2D claymorphism vector painter for Shotti's
/// pocket-camera buddy, built to match the Rive rig in `tool/mascot/rive/`.
class ClayBuddyPainter extends CustomPainter {
  const ClayBuddyPainter({
    required this.mood,
    required this.breathPhase,
    required this.blinkAmount,
    required this.snapProgress,
    required this.showAccents,
    required this.headOnly,
  });

  final ClayBuddyMood mood;

  /// Normalized 0..1 periodic cycle driving subtle breath, float, and arm wave.
  final double breathPhase;

  /// 0 = eyes open, 1 = eye closed during organic blink.
  final double blinkAmount;

  /// 0..1 one-shot tap reaction: depresses shutter button, fires flash, and hops.
  final double snapProgress;

  final bool showAccents;
  final bool headOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 512.0;
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(s, s);
    canvas.translate(-256, -256);

    final waveSin = math.sin(breathPhase * math.pi * 2);
    final waveCos = math.cos(breathPhase * math.pi * 2);
    final bobY = headOnly ? 0.0 : -5.5 * waveSin;
    final squashCurve = snapProgress > 0
        ? math.sin(snapProgress * math.pi)
        : 0.0;
    final hopY = headOnly
        ? 0.0
        : (snapProgress < 0.25
              ? 12.0 * (snapProgress / 0.25)
              : -26.0 * math.sin(((snapProgress - 0.25) / 0.75) * math.pi));

    final scaleX = 1.0 + 0.018 * waveSin - 0.048 * squashCurve;
    final scaleY = 1.0 - 0.016 * waveSin + 0.056 * squashCurve;

    final baseTilt = switch (mood) {
      ClayBuddyMood.focused => 0.028 * waveSin,
      ClayBuddyMood.curious => 0.145 + 0.042 * waveSin,
      ClayBuddyMood.cozyRest => -0.07 + 0.025 * waveSin,
      ClayBuddyMood.celebrating => -0.10 + 0.06 * waveSin,
      _ => -0.145 + 0.032 * waveSin,
    };

    if (showAccents && !headOnly) {
      _paintActionTicks(canvas, waveSin, squashCurve);
    }

    canvas.save();
    canvas.translate(256, (headOnly ? 264.0 : 278.0) + bobY + hopY);
    canvas.rotate(baseTilt);
    canvas.scale(scaleX, scaleY);

    if (!headOnly) {
      _paintBackLimbs(canvas, waveSin, waveCos, squashCurve);
    }

    final shutterDepress = snapProgress > 0
        ? 9.0 * math.sin(math.min(1.0, snapProgress / 0.55) * math.pi)
        : 0.0;
    _paintShutterAssembly(canvas, shutterDepress, squashCurve, waveCos);

    _paintCameraBody(canvas, size.shortestSide);

    if (!headOnly) {
      _paintFrontLimbs(canvas, waveSin, waveCos, squashCurve);
    }

    _paintFaceplate(canvas);
    _paintFaceFeatures(canvas, waveSin, waveCos, squashCurve);

    canvas.restore();
    canvas.restore();
  }

  void _paintBackLimbs(
    Canvas canvas,
    double waveSin,
    double waveCos,
    double squash,
  ) {
    // Left arm behind left shoulder (subtle counterbalance sway)
    canvas.save();
    canvas.translate(-128, 32);
    canvas.rotate(-0.56 + 0.085 * waveCos - 0.14 * squash);
    _drawClayCapsule(
      canvas,
      Rect.fromCenter(center: const Offset(-32, 0), width: 80, height: 48),
      radius: 24,
    );
    canvas.restore();

    // Right foot behind lower-right edge (alternating paddle beat)
    canvas.save();
    canvas.translate(66, 114 - 2.5 * waveCos);
    canvas.rotate(-0.10 - 0.07 * waveSin + 0.06 * squash);
    _drawClayCapsule(
      canvas,
      Rect.fromCenter(center: const Offset(0, 10), width: 72, height: 52),
      radius: 26,
    );
    canvas.restore();
  }

  void _paintFrontLimbs(
    Canvas canvas,
    double waveSin,
    double waveCos,
    double squash,
  ) {
    // Raised left foot
    canvas.save();
    canvas.translate(-70, 106 + 2.5 * waveCos);
    canvas.rotate(0.16 + 0.07 * waveSin - 0.08 * squash);
    _drawClayCapsule(
      canvas,
      Rect.fromCenter(center: const Offset(0, 12), width: 76, height: 54),
      radius: 27,
      withShadow: true,
    );
    canvas.restore();

    // Friendly waving right arm
    canvas.save();
    canvas.translate(122, 38);
    canvas.rotate(-0.74 - 0.22 * waveSin - 0.30 * squash);
    _drawClayCapsule(
      canvas,
      Rect.fromCenter(center: const Offset(34, 0), width: 84, height: 52),
      radius: 26,
      withShadow: true,
    );
    canvas.restore();
  }

  void _paintShutterAssembly(
    Canvas canvas,
    double depressY,
    double flashStrength,
    double waveCos,
  ) {
    canvas.save();
    canvas.translate(74, -116);
    canvas.rotate(0.18 + 0.032 * waveCos);

    // Rounded coral shutter housing dome
    final domeRect = Rect.fromCenter(
      center: const Offset(0, 6),
      width: 114,
      height: 64,
    );
    final domeRRect = RRect.fromRectAndRadius(
      domeRect,
      const Radius.circular(28),
    );
    canvas.drawRRect(
      domeRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.mascotHighlight, AppColors.mascotBody],
        ).createShader(domeRect),
    );

    // 3D beveled pastel-pink shutter button
    canvas.save();
    canvas.translate(0, -8 + depressY);

    final lipRect = Rect.fromCenter(
      center: const Offset(0, 3),
      width: 68,
      height: 24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        lipRect.shift(const Offset(0, 3)),
        const Radius.circular(9),
      ),
      Paint()
        ..color = const Color(0x55700426)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lipRect, const Radius.circular(9)),
      Paint()..color = const Color(0xFFE072A0),
    );

    final topRect = Rect.fromCenter(
      center: const Offset(0, -4),
      width: 68,
      height: 25,
    );
    final topRRect = RRect.fromRectAndRadius(topRect, const Radius.circular(9));
    canvas.drawRRect(
      topRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFDCEB), AppColors.mascotShutter],
        ).createShader(topRect),
    );
    // Specular rim on shutter top
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -10), width: 52, height: 6),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );

    canvas.restore();

    // Soft camera flash burst when tapped
    if (flashStrength > 0.02) {
      final haloRadius = 38.0 + 40.0 * flashStrength;
      final haloRect = Rect.fromCircle(
        center: const Offset(0, -24),
        radius: haloRadius,
      );
      canvas.drawCircle(
        const Offset(0, -24),
        haloRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFEA99).withValues(alpha: 0.92 * flashStrength),
              AppColors.mascotShutter.withValues(alpha: 0.45 * flashStrength),
              Colors.transparent,
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(haloRect),
      );
    }

    canvas.restore();
  }

  void _paintCameraBody(Canvas canvas, double renderedSize) {
    final bodyRect = Rect.fromCenter(
      center: Offset.zero,
      width: 298,
      height: 252,
    );
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(116),
    );

    // Ambient soft drop shadow
    canvas.drawRRect(
      bodyRRect.shift(const Offset(0, 14)),
      Paint()
        ..color = const Color(0x366E0526)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Core rich coral-magenta clay radial gradient
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [
            AppColors.mascotHighlight,
            AppColors.mascotBody,
            AppColors.mascotShadow,
          ],
          stops: [0.0, 0.56, 1.0],
        ).createShader(bodyRect),
    );

    // Inner clay rim specular light (top-left) and velvet clay micro-speckle
    canvas.save();
    canvas.clipRRect(bodyRRect);

    canvas.drawCircle(
      const Offset(-84, -90),
      125,
      Paint()
        ..color = const Color(0x45FF9AB9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );
    canvas.drawCircle(
      const Offset(96, 106),
      135,
      Paint()
        ..color = const Color(0x4A7A052A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );

    // Subtle procedural velvet-clay micro-texture at medium/hero sizes
    if (renderedSize >= 56) {
      _paintClayMicroGrain(canvas, bodyRect);
    }

    canvas.restore();
  }

  void _paintClayMicroGrain(Canvas canvas, Rect bounds) {
    final lightDot = Paint()..color = Colors.white.withValues(alpha: 0.045);
    final darkDot = Paint()
      ..color = const Color(0xFF4F041B).withValues(alpha: 0.045);
    // Deterministic Halton-like stipple so frames never shimmer
    for (int i = 0; i < 64; i++) {
      final hx = ((i * 73 + 19) % 97) / 97.0;
      final hy = ((i * 41 + 37) % 89) / 89.0;
      final px = bounds.left + hx * bounds.width;
      final py = bounds.top + hy * bounds.height;
      final r = 2.6 + (i % 4) * 1.1;
      canvas.drawCircle(Offset(px, py), r, i.isEven ? lightDot : darkDot);
    }
  }

  void _paintFaceplate(Canvas canvas) {
    final plateRect = Rect.fromCenter(
      center: const Offset(0, 6),
      width: 206,
      height: 168,
    );
    final plateRRect = RRect.fromRectAndRadius(
      plateRect,
      const Radius.circular(64),
    );

    // Soft ambient shadow onto body bezel
    canvas.drawRRect(
      plateRRect.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x3C7A0529)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Blush-white squircle gradient
    canvas.drawRRect(
      plateRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.3, -1.0),
          end: Alignment(0.3, 1.0),
          colors: [
            Color(0xFFFFFAFC),
            AppColors.mascotFaceplate,
            Color(0xFFFCE1EE),
          ],
          stops: [0.0, 0.6, 1.0],
        ).createShader(plateRect),
    );

    // Subtle upper inner bezel shadow
    canvas.save();
    canvas.clipRRect(plateRRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        plateRect.shift(const Offset(0, -10)),
        const Radius.circular(64),
      ),
      Paint()
        ..color = const Color(0x30D189AA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();
  }

  void _paintFaceFeatures(
    Canvas canvas,
    double waveSin,
    double waveCos,
    double squashCurve,
  ) {
    canvas.save();
    canvas.translate(0, 6);

    // Cheeks warm subtly on breath & happy snap
    final cheekAlpha = (0.86 + 0.08 * waveSin + 0.06 * squashCurve).clamp(
      0.0,
      1.0,
    );
    final cheekPaint = Paint()
      ..color = AppColors.blush.withValues(alpha: cheekAlpha);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-72, 24), width: 34, height: 19),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(74, 28), width: 34, height: 19),
      cheekPaint,
    );

    final eyeScaleY = (1.0 - 0.88 * blinkAmount).clamp(0.12, 1.0);
    final gazeShift = Offset(
      2.6 * waveSin * (1.0 - squashCurve),
      1.3 * waveCos * (1.0 - squashCurve),
    );

    switch (mood) {
      case ClayBuddyMood.cozyRest:
        _drawSleepyArcEye(canvas, const Offset(-50, -10));
        _drawSleepyArcEye(canvas, const Offset(50, -10));
      case ClayBuddyMood.celebrating:
        _drawHappyArcEye(canvas, const Offset(-50, -12));
        _drawHappyArcEye(canvas, const Offset(50, -12));
      case ClayBuddyMood.inLove:
        _drawHeartEye(canvas, const Offset(-50, -12));
        _drawHeartEye(canvas, const Offset(50, -12));
      case ClayBuddyMood.focused:
      case ClayBuddyMood.curious:
        _drawGlossyEye(
          canvas,
          const Offset(-52, -12),
          43,
          54,
          eyeScaleY,
          gazeShift,
        );
        _drawGlossyEye(
          canvas,
          const Offset(52, -10),
          45,
          56,
          eyeScaleY,
          gazeShift,
        );
      case ClayBuddyMood.happy:
        _drawGlossyEye(
          canvas,
          const Offset(-52, -12),
          43,
          54,
          eyeScaleY,
          gazeShift,
        );
        _drawGlossyEye(
          canvas,
          const Offset(52, -10),
          45,
          56,
          eyeScaleY,
          gazeShift,
        );
      case ClayBuddyMood.cheerfulWink:
        _drawWinkChevron(canvas, const Offset(-52, -14));
        _drawGlossyEye(
          canvas,
          const Offset(52, -10),
          45,
          56,
          eyeScaleY,
          gazeShift,
        );
    }

    // Mouth
    if (mood == ClayBuddyMood.focused) {
      // Gentle attentive smile
      final path = Path()
        ..moveTo(-16, 14)
        ..quadraticBezierTo(0, 26, 16, 14);
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.mascotInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.5
          ..strokeCap = StrokeCap.round,
      );
    } else if (mood == ClayBuddyMood.curious) {
      // Cute surprised / curious 'o' mouth
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 22), width: 22, height: 26),
        Paint()..color = AppColors.mascotInk,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 28), width: 14, height: 10),
        Paint()..color = const Color(0xFFFF6E9B),
      );
    } else {
      // Happy D-shaped smile with clipped coral tongue
      final mouthPath = Path()
        ..moveTo(-23, 13)
        ..quadraticBezierTo(0, 17, 23, 13)
        ..cubicTo(24, 34, 12, 39, 0, 39)
        ..cubicTo(-12, 39, -24, 34, -23, 13)
        ..close();
      canvas.drawPath(mouthPath, Paint()..color = const Color(0xFF4E0E2A));

      canvas.save();
      canvas.clipPath(mouthPath);
      final tongueRect = Rect.fromCenter(
        center: const Offset(0, 30),
        width: 30,
        height: 22,
      );
      canvas.drawOval(
        tongueRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF6E9B), Color(0xFFF03E75)],
          ).createShader(tongueRect),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawWinkChevron(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 14, center.dy - 14)
      ..lineTo(center.dx + 12, center.dy)
      ..lineTo(center.dx - 14, center.dy + 14);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.mascotInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawSleepyArcEye(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 18, center.dy - 2)
      ..quadraticBezierTo(
        center.dx,
        center.dy + 15,
        center.dx + 18,
        center.dy - 2,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.mascotInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawHappyArcEye(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 18, center.dy + 6)
      ..quadraticBezierTo(
        center.dx,
        center.dy - 16,
        center.dx + 18,
        center.dy + 6,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.mascotInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawHeartEye(Canvas canvas, Offset center) {
    canvas.save();
    canvas.translate(center.dx, center.dy + 2);
    final path = Path()
      ..moveTo(0, 14)
      ..cubicTo(-20, 2, -20, -16, -9, -18)
      ..cubicTo(-3, -19, 0, -12, 0, -10)
      ..cubicTo(0, -12, 3, -19, 9, -18)
      ..cubicTo(20, -16, 20, 2, 0, 14)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.primaryVibrant);
    canvas.restore();
  }

  void _drawGlossyEye(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double scaleY,
    Offset gazeShift,
  ) {
    canvas.save();
    canvas.translate(
      center.dx + gazeShift.dx * 0.45,
      center.dy + gazeShift.dy * 0.45,
    );
    canvas.scale(1.0, scaleY);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.35),
          radius: 0.9,
          colors: [Color(0xFF5C173B), AppColors.mascotInk],
        ).createShader(rect),
    );
    if (scaleY > 0.35) {
      canvas.drawCircle(
        Offset(
          width * 0.16 + gazeShift.dx * 0.7,
          -height * 0.21 + gazeShift.dy * 0.7,
        ),
        width * 0.18,
        Paint()..color = Colors.white,
      );
    }
    canvas.restore();
  }

  void _paintActionTicks(Canvas canvas, double waveSin, double squash) {
    // Expressive clay burst capsules top-right (no random star sparkles)
    _drawBurstCapsule(
      canvas,
      const Offset(408, 172),
      width: 16,
      height: 44 + 4 * squash,
      rotation: 0.48 + 0.06 * squash + 0.03 * waveSin,
    );
    _drawBurstCapsule(
      canvas,
      const Offset(430, 206),
      width: 15,
      height: 40 + 4 * squash,
      rotation: 0.98 + 0.06 * squash - 0.03 * waveSin,
    );
  }

  void _drawBurstCapsule(
    Canvas canvas,
    Offset center, {
    required double width,
    required double height,
    required double rotation,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(width * 0.5));
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x348A062E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF5284), AppColors.mascotBody],
        ).createShader(rect),
    );
    canvas.restore();
  }

  void _drawClayCapsule(
    Canvas canvas,
    Rect rect, {
    required double radius,
    bool withShadow = false,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (withShadow) {
      canvas.drawRRect(
        rrect.shift(const Offset(-3, 5)),
        Paint()
          ..color = const Color(0x40780528)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 1.0,
          colors: [
            AppColors.mascotHighlight,
            AppColors.mascotBody,
            AppColors.mascotShadow,
          ],
          stops: [0.0, 0.62, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant ClayBuddyPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.breathPhase != breathPhase ||
        oldDelegate.blinkAmount != blinkAmount ||
        oldDelegate.snapProgress != snapProgress ||
        oldDelegate.showAccents != showAccents ||
        oldDelegate.headOnly != headOnly;
  }
}
