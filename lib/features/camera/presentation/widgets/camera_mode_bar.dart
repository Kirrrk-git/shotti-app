import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Camera viewfinder overlay presentation modes:
/// - [ghost]: Translucent photographic overlay
/// - [outline]: Contour edge silhouette overlay
/// - [split]: Live 50/50 split reference-vs-camera viewfinder
/// - [off]: Pure camera without guide overlay
enum CameraViewMode {
  ghost(slot: 0, label: 'Ghost'),
  outline(slot: 1, label: 'Outline'),
  split(slot: 2, label: 'Split'),
  off(slot: 3, label: 'Off');

  const CameraViewMode({required this.slot, required this.label});

  final int slot;
  final String label;
}

/// Compact 4-segment guide mode rail (`Ghost · Outline · Split · Off`) anchored
/// above the shutter deck. Supports direct tap and horizontal swipe stepping.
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
  double _dragDeltaX = 0.0;

  void _selectMode(CameraViewMode mode) {
    if (mode == widget.activeMode) return;
    HapticFeedback.selectionClick();
    widget.onModeChanged(mode);
  }

  void _onDragStart(DragStartDetails details) {
    _dragDeltaX = 0.0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDeltaX += details.delta.dx;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    int step = 0;
    if (_dragDeltaX <= -20 || velocity < -200) {
      step = 1;
    } else if (_dragDeltaX >= 20 || velocity > 200) {
      step = -1;
    }
    _dragDeltaX = 0.0;
    if (step == 0) return;

    final nextSlot = (widget.activeMode.slot + step).clamp(
      0,
      CameraViewMode.values.length - 1,
    );
    final nextMode = CameraViewMode.values[nextSlot];
    _selectMode(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.state);
    final accent = widget.activeMode == CameraViewMode.off
        ? AppColors.studioMint
        : AppColors.clayHighlight;

    return GestureDetector(
      key: const Key('camera_mode_bar'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () => _dragDeltaX = 0.0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 312, minHeight: 44),
        child: Center(
          child: Container(
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.cameraSurfaceOverlay,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 0.8,
              ),
            ),
            child: Row(
              children: CameraViewMode.values.map((mode) {
                final isSelected = mode == widget.activeMode;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: '${mode.label} guide mode',
                    child: GestureDetector(
                      key: Key('camera_mode_${mode.name}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectMode(mode),
                      child: AnimatedContainer(
                        duration: duration,
                        curve: AppMotion.easeOutExpo,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.cameraSurfaceElevated
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          border: isSelected
                              ? Border.all(
                                  color: accent.withValues(alpha: 0.72),
                                  width: 1.0,
                                )
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            mode.label,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.74),
                              fontSize: 12.0,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              letterSpacing: 0.15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
