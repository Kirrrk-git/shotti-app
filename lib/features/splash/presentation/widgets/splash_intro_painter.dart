import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/splash/presentation/widgets/shotti_wordmark.dart';

/// Precomputed layout geometry for [SplashIntroPainter].
class SplashIntroGeometry {
  SplashIntroGeometry._({
    required this.stageSize,
    required this.heroEm,
    required this.wordmarkOrigin,
    required this.oCenter,
    required this.oRadius,
    required this.iDotCenter,
    required this.iDotRadius,
    required this.strokeWidth,
    required this.glyphs,
  });

  factory SplashIntroGeometry.forSize(Size stageSize) {
    final double heroEm = (stageSize.width * 0.24).clamp(52.0, 92.0);
    final Offset center = Offset(
      stageSize.width * 0.5,
      stageSize.height * 0.50,
    );
    final Offset wordmarkOrigin = Offset(
      center.dx - (ShottiWordmark.emWidth * 0.5) * heroEm,
      center.dy - (ShottiWordmark.emHeight * 0.52) * heroEm,
    );
    final Offset oCenter = wordmarkOrigin + ShottiWordmark.oCenterNorm * heroEm;
    final double oRadius = ShottiWordmark.oRadiusNorm * heroEm;
    final Offset iDotCenter = wordmarkOrigin + ShottiWordmark.iDotNorm * heroEm;
    final double iDotRadius = ShottiWordmark.iDotRadiusNorm * heroEm;
    final double strokeWidth = ShottiWordmark.strokeRatio * heroEm;

    return SplashIntroGeometry._(
      stageSize: stageSize,
      heroEm: heroEm,
      wordmarkOrigin: wordmarkOrigin,
      oCenter: oCenter,
      oRadius: oRadius,
      iDotCenter: iDotCenter,
      iDotRadius: iDotRadius,
      strokeWidth: strokeWidth,
      glyphs: ShottiWordmark.buildNormalizedGlyphs(),
    );
  }

  final Size stageSize;
  final double heroEm;
  final Offset wordmarkOrigin;
  final Offset oCenter;
  final double oRadius;
  final Offset iDotCenter;
  final double iDotRadius;
  final double strokeWidth;
  final List<WordmarkGlyph> glyphs;
}

/// Pure bold kinetic typography splash sequence:
/// 1. Crisp optical alignment axes sweep inward around the typographic center.
/// 2. The Coral-Berry `'o'` optical ring locks cleanly with concentric wave.
/// 3. Bold `'s'`, `'h'`, `'t'`, `'t'`, `'i'` glyphs expand outward symmetrically
///    from `'o'` with crisp masked overshoot and chromatic trailing ink.
/// 4. The Coral `'i'` dot slams cleanly down with a sharp circular beat ripple
///    above the expanding tricolor editorial rule.
class SplashIntroPainter extends CustomPainter {
  const SplashIntroPainter({
    required this.progress,
    required this.geometry,
    required this.reduceMotion,
  });

  final double progress;
  final SplashIntroGeometry geometry;
  final bool reduceMotion;

  static double _segment(double t, double start, double end) {
    if (t <= start) return 0.0;
    if (t >= end) return 1.0;
    return (t - start) / (end - start);
  }

  static double _easeBackBold(double t) {
    const double c1 = 1.65;
    const double c3 = c1 + 1.0;
    final double x = t - 1.0;
    return 1.0 + c3 * x * x * x + c1 * x * x;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double t = reduceMotion ? 1.0 : progress.clamp(0.0, 1.0);
    final double em = geometry.heroEm;
    final Offset origin = geometry.wordmarkOrigin;
    final double strokeW = geometry.strokeWidth;

    _paintAmbientGlow(canvas, t, em);
    _paintAlignmentGridLines(canvas, t, em);
    _paintKineticOuterLetters(canvas, t, em, origin, strokeW);
    _paintOpticalRingO(canvas, t, em, strokeW);
    _paintShutterDropDot(canvas, t, em);
    _paintFramingBracketsAndRule(canvas, t, em, origin);
  }

  void _paintAmbientGlow(Canvas canvas, double t, double em) {
    final double glowIn = Curves.easeOut.transform(_segment(t, 0.0, 0.25));
    final double glowRadius = em * 1.55;
    final Paint glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.mascotGlow.withValues(alpha: 0.13 * glowIn),
              AppColors.warningTint.withValues(alpha: 0.09 * glowIn),
              AppColors.background.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(
            Rect.fromCircle(center: geometry.oCenter, radius: glowRadius),
          );
    canvas.drawCircle(geometry.oCenter, glowRadius, glowPaint);
  }

  void _paintAlignmentGridLines(Canvas canvas, double t, double em) {
    if (reduceMotion) return;
    final double enter = Curves.easeOutCubic.transform(_segment(t, 0.0, 0.16));
    final double exit = Curves.easeInCubic.transform(_segment(t, 0.22, 0.44));
    final double alpha = (enter * (1.0 - exit) * 0.48).clamp(0.0, 1.0);
    if (alpha <= 0.01) return;

    final double halfSpan = em * lerpDouble(2.1, 1.3, enter)!;
    final Offset c = geometry.oCenter;
    final Paint linePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: alpha)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    // Horizontal & vertical focal alignment axes crossing 'o'.
    canvas.drawLine(
      Offset(c.dx - halfSpan, c.dy),
      Offset(c.dx + halfSpan, c.dy),
      linePaint,
    );
    canvas.drawLine(
      Offset(c.dx, c.dy - halfSpan * 0.55),
      Offset(c.dx, c.dy + halfSpan * 0.55),
      linePaint,
    );
  }

  void _paintOpticalRingO(Canvas canvas, double t, double em, double strokeW) {
    final double enter = reduceMotion ? 1.0 : _segment(t, 0.04, 0.28);
    if (enter <= 0.0) return;

    final double lockScale = reduceMotion
        ? 1.0
        : lerpDouble(0.45, 1.0, _easeBackBold(enter))!;
    final double sweepTurn = reduceMotion
        ? 0.0
        : lerpDouble(
            -math.pi * 0.45,
            0.0,
            AppMotion.easeOutExpo.transform(enter),
          )!;

    // Concentric optical focus ring ripple when 'o' locks (`0.20..0.46`).
    final double pulseT = reduceMotion ? 0.0 : _segment(t, 0.20, 0.46);
    if (pulseT > 0.0 && pulseT < 1.0) {
      final double easedPulse = Curves.easeOutCubic.transform(pulseT);
      canvas.drawCircle(
        geometry.oCenter,
        geometry.oRadius * lerpDouble(1.0, 1.75, easedPulse)!,
        Paint()
          ..color = AppColors.primaryVibrant.withValues(
            alpha: (1.0 - easedPulse) * 0.42,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    canvas.save();
    canvas.translate(geometry.oCenter.dx, geometry.oCenter.dy);
    canvas.rotate(sweepTurn);
    canvas.scale(lockScale);
    canvas.translate(-geometry.oCenter.dx, -geometry.oCenter.dy);

    final double fadeIn = Curves.easeOut.transform(
      (enter * 1.6).clamp(0.0, 1.0),
    );
    final Rect shaderRect = Rect.fromCircle(
      center: geometry.oCenter,
      radius: geometry.oRadius,
    );

    // Subtle soft blush core behind ring.
    canvas.drawCircle(
      geometry.oCenter,
      geometry.oRadius * 0.88,
      Paint()..color = AppColors.primaryTint.withValues(alpha: 0.48 * fadeIn),
    );

    // Bold Coral-Berry to Watermelon geometric stroke ring.
    canvas.drawCircle(
      geometry.oCenter,
      geometry.oRadius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryVibrant],
        ).createShader(shaderRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 1.06
        ..strokeCap = StrokeCap.round,
    );

    // Crisp minimal curved white lens sheen inside top-left arc of 'o'.
    canvas.drawArc(
      Rect.fromCircle(
        center: geometry.oCenter,
        radius: geometry.oRadius * 0.56,
      ),
      -math.pi * 0.82,
      math.pi * 0.36,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.80 * fadeIn)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.22
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _paintKineticOuterLetters(
    Canvas canvas,
    double t,
    double em,
    Offset origin,
    double strokeW,
  ) {
    final Paint inkPaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint echoPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final WordmarkGlyph glyph in geometry.glyphs) {
      if (glyph.isO) continue;

      final double start = 0.16 + glyph.staggerIndex * 0.06;
      final double end = start + 0.26;
      final double raw = reduceMotion ? 1.0 : _segment(t, start, end);
      if (raw <= 0.0) continue;

      final double drawT = Curves.easeOutCubic.transform(raw);
      final double springT = _easeBackBold(raw);

      final Path trimmed = ShottiWordmark.extractTrimmedPath(glyph.path, drawT);
      final Path scaled = ShottiWordmark.scalePath(trimmed, em, origin);

      // Symmetrical outward burst relative to central 'o'.
      final double sideDir = glyph.centerX < ShottiWordmark.oCenterNorm.dx
          ? -1.0
          : 1.0;
      final double expandDx = reduceMotion
          ? 0.0
          : -sideDir * em * 0.24 * (1.0 - springT);
      final double liftDy = reduceMotion ? 0.0 : em * 0.09 * (1.0 - springT);
      final double skewRot = reduceMotion
          ? 0.0
          : sideDir * 0.09 * (1.0 - springT);

      final Offset pivot = Offset(
        origin.dx + glyph.centerX * em,
        origin.dy + 0.56 * em,
      );

      final double alpha = Curves.easeOut.transform(
        (raw * 1.9).clamp(0.0, 1.0),
      );

      canvas.save();
      canvas.translate(pivot.dx + expandDx, pivot.dy + liftDy);
      canvas.rotate(skewRot);
      canvas.translate(-pivot.dx, -pivot.dy);

      // Brief bold chromatic coral ghost trailing fast kinetic expansion.
      final double trailOpacity = (1.0 - raw).clamp(0.0, 1.0);
      if (!reduceMotion && trailOpacity > 0.03) {
        canvas.save();
        canvas.translate(-sideDir * 2.5 * trailOpacity, 1.8 * trailOpacity);
        echoPaint.color = AppColors.primaryVibrant.withValues(
          alpha: 0.24 * trailOpacity,
        );
        canvas.drawPath(scaled, echoPaint);
        canvas.restore();
      }

      inkPaint.color = AppColors.textPrimary.withValues(alpha: alpha);
      canvas.drawPath(scaled, inkPaint);
      canvas.restore();
    }
  }

  void _paintShutterDropDot(Canvas canvas, double t, double em) {
    final double dropT = reduceMotion ? 1.0 : _segment(t, 0.44, 0.64);
    if (dropT <= 0.0) return;

    final double eased = _easeBackBold(dropT);
    final double dropY = reduceMotion
        ? 0.0
        : lerpDouble(-em * 0.34, 0.0, eased)!;
    final double alpha = Curves.easeOut.transform(
      (dropT * 1.8).clamp(0.0, 1.0),
    );

    // Squash cushion when dot lands on top of `'i'`.
    final double impact = reduceMotion ? 0.0 : _segment(t, 0.56, 0.72);
    final double wave = (impact > 0.0 && impact < 1.0)
        ? math.sin(impact * math.pi * 2) * (1.0 - impact)
        : 0.0;
    final double sx = 1.0 + wave * 0.24;
    final double sy = 1.0 - wave * 0.22;

    final Offset dotPos = geometry.iDotCenter + Offset(0.0, dropY);

    // Clean single geometric impact ripple around dot (no sparkles).
    if (!reduceMotion && impact > 0.0 && impact < 1.0) {
      final double r = lerpDouble(
        geometry.iDotRadius * 1.1,
        geometry.iDotRadius * 2.9,
        Curves.easeOutCubic.transform(impact),
      )!;
      canvas.drawCircle(
        geometry.iDotCenter,
        r,
        Paint()
          ..color = AppColors.primaryVibrant.withValues(
            alpha: (1.0 - impact) * 0.42,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    canvas.save();
    canvas.translate(dotPos.dx, dotPos.dy);
    canvas.scale(sx, sy);

    canvas.drawCircle(
      Offset.zero,
      geometry.iDotRadius,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryVibrant.withValues(alpha: alpha),
                AppColors.primary.withValues(alpha: alpha),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset.zero, radius: geometry.iDotRadius),
            ),
    );
    canvas.drawCircle(
      Offset(-geometry.iDotRadius * 0.25, -geometry.iDotRadius * 0.25),
      geometry.iDotRadius * 0.24,
      Paint()..color = Colors.white.withValues(alpha: 0.75 * alpha),
    );

    canvas.restore();
  }

  void _paintFramingBracketsAndRule(
    Canvas canvas,
    double t,
    double em,
    Offset origin,
  ) {
    final double wordLeft = origin.dx;
    final double wordRight = origin.dx + ShottiWordmark.emWidth * em;
    final double wordTop = origin.dy + em * 0.05;
    final double wordBottom = origin.dy + em * 0.90;

    // Minimal geometric crop marks snapping tightly during lockup.
    final double bracketIn = Curves.easeOutCubic.transform(
      _segment(t, 0.48, 0.66),
    );
    final double bracketOut = Curves.easeOutCubic.transform(
      _segment(t, 0.78, 0.94),
    );
    final double bracketAlpha = reduceMotion
        ? 0.0
        : (bracketIn * (1.0 - bracketOut) * 0.68).clamp(0.0, 1.0);

    if (bracketAlpha > 0.01) {
      final double spreadX = lerpDouble(em * 0.36, em * 0.24, bracketIn)!;
      final double spreadY = lerpDouble(em * 0.22, em * 0.14, bracketIn)!;
      final Rect bounds = Rect.fromLTRB(
        wordLeft - spreadX,
        wordTop - spreadY,
        wordRight + spreadX,
        wordBottom + spreadY,
      );
      final double tickLen = em * 0.16;
      final Paint tickPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: bracketAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(
        Path()
          ..moveTo(bounds.left, bounds.top + tickLen)
          ..lineTo(bounds.left, bounds.top)
          ..lineTo(bounds.left + tickLen, bounds.top)
          ..moveTo(bounds.right - tickLen, bounds.top)
          ..lineTo(bounds.right, bounds.top)
          ..lineTo(bounds.right, bounds.top + tickLen)
          ..moveTo(bounds.left, bounds.bottom - tickLen)
          ..lineTo(bounds.left, bounds.bottom)
          ..lineTo(bounds.left + tickLen, bounds.bottom)
          ..moveTo(bounds.right - tickLen, bounds.bottom)
          ..lineTo(bounds.right, bounds.bottom)
          ..lineTo(bounds.right, bounds.bottom - tickLen),
        tickPaint,
      );
    }

    // Precision Heartbeat tricolor baseline expanding from center.
    final double ruleT = reduceMotion
        ? 1.0
        : AppMotion.easeOutExpo.transform(_segment(t, 0.56, 0.78));
    if (ruleT <= 0.01) return;

    final double cx = geometry.stageSize.width * 0.5;
    final double halfWidth = (ShottiWordmark.emWidth * em * 0.38) * ruleT;
    final double ruleY = wordBottom + em * 0.13;
    final Rect ruleRect = Rect.fromLTRB(
      cx - halfWidth,
      ruleY - 2,
      cx + halfWidth,
      ruleY + 2,
    );
    canvas.drawLine(
      Offset(cx - halfWidth, ruleY),
      Offset(cx + halfWidth, ruleY),
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.0),
            AppColors.primaryVibrant.withValues(alpha: 0.85 * ruleT),
            AppColors.sunbeam.withValues(alpha: 0.85 * ruleT),
            AppColors.studioMint.withValues(alpha: 0.80 * ruleT),
            AppColors.studioMint.withValues(alpha: 0.0),
          ],
        ).createShader(ruleRect)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant SplashIntroPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.reduceMotion != reduceMotion ||
        oldDelegate.geometry != geometry;
  }
}
