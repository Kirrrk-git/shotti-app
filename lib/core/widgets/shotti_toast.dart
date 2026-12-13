import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

enum ShottiToastType { success, info, warning, error }

/// Floating top pill notification system with semantic color-coded icon badges,
/// optional compact action button, swipe-up dismissal, and spring entrance.
abstract final class ShottiToast {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required String message,
    ShottiToastType type = ShottiToastType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();

    final Duration effectiveDuration =
        duration ?? Duration(milliseconds: actionLabel != null ? 3600 : 2600);
    final bool reduceMotion = AppMotion.reduceMotion(context);

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayCtx) => _ShottiToastOverlay(
        message: message,
        type: type,
        actionLabel: actionLabel,
        reduceMotion: reduceMotion,
        duration: effectiveDuration,
        onAction: onAction,
        onDismissed: () {
          if (_activeEntry == entry) {
            _activeEntry?.remove();
            _activeEntry = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _ShottiToastOverlay extends StatefulWidget {
  const _ShottiToastOverlay({
    required this.message,
    required this.type,
    required this.reduceMotion,
    required this.duration,
    required this.onDismissed,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final ShottiToastType type;
  final bool reduceMotion;
  final Duration duration;
  final VoidCallback onDismissed;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_ShottiToastOverlay> createState() => _ShottiToastOverlayState();
}

class _ShottiToastOverlayState extends State<_ShottiToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  Timer? _autoTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 260),
      reverseDuration: widget.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _opacity = curved;
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(curved);

    _controller.forward();
    _autoTimer = Timer(widget.duration, _close);
  }

  Future<void> _close() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _autoTimer?.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top + 10;

    final (
      Color badgeBg,
      Color iconColor,
      IconData icon,
    ) = switch (widget.type) {
      ShottiToastType.success => (
        const Color(0xFFE7F7EE),
        const Color(0xFF16A34A),
        Icons.check_rounded,
      ),
      ShottiToastType.info => (
        const Color(0xFFE9EAEE),
        AppColors.obsidian,
        Icons.info_outline_rounded,
      ),
      ShottiToastType.warning => (
        const Color(0xFFFEF3C7),
        const Color(0xFFD97706),
        Icons.warning_amber_rounded,
      ),
      ShottiToastType.error => (
        const Color(0xFFFEE2E2),
        const Color(0xFFDC2626),
        Icons.error_outline_rounded,
      ),
    };

    return Positioned(
      top: topPad,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GestureDetector(
              onVerticalDragUpdate: (details) {
                if (details.delta.dy < -4) _close();
              },
              child: FadeTransition(
                opacity: _opacity,
                child: SlideTransition(
                  position: _slide,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        10,
                        9,
                        widget.actionLabel != null ? 8 : 14,
                        9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1E171216),
                            blurRadius: 22,
                            offset: Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Color(0x0A171216),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: badgeBg,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(icon, size: 16, color: iconColor),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (widget.actionLabel != null &&
                              widget.onAction != null) ...[
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onAction?.call();
                                _close();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.actionLabel!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
