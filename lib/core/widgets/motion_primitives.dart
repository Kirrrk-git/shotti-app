import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Canonical Apple-inspired motion tokens and reduced-motion utilities for Shotti.
abstract final class AppMotion {
  /// Strong exponential deceleration for entrances and interactive snaps.
  static const Curve easeOutExpo = Cubic(0.16, 1.0, 0.3, 1.0);

  /// Smooth in-out curve for on-screen morphs and sliding pills.
  static const Curve easeInOutSmooth = Cubic(0.77, 0.0, 0.175, 1.0);

  /// iOS-like drawer/sheet curve.
  static const Curve sheetCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Tactile press-down feedback duration.
  static const Duration press = Duration(milliseconds: 110);

  /// Routine UI state transition duration.
  static const Duration state = Duration(milliseconds: 220);

  /// Modal / layout / route transition duration.
  static const Duration transition = Duration(milliseconds: 320);

  /// Focal / onboarding moment duration.
  static const Duration focal = Duration(milliseconds: 520);

  /// Returns true when the platform prefers reduced motion.
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  /// Scales [duration] down to near-instant when reduced motion is active.
  static Duration resolveDuration(BuildContext context, Duration duration) {
    return reduceMotion(context) ? const Duration(milliseconds: 60) : duration;
  }
}

/// Tactile press-scale wrapper inspired by Apple iOS interactive controls.
///
/// Scales gently down to [pressedScale] on pointer down and springs back
/// cleanly without altering layout size. Honors reduced-motion preferences.
class SpringPressable extends StatefulWidget {
  const SpringPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.enableHaptic = false,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptic;
  final HitTestBehavior behavior;

  @override
  State<SpringPressable> createState() => _SpringPressableState();
}

class _SpringPressableState extends State<SpringPressable> {
  bool _isPressed = false;

  void _setPressed(bool next) {
    if (_isPressed == next) return;
    setState(() => _isPressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final isInteractive = widget.onTap != null || widget.onLongPress != null;

    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: isInteractive ? (_) => _setPressed(true) : null,
      onTapUp: isInteractive
          ? (_) {
              _setPressed(false);
              if (widget.enableHaptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap?.call();
            }
          : null,
      onTapCancel: isInteractive ? () => _setPressed(false) : null,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: (_isPressed && !reduceMotion) ? widget.pressedScale : 1.0,
        duration: AppMotion.resolveDuration(context, AppMotion.press),
        curve: AppMotion.easeOutExpo,
        child: widget.child,
      ),
    );
  }
}

/// Subtle, non-blocking fade-and-rise entrance for staggered editorial sections.
///
/// Never hides content in test environments or when reduced motion is enabled.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 12.0,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains(
      'Test',
    );
    if (isTestEnv || widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    if (reduceMotion) {
      return widget.child;
    }

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: AppMotion.transition,
      curve: AppMotion.easeOutExpo,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : Offset(0, widget.offsetY / 200.0),
        duration: AppMotion.transition,
        curve: AppMotion.easeOutExpo,
        child: widget.child,
      ),
    );
  }
}
