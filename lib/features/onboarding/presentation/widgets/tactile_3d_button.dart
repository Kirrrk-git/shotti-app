import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

enum TactileButtonTone { primary, secondary, success }

/// Duolingo-inspired chunky 3D button with a solid darker bottom lip that
/// depresses physically under touch and triggers crisp haptic confirmation.
class Tactile3DButton extends StatefulWidget {
  const Tactile3DButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = TactileButtonTone.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.fullWidth = true,
    this.lipHeight = 4.5,
    this.height = 52.0,
    this.borderRadius = 18.0,
  });

  final String label;
  final VoidCallback? onPressed;
  final TactileButtonTone tone;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool fullWidth;
  final double lipHeight;
  final double height;
  final double borderRadius;

  @override
  State<Tactile3DButton> createState() => _Tactile3DButtonState();
}

class _Tactile3DButtonState extends State<Tactile3DButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  _ButtonPalette _palette() {
    if (!_enabled) {
      return const _ButtonPalette(
        face: AppColors.surfaceSoft,
        lip: AppColors.divider,
        border: AppColors.divider,
        foreground: AppColors.textMuted,
      );
    }
    return switch (widget.tone) {
      TactileButtonTone.primary => const _ButtonPalette(
        face: AppColors.primary,
        lip: AppColors.primaryPressed,
        border: AppColors.primaryPressed,
        foreground: Colors.white,
        highlightColor: Color(0x2EFFFFFF),
      ),
      TactileButtonTone.secondary => const _ButtonPalette(
        face: AppColors.surface,
        lip: Color(0xFFDFC8BF),
        border: AppColors.divider,
        foreground: AppColors.textPrimary,
      ),
      TactileButtonTone.success => const _ButtonPalette(
        face: AppColors.success,
        lip: Color(0xFF0A574F),
        border: Color(0xFF0A574F),
        foreground: Colors.white,
        highlightColor: Color(0x28FFFFFF),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final _ButtonPalette colors = _palette();
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final double activeLip = _enabled ? widget.lipHeight : 2.0;
    final double pressDepth = (_pressed && _enabled && !reduceMotion)
        ? (activeLip - 1.0).clamp(0.0, activeLip)
        : 0.0;

    final Widget faceContent = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.height,
        minWidth: widget.fullWidth ? double.infinity : 0.0,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.leadingIcon != null) ...[
              Icon(widget.leadingIcon, size: 20, color: colors.foreground),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (widget.trailingIcon != null) ...[
              const SizedBox(width: 8),
              Icon(widget.trailingIcon, size: 20, color: colors.foreground),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: _enabled
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onPressed?.call();
                }
              : null,
          child: Padding(
            padding: EdgeInsets.only(bottom: activeLip),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Solid bottom tactile lip.
                Positioned.fill(
                  top: activeLip,
                  bottom: -activeLip,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.lip,
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                    ),
                  ),
                ),
                // Depressible button face.
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 90),
                  curve: AppMotion.easeOutExpo,
                  transform: Matrix4.translationValues(0, pressDepth, 0),
                  decoration: BoxDecoration(
                    color: colors.face,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    border: Border.all(color: colors.border, width: 1.5),
                  ),
                  child: Stack(
                    children: [
                      if (colors.highlightColor != null)
                        Positioned(
                          top: 3,
                          left: 14,
                          right: 14,
                          height: 4,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.highlightColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      faceContent,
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

class _ButtonPalette {
  const _ButtonPalette({
    required this.face,
    required this.lip,
    required this.border,
    required this.foreground,
    this.highlightColor,
  });

  final Color face;
  final Color lip;
  final Color border;
  final Color foreground;
  final Color? highlightColor;
}

/// Interactive tactile 3D surface card with crisp solid bottom lip and active ring.
class Tactile3DChoiceCard extends StatefulWidget {
  const Tactile3DChoiceCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.borderRadius = 20.0,
    this.lipHeight = 4.0,
    this.padding = const EdgeInsets.all(14),
    this.semanticLabel,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double borderRadius;
  final double lipHeight;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  @override
  State<Tactile3DChoiceCard> createState() => _Tactile3DChoiceCardState();
}

class _Tactile3DChoiceCardState extends State<Tactile3DChoiceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final Color faceColor = widget.selected
        ? AppColors.primaryTint
        : AppColors.surface;
    final Color borderColor = widget.selected
        ? AppColors.primary
        : AppColors.divider;
    final Color lipColor = widget.selected
        ? AppColors.primaryPressed
        : const Color(0xFFE5D2CA);
    final double pressDepth = (_pressed && !reduceMotion)
        ? widget.lipHeight - 1.0
        : 0.0;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.lipHeight),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: widget.lipHeight,
                bottom: -widget.lipHeight,
                child: AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.state),
                  decoration: BoxDecoration(
                    color: lipColor,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 110),
                curve: AppMotion.easeOutExpo,
                transform: Matrix4.translationValues(0, pressDepth, 0),
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: faceColor,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: Border.all(
                    color: borderColor,
                    width: widget.selected ? 2.2 : 1.5,
                  ),
                ),
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
