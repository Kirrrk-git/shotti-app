import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';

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

/// Segment descriptor for [LiquidRubberSwitcher].
class LiquidSegmentItem<T> {
  const LiquidSegmentItem({
    required this.value,
    required this.label,
    this.badgeCount,
    this.showDot = false,
    this.key,
    this.semanticLabel,
  });

  final T value;
  final String label;
  final int? badgeCount;
  final bool showDot;
  final Key? key;
  final String? semanticLabel;
}

/// Tactile liquid-glass segmented switcher inspired by `21st.dev` Liquid Glass
/// and `reactbits.dev` RubberSegment physics.
///
/// Slides a crisp floating capsule across evenly divided segments using
/// [AppMotion.easeOutExpo], collapses the capsule cleanly when [selectedValue]
/// is `null`, supports darkroom frosted glass and light studio linen surfaces,
/// guarantees `>= 48dp` touch targets, and scales labels cleanly at `1.3x` text.
class LiquidRubberSwitcher<T> extends StatelessWidget {
  const LiquidRubberSwitcher({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.darkMode = false,
    this.height = 48.0,
    this.padding = const EdgeInsets.all(3),
  });

  final List<LiquidSegmentItem<T>> items;
  final T? selectedValue;
  final ValueChanged<T> onChanged;
  final bool darkMode;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    assert(items.isNotEmpty, 'LiquidRubberSwitcher requires at least 1 item.');
    final int selectedIndex = selectedValue == null
        ? -1
        : items.indexWhere((item) => item.value == selectedValue);
    final bool hasSelection = selectedIndex >= 0;
    final int count = items.length;
    final Duration duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 290),
    );
    const Curve glideCurve = Cubic(0.25, 0.85, 0.35, 1.0);
    final double alignmentX = count <= 1
        ? 0.0
        : -1.0 + (2.0 * (hasSelection ? selectedIndex : 0) / (count - 1));

    final Widget innerContent = Container(
      constraints: BoxConstraints(
        minHeight: height < AppTheme.minTouchTarget
            ? AppTheme.minTouchTarget
            : height,
      ),
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: darkMode ? AppColors.darkroomSheet : const Color(0xFFE9EAEE),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            duration: duration,
            curve: glideCurve,
            opacity: hasSelection ? 1.0 : 0.0,
            child: AnimatedAlign(
              duration: duration,
              curve: glideCurve,
              alignment: Alignment(alignmentX, 0.0),
              child: FractionallySizedBox(
                widthFactor: 1.0 / count,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: darkMode
                        ? AppColors.darkroomPorcelain
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: darkMode
                        ? const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : const [
                            BoxShadow(
                              color: Color(0x16171216),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: items.map((item) {
              final bool isSelected = item.value == selectedValue;
              final Color labelColor = darkMode
                  ? (isSelected
                        ? AppColors.darkroomCanvas
                        : Colors.white.withValues(alpha: 0.68))
                  : (isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary);
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.semanticLabel ?? item.label,
                  child: GestureDetector(
                    key: item.key,
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(item.value);
                    },
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppTheme.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: glideCurve,
                              style: DefaultTextStyle.of(context).style
                                  .copyWith(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    letterSpacing: -0.15,
                                    color: labelColor,
                                  ),
                              child: Text(
                                item.label,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            if (item.badgeCount != null &&
                                item.badgeCount! > 0) ...[
                              const SizedBox(width: 6),
                              AnimatedContainer(
                                duration: duration,
                                curve: glideCurve,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: darkMode
                                      ? (isSelected
                                            ? AppColors.darkroomCanvas
                                                  .withValues(alpha: 0.10)
                                            : Colors.white.withValues(
                                                alpha: 0.10,
                                              ))
                                      : (isSelected
                                            ? AppColors.obsidian.withValues(
                                                alpha: 0.08,
                                              )
                                            : AppColors.textPrimary.withValues(
                                                alpha: 0.06,
                                              )),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.badgeCount! > 99
                                      ? '99+'
                                      : '${item.badgeCount}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                    color: darkMode
                                        ? (isSelected
                                              ? AppColors.darkroomCanvas
                                              : Colors.white70)
                                        : (isSelected
                                              ? AppColors.obsidian
                                              : AppColors.textSecondary),
                                  ),
                                ),
                              ),
                            ] else if (item.showDot) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 6.5,
                                height: 6.5,
                                decoration: const BoxDecoration(
                                  color: AppColors.obsidian,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );

    if (!darkMode) {
      return innerContent;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: innerContent,
      ),
    );
  }
}
