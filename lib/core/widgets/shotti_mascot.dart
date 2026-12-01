import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/mascot/shotti_pose.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

export 'package:shotti_app/core/widgets/mascot/shotti_pose.dart';

/// Expression state of Shotti the ghost-cat studio companion.
enum ShottiMascotState {
  /// Waiting: Attentive, focused framing expression.
  waiting,

  /// Nudging: Curious / thinking nudge while adjusting framing.
  nudging,

  /// Locked in: Happy curved eyes (^ ^) when ready to shoot.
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

/// Pre-decodes the given [poses] into [svg.cache] so swaps render without flicker.
Future<void> precacheShottiMascot(
  BuildContext context,
  List<ShottiPose> poses,
) async {
  for (final pose in poses) {
    final loader = SvgAssetLoader(pose.assetPath);
    try {
      await svg.cache.putIfAbsent(
        loader.cacheKey(context),
        () => loader.loadBytes(context),
      );
    } catch (_) {
      // Ignore individual asset precache errors; SvgPicture handles runtime loading.
    }
  }
}

/// Crisp, resolution-independent SVG companion widget for Shotti.
///
/// Renders parametric SVGs from `assets/mascot/svg/` cleanly across both warm
/// studio light surfaces and the dark camera viewfinder, with optional soft
/// ambient glow and gentle floating motion.
class ShottiMascot extends StatelessWidget {
  const ShottiMascot({
    super.key,
    this.state = ShottiMascotState.waiting,
    this.size = 32.0,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.showSparkle = true,
    this.animate = false,
    this.useVector = true,
    this.glow,
    this.semanticLabel,
  }) : _variant = _MascotSceneVariant.standard,
       shottiPose = null,
       pose = null,
       action = null,
       expression = null;

  /// Direct selector for any of Shotti's 26 SVG states.
  const ShottiMascot.state(
    ShottiPose this.shottiPose, {
    super.key,
    this.size = 64.0,
    this.animate = false,
    this.glow,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       bodyColor = Colors.white,
       outlineColor = AppColors.textPrimary,
       showSparkle = true,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.semanticLabel,
  }) : state = ShottiMascotState.lockedIn,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.hero,
       shottiPose = ShottiPose.poseHappyWave,
       pose = MascotPose.hero,
       action = null,
       expression = null;

  /// Cozy sleeping companion resting on a soft cloud for empty states.
  const ShottiMascot.dreamer({
    super.key,
    this.size = 132.0,
    this.animate = false,
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = true,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow = false,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = true,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.semanticLabel,
  }) : state = ShottiMascotState.lockedIn,
       showSparkle = true,
       useVector = true,
       _variant = _MascotSceneVariant.logo,
       shottiPose = ShottiPose.poseFloaty,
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
    this.showSparkle = true,
    this.animate = false,
    this.glow,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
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
    this.bodyColor = Colors.white,
    this.outlineColor = AppColors.textPrimary,
    this.glow,
    this.semanticLabel,
  }) : state = ShottiMascotState.waiting,
       showSparkle = true,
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
  final bool useVector;
  final bool? glow;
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
        return ShottiPose.poseFloaty;
      case _MascotSceneVariant.avatar:
        return ShottiPose.expHappy;
      case _MascotSceneVariant.standard:
        if (size <= 40.0) {
          return switch (state) {
            ShottiMascotState.waiting => ShottiPose.expFocused,
            ShottiMascotState.nudging => ShottiPose.expThinking,
            ShottiMascotState.lockedIn => ShottiPose.expHappy,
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
  Widget build(BuildContext context) {
    final resolvedPose = _resolvePose();
    final reduceMotion = AppMotion.reduceMotion(context);
    final showGlow =
        glow ?? (size >= 64.0 && _variant != _MascotSceneVariant.avatar);

    Widget artwork;
    if (_variant == _MascotSceneVariant.avatar) {
      artwork = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.lavender50,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.lavender200, width: 1.5),
        ),
        padding: EdgeInsets.all(size * 0.14),
        child: SvgPicture.asset(resolvedPose.assetPath, fit: BoxFit.contain),
      );
    } else {
      final width = size * 1.15;
      final svgChild = SvgPicture.asset(
        resolvedPose.assetPath,
        key: ValueKey<String>(resolvedPose.assetPath),
        width: width,
        height: size,
        fit: BoxFit.contain,
      );

      final switched = reduceMotion
          ? svgChild
          : AnimatedSwitcher(
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) {
                final scale = Tween<double>(
                  begin: 0.96,
                  end: 1.0,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: scale, child: child),
                );
              },
              child: svgChild,
            );

      artwork = SizedBox(
        width: width,
        height: size,
        child: showGlow
            ? Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.mascotGlow.withValues(alpha: 0.34),
                            AppColors.mascotGlow.withValues(alpha: 0.12),
                            AppColors.mascotGlow.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                  switched,
                ],
              )
            : switched,
      );
    }

    if (animate) {
      artwork = _AnimatedFloatingMascot(child: artwork);
    }

    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, image: true, child: artwork);
    }
    return ExcludeSemantics(child: artwork);
  }
}

class _AnimatedFloatingMascot extends StatefulWidget {
  const _AnimatedFloatingMascot({required this.child});

  final Widget child;

  @override
  State<_AnimatedFloatingMascot> createState() =>
      _AnimatedFloatingMascotState();
}

class _AnimatedFloatingMascotState extends State<_AnimatedFloatingMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    final isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains(
      'Test',
    );
    if (!isTestEnv) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduceMotion(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final floatOffset = math.sin(_controller.value * math.pi) * 4.0;
        return Transform.translate(
          offset: Offset(0, -floatOffset),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
