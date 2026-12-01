import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/splash/presentation/widgets/shotti_wordmark.dart';

/// Precomputed layout geometry for the kinetic typographic splash sequence.
class SplashIntroGeometry {
  SplashIntroGeometry._({
    required this.stageSize,
    required this.center,
    required this.heroEm,
    required this.wordmarkOrigin,
    required this.oCenter,
    required this.glyphs,
  });

  factory SplashIntroGeometry.forSize(Size stageSize) {
    final center = Offset(stageSize.width * 0.5, stageSize.height * 0.45);
    final heroEm = (stageSize.width * 0.155).clamp(44.0, 64.0);
    final wordmarkOrigin = Offset(
      center.dx - (ShottiWordmark.emWidth * 0.5) * heroEm,
      center.dy - (ShottiWordmark.emHeight * 0.52) * heroEm,
    );
    final oCenter =
        wordmarkOrigin +
        Offset(
          ShottiWordmark.oCenterNorm.dx * heroEm,
          ShottiWordmark.oCenterNorm.dy * heroEm,
        );

    return SplashIntroGeometry._(
      stageSize: stageSize,
      center: center,
      heroEm: heroEm,
      wordmarkOrigin: wordmarkOrigin,
      oCenter: oCenter,
      glyphs: ShottiWordmark.buildNormalizedGlyphs(),
    );
  }

  final Size stageSize;
  final Offset center;
  final double heroEm;
  final Offset wordmarkOrigin;
  final Offset oCenter;
  final List<WordmarkGlyph> glyphs;
}

/// Choreographs Shotti's 3.4-second kinetic typographic intro:
///
/// 1. Viewfinder focus brackets snap softly around center while hairline
///    letterforms (`s h o t t i`) draw in with wide editorial tracking.
/// 2. Typography evolves: tracking tightens smoothly, stroke weight blooms
///    from hairline to bold monoline, color deepens to Brand Violet, and the
///    `'o'` performs an optical aperture ring focus pulse while the `'i'` dot
///    arcs gracefully into place.
/// 3. The evolved wordmark elevates smoothly into lockup position above an
///    expanding editorial hairline rule, leaving room for the staggered tagline.
class SplashIntroPainter extends CustomPainter {
  const SplashIntroPainter({
    required this.progress,
    required this.geometry,
    required this.reduceMotion,
  });

  final double progress;
  final SplashIntroGeometry geometry;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final p = reduceMotion ? 1.0 : progress.clamp(0.0, 1.0);
    final em = geometry.heroEm;

    // Beat 3 (0.58..0.80): whole wordmark glides smoothly upward (-20px) into lockup
    final liftT = reduceMotion
        ? 1.0
        : AppMotion.easeOutExpo.transform(((p - 0.58) / 0.22).clamp(0.0, 1.0));
    final liftY = -20.0 * liftT;
    final origin = geometry.wordmarkOrigin + Offset(0, liftY);

    // Beat 1 -> Beat 2: Tracking evolution (wide 1.24x -> tight 1.0x)
    final kerningT = reduceMotion
        ? 1.0
        : AppMotion.easeInOutSmooth.transform(
            ((p - 0.24) / 0.30).clamp(0.0, 1.0),
          );
    final trackingScale = lerpDouble(1.22, 1.0, kerningT)!;

    // Beat 2: Stroke weight blooms from crisp hairline (0.042*em) to bold (0.142*em)
    final weightT = reduceMotion
        ? 1.0
        : Curves.easeOutCubic.transform(((p - 0.28) / 0.28).clamp(0.0, 1.0));
    final strokeW = lerpDouble(em * 0.044, em * 0.142, weightT)!;

    // Color evolves from editorial slate (#5E566B) -> Brand Violet (#5B3FD9)
    final wordColor = Color.lerp(
      AppColors.textSecondary,
      AppColors.primary,
      weightT,
    )!;

    // Beat 1 (0.00..0.38): Precision viewfinder corner reticle frames the drawing type
    if (!reduceMotion && p < 0.42) {
      _paintViewfinderBrackets(canvas, p, em, origin);
    }

    // Draw each glyph with staggered draw-on, baseline float, tracking, and 'o' aperture pulse
    const stagger = 0.028;
    const drawSpan = 0.16;

    for (int i = 0; i < geometry.glyphs.length; i++) {
      final glyph = geometry.glyphs[i];
      final localDraw = reduceMotion
          ? 1.0
          : AppMotion.easeOutExpo.transform(
              ((p - i * stagger) / drawSpan).clamp(0.0, 1.0),
            );
      if (localDraw <= 0.0) continue;

      final floatY = reduceMotion ? 0.0 : (1.0 - localDraw) * 10.0;

      // Expand/compress each glyph horizontally relative to wordmark center
      final centerOffsetFromMid =
          (glyph.centerX - (ShottiWordmark.emWidth * 0.5)) * em;
      final spreadShiftX = centerOffsetFromMid * (trackingScale - 1.0);

      // Subtle optical aperture breath on 'o' during Beat 2 (0.34..0.56)
      double oScale = 1.0;
      if (glyph.isO && !reduceMotion && p >= 0.32 && p <= 0.60) {
        final pulsePhase = ((p - 0.32) / 0.28).clamp(0.0, 1.0);
        oScale = 1.0 + 0.11 * math.sin(pulsePhase * math.pi);
      }

      Path glyphPath = ShottiWordmark.extractTrimmedPath(glyph.path, localDraw);
      if (glyph.isO && oScale != 1.0) {
        final scaledO = Path();
        final c = ShottiWordmark.oCenterNorm;
        final m = Matrix4.identity()
          ..translateByDouble(c.dx, c.dy, 0.0, 1.0)
          ..scaleByDouble(oScale, oScale, 1.0, 1.0)
          ..translateByDouble(-c.dx, -c.dy, 0.0, 1.0);
        scaledO.addPath(glyphPath.transform(m.storage), Offset.zero);
        glyphPath = scaledO;
      }

      final paintedPath = ShottiWordmark.scalePath(
        glyphPath,
        em,
        origin + Offset(spreadShiftX, floatY),
      );

      canvas.drawPath(
        paintedPath,
        Paint()
          ..color = wordColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Coral focus ring sweep around 'o' during optical focus pulse
      if (glyph.isO && !reduceMotion && p >= 0.30 && p <= 0.64) {
        final sweepT = Curves.easeInOutCubic.transform(
          ((p - 0.30) / 0.20).clamp(0.0, 1.0),
        );
        final fadeOut = (1.0 - ((p - 0.50) / 0.14).clamp(0.0, 1.0));
        if (sweepT > 0 && fadeOut > 0) {
          final ringCenter =
              origin +
              Offset(
                ShottiWordmark.oCenterNorm.dx * em + spreadShiftX,
                ShottiWordmark.oCenterNorm.dy * em + floatY,
              );
          final ringRadius =
              (ShottiWordmark.oRadiusNorm * em * oScale) + (strokeW * 0.95);
          canvas.drawArc(
            Rect.fromCircle(center: ringCenter, radius: ringRadius),
            -math.pi * 0.75,
            math.pi * 1.45 * sweepT,
            false,
            Paint()
              ..color = AppColors.coralVibrant.withValues(alpha: 0.72 * fadeOut)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2
              ..strokeCap = StrokeCap.round,
          );
        }
      }

      // Kinetic 'i' dot arc & settle
      if (glyph.isI) {
        final dotAppear = reduceMotion
            ? 1.0
            : Curves.easeOutBack.transform(((p - 0.22) / 0.14).clamp(0.0, 1.0));
        if (dotAppear > 0) {
          final arcT = reduceMotion ? 1.0 : ((p - 0.24) / 0.30).clamp(0.0, 1.0);
          // Graceful upward parabolic hop before landing cleanly above 'i'
          final arcLift = reduceMotion
              ? 0.0
              : math.sin(arcT * math.pi) * (em * 0.34);

          final dotCenter =
              origin +
              Offset(
                ShottiWordmark.iDotNorm.dx * em + spreadShiftX,
                ShottiWordmark.iDotNorm.dy * em - arcLift,
              );
          final dotR =
              ShottiWordmark.iDotRadiusNorm *
              em *
              dotAppear *
              lerpDouble(0.85, 1.06, weightT)!;

          canvas.drawCircle(
            dotCenter,
            dotR,
            Paint()..color = AppColors.coralVibrant,
          );
        }
      }
    }

    // Beat 3 (0.58..0.82): Editorial hairline divider rule expands from center below wordmark
    final ruleT = reduceMotion
        ? 1.0
        : AppMotion.easeOutExpo.transform(((p - 0.58) / 0.20).clamp(0.0, 1.0));
    if (ruleT > 0.01) {
      final ruleY = origin.dy + em * 1.04;
      final halfW = 68.0 * ruleT;
      final ruleRect = Rect.fromLTRB(
        geometry.center.dx - halfW,
        ruleY - 0.75,
        geometry.center.dx + halfW,
        ruleY + 0.75,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(ruleRect, const Radius.circular(1)),
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.0),
              AppColors.primary.withValues(alpha: 0.45),
              AppColors.coralVibrant.withValues(alpha: 0.55),
              AppColors.primary.withValues(alpha: 0.0),
            ],
          ).createShader(ruleRect),
      );
    }

    // Subtle geometric studio sparks (ambient accent layer, never overwhelming)
    if (p >= 0.46 || reduceMotion) {
      _paintStudioGlints(canvas, p, em, origin);
    }
  }

  void _paintViewfinderBrackets(
    Canvas canvas,
    double p,
    double em,
    Offset origin,
  ) {
    final enterT = AppMotion.easeOutExpo.transform((p / 0.14).clamp(0.0, 1.0));
    final exitT = (1.0 - ((p - 0.24) / 0.18).clamp(0.0, 1.0));
    final alpha = enterT * exitT * 0.48;
    if (alpha <= 0.01) return;

    final padX = lerpDouble(28.0, 18.0, enterT)!;
    final padY = lerpDouble(22.0, 14.0, enterT)!;
    final bounds = Rect.fromLTWH(
      origin.dx - padX,
      origin.dy - padY,
      ShottiWordmark.emWidth * em + padX * 2,
      ShottiWordmark.emHeight * em + padY * 2,
    );

    final len = 14.0 * enterT;
    final paint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(bounds.topLeft, bounds.topLeft + Offset(len, 0), paint);
    canvas.drawLine(bounds.topLeft, bounds.topLeft + Offset(0, len), paint);
    // Top-right
    canvas.drawLine(bounds.topRight, bounds.topRight + Offset(-len, 0), paint);
    canvas.drawLine(bounds.topRight, bounds.topRight + Offset(0, len), paint);
    // Bottom-left
    canvas.drawLine(
      bounds.bottomLeft,
      bounds.bottomLeft + Offset(len, 0),
      paint,
    );
    canvas.drawLine(
      bounds.bottomLeft,
      bounds.bottomLeft + Offset(0, -len),
      paint,
    );
    // Bottom-right
    canvas.drawLine(
      bounds.bottomRight,
      bounds.bottomRight + Offset(-len, 0),
      paint,
    );
    canvas.drawLine(
      bounds.bottomRight,
      bounds.bottomRight + Offset(0, -len),
      paint,
    );
  }

  void _paintStudioGlints(Canvas canvas, double p, double em, Offset origin) {
    final appear = reduceMotion
        ? 1.0
        : Curves.easeOutBack.transform(((p - 0.46) / 0.20).clamp(0.0, 1.0));
    if (appear <= 0) return;

    final wordRight = origin.dx + ShottiWordmark.emWidth * em;
    final wordLeft = origin.dx;

    final glints = <(Offset, double, Color, double)>[
      (
        Offset(wordRight + 10, origin.dy + em * 0.02),
        6.5,
        AppColors.sunbeam,
        0.0,
      ),
      (
        Offset(wordLeft - 12, origin.dy + em * 0.85),
        4.8,
        AppColors.lavender400,
        0.12,
      ),
    ];

    for (final (pos, maxR, color, delay) in glints) {
      final local = ((appear - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final twinkle = reduceMotion
          ? 1.0
          : 0.86 + 0.14 * math.sin(p * math.pi * 5 + delay * 12);
      _drawSparkle(canvas, pos, maxR * local * twinkle, color);
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    if (r <= 0.4) return;
    final ir = r * 0.26;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + ir, center.dy - ir)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx + ir, center.dy + ir)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - ir, center.dy + ir)
      ..lineTo(center.dx - r, center.dy)
      ..lineTo(center.dx - ir, center.dy - ir)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant SplashIntroPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.reduceMotion != reduceMotion ||
        oldDelegate.geometry.stageSize != geometry.stageSize;
  }
}
