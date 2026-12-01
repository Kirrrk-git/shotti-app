import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Camera viewfinder overlay presentation modes:
/// - [ghost]: Translucent photographic overlay (`left`)
/// - [normal]: Pure camera without guide overlay (`center` default)
/// - [outline]: Contour edge silhouette overlay (`right`)
enum CameraViewMode {
  ghost(slot: 0, label: 'Ghost'),
  normal(slot: 1, label: 'Normal'),
  outline(slot: 2, label: 'Outline');

  const CameraViewMode({required this.slot, required this.label});

  final int slot;
  final String label;
}

/// Compact, edge-faded whisper mode rail (`Ghost` · `Normal` · `Outline`) anchored
/// cleanly right above the shutter without intervening on the viewfinder.
///
/// Supports both horizontal drag and tap, gently dimming to an unobtrusive whisper
/// when resting idle in `Normal` mode and lighting up on interaction or guide mode.
class CameraModeBar extends StatefulWidget {
  const CameraModeBar({
    super.key,
    required this.activeMode,
    required this.onModeChanged,
  });

  final CameraViewMode activeMode;
  final ValueChanged<CameraViewMode> onModeChanged;

  @override
  State<CameraModeBar> createState() => _CameraModeBarState();
}

class _CameraModeBarState extends State<CameraModeBar> {
  static const double _slotWidth = 80.0;
  static const double _barWidth = _slotWidth * 3;

  late double _dragOffsetPx;
  bool _isDragging = false;
  bool _isEmphasized = true;
  Timer? _fadeTimer;

  double _targetOffset(CameraViewMode mode) => (1 - mode.slot) * _slotWidth;

  @override
  void initState() {
    super.initState();
    _dragOffsetPx = _targetOffset(widget.activeMode);
    _scheduleIdleDim();
  }

  @override
  void didUpdateWidget(covariant CameraModeBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && oldWidget.activeMode != widget.activeMode) {
      _dragOffsetPx = _targetOffset(widget.activeMode);
      _pulseEmphasis();
    }
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    super.dispose();
  }

  void _pulseEmphasis() {
    if (!mounted) return;
    setState(() => _isEmphasized = true);
    _scheduleIdleDim();
  }

  void _scheduleIdleDim() {
    _fadeTimer?.cancel();
    if (widget.activeMode != CameraViewMode.normal) return;
    _fadeTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted &&
          !_isDragging &&
          widget.activeMode == CameraViewMode.normal) {
        setState(() => _isEmphasized = false);
      }
    });
  }

  void _selectMode(CameraViewMode mode) {
    _pulseEmphasis();
    if (mode == widget.activeMode) return;
    HapticFeedback.selectionClick();
    widget.onModeChanged(mode);
  }

  void _onDragStart(DragStartDetails details) {
    _fadeTimer?.cancel();
    setState(() {
      _isDragging = true;
      _isEmphasized = true;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffsetPx = (_dragOffsetPx + details.delta.dx).clamp(
        -_slotWidth,
        _slotWidth,
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    final projectedSlot = (1 - (_dragOffsetPx + velocity * 0.08) / _slotWidth)
        .round()
        .clamp(0, 2);
    final nextMode = CameraViewMode.values.firstWhere(
      (m) => m.slot == projectedSlot,
    );
    setState(() {
      _isDragging = false;
      _dragOffsetPx = _targetOffset(nextMode);
    });
    _scheduleIdleDim();
    if (nextMode != widget.activeMode) {
      HapticFeedback.selectionClick();
      widget.onModeChanged(nextMode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final targetOffset = _targetOffset(widget.activeMode);
    final accent = widget.activeMode == CameraViewMode.normal
        ? AppColors.studioMint
        : AppColors.lavender400;
    final overallOpacity =
        (_isDragging ||
            _isEmphasized ||
            widget.activeMode != CameraViewMode.normal)
        ? 1.0
        : 0.78;

    return GestureDetector(
      key: const Key('camera_mode_bar'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () {
        setState(() => _isDragging = false);
        _scheduleIdleDim();
      },
      child: AnimatedOpacity(
        opacity: overallOpacity,
        duration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 320),
        ),
        child: SizedBox(
          width: _barWidth,
          height: 38,
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0.0, 0.08, 0.92, 1.0],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                end: _isDragging ? _dragOffsetPx : targetOffset,
              ),
              duration: (_isDragging || reduceMotion)
                  ? Duration.zero
                  : AppMotion.resolveDuration(context, AppMotion.transition),
              curve: AppMotion.easeOutExpo,
              builder: (context, offsetPx, _) {
                return ClipRect(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.translate(
                        offset: Offset(offsetPx, -3.5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: CameraViewMode.values.map((mode) {
                            final isSelected = mode == widget.activeMode;
                            return SizedBox(
                              width: _slotWidth,
                              height: 32,
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: '${mode.label} camera mode',
                                child: GestureDetector(
                                  key: Key('camera_mode_${mode.name}'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _selectMode(mode),
                                  child: Center(
                                    child: Text(
                                      mode.label,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white.withValues(
                                                alpha: 0.68,
                                              ),
                                        fontSize: isSelected ? 14.5 : 13.0,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.25,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.black87,
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        child: AnimatedContainer(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.state,
                          ),
                          width: 20,
                          height: 3.0,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
