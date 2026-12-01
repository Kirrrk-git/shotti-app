import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Clean, plain camera shutter button with duplicate-tap lock and inline
/// self-timer countdown display — no extra decorative icons inside the orb.
class ShutterButton extends StatefulWidget {
  const ShutterButton({
    super.key,
    required this.onPressed,
    required this.isCapturing,
    required this.isEnabled,
    this.countdownRemaining,
    this.hasActiveGuide = false,
  });

  final VoidCallback? onPressed;
  final bool isCapturing;
  final bool isEnabled;
  final int? countdownRemaining;
  final bool hasActiveGuide;

  @override
  State<ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<ShutterButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final canTap =
        widget.isEnabled && !widget.isCapturing && widget.onPressed != null;
    final isCountingDown = widget.countdownRemaining != null;
    final reduceMotion = AppMotion.reduceMotion(context);

    final ringColor = isCountingDown
        ? AppColors.coralVibrant
        : !canTap
        ? Colors.white38
        : widget.hasActiveGuide
        ? AppColors.lavender400
        : AppColors.studioMint;

    return Semantics(
      button: true,
      enabled: canTap,
      label: isCountingDown ? 'Cancel timer countdown' : 'Capture photo',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: canTap ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: canTap
            ? (_) {
                setState(() => _isPressed = false);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: canTap ? () => setState(() => _isPressed = false) : null,
        child: AnimatedScale(
          scale: (_isPressed && !reduceMotion) ? 0.91 : 1.0,
          duration: AppMotion.resolveDuration(context, AppMotion.press),
          curve: AppMotion.easeOutExpo,
          child: Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(4.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor, width: 3.2),
              boxShadow: canTap && !isCountingDown
                  ? [
                      BoxShadow(
                        color: ringColor.withValues(alpha: 0.24),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.press),
              decoration: BoxDecoration(
                color: isCountingDown
                    ? AppColors.coralVibrant
                    : (canTap ? Colors.white : Colors.white24),
                shape: BoxShape.circle,
              ),
              child: widget.isCapturing
                  ? const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                    )
                  : isCountingDown
                  ? Center(
                      child: Text(
                        '${widget.countdownRemaining}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
