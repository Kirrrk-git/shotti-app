import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/mascot/shotti_pose.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

export 'package:shotti_app/core/widgets/mascot/shotti_pose.dart';

/// Coded twinkling 4-point star sparkles rendered around 2D Shotti mascots.
///
/// Honors `prefers-reduced-motion` by freezing at a clean static constellation.
class ShottiCodedSparkles extends StatefulWidget {
  const ShottiCodedSparkles({
    super.key,
    required this.size,
    this.primaryColor,
    this.secondaryColor = const Color(0xFF9CA3AF),
  });

  final double size;
  final Color? primaryColor;
  final Color secondaryColor;

  @override
  State<ShottiCodedSparkles> createState() => _ShottiCodedSparklesState();
}

class _ShottiCodedSparklesState extends State<ShottiCodedSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final Color mainColor =
        widget.primaryColor ?? AppColors.obsidian.withValues(alpha: 0.74);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _CodedSparklesPainter(
              phase: reduceMotion ? 0.28 : _controller.value,
              primaryColor: mainColor,
              secondaryColor: widget.secondaryColor,
            ),
          );
        },
      ),
    );
  }
}

class _CodedSparklesPainter extends CustomPainter {
  const _CodedSparklesPainter({
    required this.phase,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final double phase;
  final Color primaryColor;
  final Color secondaryColor;

  Path _fourPointStar(Offset center, double radius) {
    final double inner = radius * 0.28;
    return Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner * 0.55,
        center.dy - inner * 0.55,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.55,
        center.dy + inner * 0.55,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.55,
        center.dy + inner * 0.55,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.55,
        center.dy - inner * 0.55,
        center.dx,
        center.dy - radius,
      )
      ..close();
  }

  void _paintSparkle(
    Canvas canvas,
    Offset basePos,
    double baseRadius,
    double offsetPhase,
    Color color,
  ) {
    final double t = (phase + offsetPhase) % 1.0;
    final double wave = 0.5 - 0.5 * math.cos(t * 2 * math.pi);
    final double scale = 0.42 + 0.63 * wave;
    final double opacity = (0.28 + 0.72 * wave).clamp(0.0, 1.0);
    final double rot = math.sin(t * 2 * math.pi) * 0.12;
    final double dy = math.sin(t * 2 * math.pi) * -2.6;

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy + dy);
    canvas.rotate(rot);
    canvas.drawPath(
      _fourPointStar(Offset.zero, baseRadius * scale),
      Paint()
        ..color = color.withValues(alpha: opacity * color.a)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    _paintSparkle(
      canvas,
      Offset(w * 0.09, h * 0.24),
      w * 0.056,
      0.0,
      secondaryColor,
    );
    _paintSparkle(
      canvas,
      Offset(w * 0.90, h * 0.16),
      w * 0.070,
      0.35,
      primaryColor,
    );
    _paintSparkle(
      canvas,
      Offset(w * 0.95, h * 0.38),
      w * 0.042,
      0.68,
      secondaryColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CodedSparklesPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Expression state of Shotti's pocket-camera studio companion.
enum ShottiMascotState {
  /// Waiting: Attentive, focused framing expression.
  waiting,

  /// Nudging: Curious / thinking nudge while adjusting framing.
  nudging,

  /// Locked in: Happy winking / celebratory expression when ready to shoot.
  lockedIn,
}

/// Legacy enum maintained for API compatibility.
enum MascotAction {
  importReference,
  adjustOpacity,
  alignPose,
  nailedIt,
  capture,
  saved,
}

/// Legacy enum maintained for API compatibility.
enum MascotPose {
  hero,
  dreamer,
  floaty,
  peekaboo,
  happyWave,
  curious,
  heartful,
  shyBoo,
  zoom,
  cozy,
  nailedIt,
  saved,
  littleBoo,
}

/// Legacy enum maintained for API compatibility.
enum MascotExpression {
  happy,
  excited,
  wink,
  focused,
  proud,
  cheeky,
  thinking,
  inLove,
  surprised,
  sleepy,
}

enum _MascotSceneVariant { standard, hero, dreamer, avatar, logo }

/// Pre-warms Shotti's 2.5D PNG mascot illustrations so state changes render
/// without a cold-decode flash.
Future<void> precacheShottiMascot(
  BuildContext context,
  List<ShottiPose> poses,
) async {
  for (final path in const [
    'assets/brand/shotti_mascot_empty.png',
    'assets/brand/shotti_mascot_auth_wink.png',
  ]) {
    if (!context.mounted) return;
    try {
      await precacheImage(AssetImage(path), context);
    } catch (_) {}
  }
}

/// Expressive, interactive clay pocket-camera companion for Shotti.
///
/// Mirrors the Rive rig authored in `tool/mascot/rive/scene.rml` directly on
/// Flutter's GPU canvas with idle breathing, organic blinking, mood shifts, and
/// touch-triggered shutter-snap reactions.
class ShottiMascot extends StatefulWidget {
  const ShottiMascot({
    super.key,
    this.state = ShottiMascotState.waiting,
    this.size = 32.0,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.showSparkle = true,
    this.animate = false,
    this.interactive = false,
    this.useVector = true,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : _variant = _MascotSceneVariant.standard,
       shottiPose = null,
       pose = null,
       action = null,
       expression = null;

  /// Direct selector for any of Shotti's character states.
  const ShottiMascot.state(
    ShottiPose this.shottiPose, {
    super.key,
    this.size = 64.0,
    this.animate = false,
    this.interactive = false,
    this.showSparkle = true,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       bodyColor = Colors.white,
       outlineColor = AppColors.textPrimary,
       useVector = true,
       _variant = _MascotSceneVariant.standard,
       pose = null,
       action = null,
       expression = null;

  /// Expressive hero companion waving happily.
  const ShottiMascot.hero({
    super.key,
    this.size = 120.0,
    this.animate = true,
    this.interactive = true,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.lockedIn,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.hero,
       shottiPose = ShottiPose.poseHappyWave,
       pose = MascotPose.hero,
       action = null,
       expression = null;

  /// Cozy sleeping companion for empty states.
  const ShottiMascot.dreamer({
    super.key,
    this.size = 132.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = false,
       useVector = true,
       _variant = _MascotSceneVariant.dreamer,
       shottiPose = ShottiPose.poseDreamer,
       pose = MascotPose.dreamer,
       action = null,
       expression = null;

  /// Circular studio badge avatar.
  const ShottiMascot.avatar({
    super.key,
    this.size = 36.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow = false,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = false,
       useVector = true,
       _variant = _MascotSceneVariant.avatar,
       shottiPose = ShottiPose.expHappy,
       pose = null,
       action = null,
       expression = null;

  /// Brand logo mark.
  const ShottiMascot.logo({
    super.key,
    this.size = 64.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.lockedIn,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.logo,
       shottiPose = ShottiPose.poseHappyWave,
       pose = null,
       action = null,
       expression = null;

  /// Crisp vector rendering for camera pills, HUD, and small controls.
  const ShottiMascot.vector({
    super.key,
    this.state = ShottiMascotState.waiting,
    this.size = 32.0,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.showSparkle = false,
    this.animate = false,
    this.interactive = false,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : useVector = true,
       _variant = _MascotSceneVariant.standard,
       shottiPose = null,
       pose = null,
       action = null,
       expression = null;

  const ShottiMascot.pose(
    MascotPose this.pose, {
    super.key,
    this.size = 64.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.standard,
       shottiPose = null,
       action = null,
       expression = null;

  const ShottiMascot.action(
    MascotAction this.action, {
    super.key,
    this.size = 120.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.lockedIn,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.hero,
       shottiPose = null,
       pose = null,
       expression = null;

  const ShottiMascot.expression(
    MascotExpression this.expression, {
    super.key,
    this.size = 32.0,
    this.animate = false,
    this.interactive = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.onTap,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = false,
       useVector = true,
       _variant = _MascotSceneVariant.standard,
       shottiPose = null,
       pose = null,
       action = null;

  final ShottiMascotState state;
  final double size;
  final Color bodyColor;
  final Color outlineColor;
  final bool showSparkle;
  final bool animate;
  final bool interactive;
  final bool useVector;
  final bool? glow;
  final VoidCallback? onTap;
  final String? semanticLabel;

  final _MascotSceneVariant _variant;
  final ShottiPose? shottiPose;
  final MascotPose? pose;
  final MascotAction? action;
  final MascotExpression? expression;

  ShottiPose _resolvePose() {
    if (shottiPose != null) return shottiPose!;
    if (action != null) {
      return switch (action!) {
        MascotAction.importReference => ShottiPose.actImport,
        MascotAction.adjustOpacity => ShottiPose.actOpacity,
        MascotAction.alignPose => ShottiPose.actAlign,
        MascotAction.nailedIt => ShottiPose.actNailedIt,
        MascotAction.capture => ShottiPose.actCapture,
        MascotAction.saved => ShottiPose.actSaved,
      };
    }
    if (pose != null) {
      return switch (pose!) {
        MascotPose.hero => ShottiPose.poseHappyWave,
        MascotPose.dreamer => ShottiPose.poseDreamer,
        MascotPose.floaty => ShottiPose.poseFloaty,
        MascotPose.peekaboo => ShottiPose.posePeekaboo,
        MascotPose.happyWave => ShottiPose.poseHappyWave,
        MascotPose.curious => ShottiPose.poseCurious,
        MascotPose.heartful => ShottiPose.poseHeartful,
        MascotPose.shyBoo => ShottiPose.poseShyBoo,
        MascotPose.zoom => ShottiPose.poseZoom,
        MascotPose.cozy => ShottiPose.poseCozy,
        MascotPose.nailedIt => ShottiPose.actNailedIt,
        MascotPose.saved => ShottiPose.actSaved,
        MascotPose.littleBoo => ShottiPose.poseLittleBoo,
      };
    }
    if (expression != null) {
      return switch (expression!) {
        MascotExpression.happy => ShottiPose.expHappy,
        MascotExpression.excited => ShottiPose.expExcited,
        MascotExpression.wink => ShottiPose.expWink,
        MascotExpression.focused => ShottiPose.expFocused,
        MascotExpression.proud => ShottiPose.expProud,
        MascotExpression.cheeky => ShottiPose.expCheeky,
        MascotExpression.thinking => ShottiPose.expThinking,
        MascotExpression.inLove => ShottiPose.expInLove,
        MascotExpression.surprised => ShottiPose.expSurprised,
        MascotExpression.sleepy => ShottiPose.expSleepy,
      };
    }

    switch (_variant) {
      case _MascotSceneVariant.hero:
        return ShottiPose.poseHappyWave;
      case _MascotSceneVariant.dreamer:
        return ShottiPose.poseDreamer;
      case _MascotSceneVariant.logo:
        return ShottiPose.poseHappyWave;
      case _MascotSceneVariant.avatar:
        return ShottiPose.expHappy;
      case _MascotSceneVariant.standard:
        if (size <= 40.0) {
          return switch (state) {
            ShottiMascotState.waiting => ShottiPose.expFocused,
            ShottiMascotState.nudging => ShottiPose.expThinking,
            ShottiMascotState.lockedIn => ShottiPose.expWink,
          };
        }
        return switch (state) {
          ShottiMascotState.waiting => ShottiPose.poseFloaty,
          ShottiMascotState.nudging => ShottiPose.poseCurious,
          ShottiMascotState.lockedIn => ShottiPose.poseHappyWave,
        };
    }
  }

  @override
  State<ShottiMascot> createState() => _ShottiMascotState();
}

class _ShottiMascotState extends State<ShottiMascot>
    with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _snapController;
  bool _isPressed = false;
  bool _reduceMotion = false;

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.reduceMotion(context);
    _syncIdleLoops();
  }

  @override
  void didUpdateWidget(covariant ShottiMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncIdleLoops();
    }
    if (oldWidget.shottiPose != widget.shottiPose ||
        oldWidget.state != widget.state) {
      final reduceMotion = AppMotion.reduceMotion(context);
      _reduceMotion = reduceMotion;
      if (!reduceMotion && widget.animate && !_isTestEnv) {
        _triggerSnap(withHaptic: false, notifyTap: false);
      }
    }
  }

  void _syncIdleLoops() {
    // Head-only avatars are tiny chrome; looping them forces a repaint every
    // frame for the whole life of the screen, so they stay static.
    final bool allowIdleLoop = widget._variant != _MascotSceneVariant.avatar;
    if (widget.animate && allowIdleLoop && !_reduceMotion && !_isTestEnv) {
      if (!_breathController.isAnimating) {
        _breathController.repeat();
      }
    } else {
      _breathController.stop();
      _breathController.value = 0.0;
    }
  }

  void _triggerSnap({bool withHaptic = true, bool notifyTap = true}) {
    if (withHaptic) {
      HapticFeedback.lightImpact();
    }
    if (!AppMotion.reduceMotion(context) && !_isTestEnv) {
      _snapController.forward(from: 0.0);
    }
    if (notifyTap) {
      widget.onTap?.call();
    }
  }

  @override
  void dispose() {
    _breathController.dispose();
    _snapController.dispose();
    super.dispose();
  }

  String _assetForPose(ShottiPose resolvedPose) {
    if (widget._variant == _MascotSceneVariant.hero ||
        widget._variant == _MascotSceneVariant.logo) {
      return 'assets/brand/shotti_mascot_auth_wink.png';
    }
    if (widget._variant == _MascotSceneVariant.dreamer) {
      return 'assets/brand/shotti_mascot_empty.png';
    }
    return switch (resolvedPose) {
      ShottiPose.posePeekaboo ||
      ShottiPose.poseShyBoo ||
      ShottiPose.poseLittleBoo => 'assets/brand/shotti_mascot_welcome_peek.png',
      ShottiPose.poseHappyWave ||
      ShottiPose.expWink ||
      ShottiPose.expHappy ||
      ShottiPose.expExcited ||
      ShottiPose.expProud ||
      ShottiPose.expCheeky ||
      ShottiPose.expInLove ||
      ShottiPose.actNailedIt ||
      ShottiPose.actCapture ||
      ShottiPose.actSaved => 'assets/brand/shotti_mascot_auth_wink.png',
      _ => 'assets/brand/shotti_mascot_empty.png',
    };
  }

  @override
  Widget build(BuildContext context) {
    final resolvedPose = widget._resolvePose();
    final reduceMotion = AppMotion.reduceMotion(context);
    final showGlow =
        widget.glow ??
        (widget.size >= 64.0 && widget._variant != _MascotSceneVariant.avatar);
    final isHeadOnly =
        resolvedPose.isHeadOnly ||
        widget._variant == _MascotSceneVariant.avatar ||
        widget.size <= 38.0;
    final showAccents =
        widget.showSparkle && !isHeadOnly && widget.size >= 52.0;
    final String assetPath = _assetForPose(resolvedPose);
    final int cachePx = (widget.size * 2.5).round().clamp(96, 640);

    final Widget mascotImage = AnimatedBuilder(
      animation: Listenable.merge([_breathController, _snapController]),
      builder: (context, child) {
        final double dy = reduceMotion
            ? 0.0
            : math.sin(_breathController.value * 2 * math.pi) * -3.5;
        final double snap = reduceMotion ? 0.0 : _snapController.value;
        final double bounceScale = snap > 0
            ? 1.0 + 0.12 * math.sin(snap * math.pi)
            : 1.0;

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(scale: bounceScale, child: child),
        );
      },
      child: Image.asset(
        assetPath,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        cacheWidth: cachePx,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
      ),
    );

    Widget artwork;
    if (widget._variant == _MascotSceneVariant.avatar) {
      artwork = Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: const Color(0xFFE9EAEE),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            width: 1.2,
          ),
        ),
        padding: EdgeInsets.all(widget.size * 0.08),
        child: mascotImage,
      );
    } else {
      artwork = SizedBox(
        width: widget.size * 1.28,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (showGlow)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.mascotGlow.withValues(alpha: 0.24),
                        AppColors.sunbeam.withValues(alpha: 0.08),
                        AppColors.mascotGlow.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ),
            Center(child: mascotImage),
            if (showAccents) ShottiCodedSparkles(size: widget.size * 1.24),
          ],
        ),
      );
    }

    if (widget.interactive || widget.onTap != null) {
      artwork = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: _triggerSnap,
        child: AnimatedScale(
          scale: _isPressed && !reduceMotion ? 0.93 : 1.0,
          duration: AppMotion.resolveDuration(context, AppMotion.press),
          curve: AppMotion.easeOutExpo,
          child: artwork,
        ),
      );
    }

    if (widget.semanticLabel != null) {
      return Semantics(
        label: widget.semanticLabel,
        image: true,
        button: widget.interactive || widget.onTap != null,
        child: artwork,
      );
    }
    return ExcludeSemantics(child: artwork);
  }
}
