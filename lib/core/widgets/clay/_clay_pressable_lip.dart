import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Internal shared depressible 3D clay-lip wrapper for clay buttons.
class ClayPressableLip extends StatefulWidget {
  const ClayPressableLip({
    super.key,
    required this.onPressed,
    required this.semanticLabel,
    required this.borderRadius,
    required this.lipColor,
    required this.borderColor,
    required this.child,
    this.lipHeight = 3.5,
    this.borderWidth = 1.2,
    this.faceColor,
    this.faceGradient,
    this.topSheenColor,
    this.constraints,
    this.semanticToggled,
  }) : assert(
         faceColor != null || faceGradient != null,
         'Either faceColor or faceGradient must be provided.',
       );

  final VoidCallback? onPressed;
  final String semanticLabel;
  final double borderRadius;
  final double lipHeight;
  final Color lipColor;
  final Color borderColor;
  final double borderWidth;
  final Color? faceColor;
  final Gradient? faceGradient;
  final Color? topSheenColor;
  final BoxConstraints? constraints;
  final bool? semanticToggled;
  final Widget child;

  @override
  State<ClayPressableLip> createState() => _ClayPressableLipState();
}

class _ClayPressableLipState extends State<ClayPressableLip> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void didUpdateWidget(covariant ClayPressableLip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final double lipHeight = widget.lipHeight;
    final double pressDepth = (_pressed && _enabled && !reduceMotion)
        ? (lipHeight - 0.5).clamp(0.0, lipHeight)
        : 0.0;
    final BorderRadius radius = BorderRadius.circular(widget.borderRadius);

    return Semantics(
      button: true,
      enabled: _enabled,
      toggled: widget.semanticToggled,
      label: widget.semanticLabel,
      onTap: _enabled ? _handleTap : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: _enabled ? _handleTap : null,
          child: Padding(
            padding: EdgeInsets.only(bottom: lipHeight),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  top: lipHeight,
                  bottom: -lipHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.lipColor,
                      borderRadius: radius,
                      boxShadow: _enabled
                          ? const [
                              BoxShadow(
                                color: AppColors.clayWarmShadow,
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.press),
                  curve: AppMotion.easeOutExpo,
                  constraints: widget.constraints,
                  transform: Matrix4.translationValues(0, pressDepth, 0),
                  decoration: BoxDecoration(
                    color: widget.faceGradient == null
                        ? widget.faceColor
                        : null,
                    gradient: widget.faceGradient,
                    borderRadius: radius,
                    border: Border.all(
                      color: widget.borderColor,
                      width: widget.borderWidth,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      if (widget.topSheenColor != null)
                        Positioned(
                          top: 2.0,
                          left: 0,
                          right: 0,
                          height: 2.0,
                          child: IgnorePointer(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                widthFactor: 0.72,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: widget.topSheenColor,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      widget.child,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
