import 'dart:async';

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
  static const Duration state = Duration(milliseconds: 200);

  /// Modal / layout / route transition duration.
  static const Duration transition = Duration(milliseconds: 240);

  /// Focal / onboarding moment duration.
  static const Duration focal = Duration(milliseconds: 480);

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
///
/// Pass [observeChildGestures: true] when wrapping widgets that handle their own
/// taps (`FilledButton`, `OutlinedButton`, `InkWell`) so raw pointer feedback
/// animates cleanly without stealing gestures.
class SpringPressable extends StatefulWidget {
  const SpringPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.enableHaptic = false,
    this.behavior = HitTestBehavior.opaque,
    this.observeChildGestures = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptic;
  final HitTestBehavior behavior;
  final bool observeChildGestures;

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
    final scaledChild = AnimatedScale(
      scale: (_isPressed && !reduceMotion) ? widget.pressedScale : 1.0,
      duration: AppMotion.resolveDuration(context, AppMotion.press),
      curve: AppMotion.easeOutExpo,
      child: widget.child,
    );

    final isInteractive = widget.onTap != null || widget.onLongPress != null;
    if (isInteractive) {
      return GestureDetector(
        behavior: widget.behavior,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) {
          _setPressed(false);
          if (widget.enableHaptic) {
            HapticFeedback.selectionClick();
          }
          widget.onTap?.call();
        },
        onTapCancel: () => _setPressed(false),
        onLongPress: widget.onLongPress,
        child: scaledChild,
      );
    }

    if (widget.observeChildGestures) {
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: scaledChild,
      );
    }

    return scaledChild;
  }
}

/// Subtle, non-blocking fade-and-rise entrance for staggered editorial sections.
///
/// Uses compositor-friendly opacity and pixel-exact vertical translation,
/// cancels any pending stagger timer on dispose, and shows immediately when
/// running in tests or when reduced motion is enabled.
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

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  Timer? _delayTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.transition,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOutExpo,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains(
      'Test',
    );
    final reduce = AppMotion.reduceMotion(context);
    _controller.duration = AppMotion.resolveDuration(
      context,
      AppMotion.transition,
    );

    if (isTestEnv) {
      _controller.value = 1.0;
      return;
    }

    if (reduce || widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
      return;
    }

    _delayTimer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return FadeTransition(
      opacity: _curved,
      child: AnimatedBuilder(
        animation: _curved,
        child: widget.child,
        builder: (context, child) {
          final dy = reduce ? 0.0 : widget.offsetY * (1.0 - _curved.value);
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
      ),
    );
  }
}
