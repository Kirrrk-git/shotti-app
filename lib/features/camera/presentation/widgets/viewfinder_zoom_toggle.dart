import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Compact viewfinder-centered zoom toggle (`1x` / `2x`).
///
/// Displays preset buttons when resting on a preset (`1x`, `2x`, or ultra-wide `< 0.75x`),
/// and replaces the preset row with a single clean live zoom readout (e.g. `1.4x`) while
/// actively zooming or resting at an intermediate zoom level.
class ViewfinderZoomToggle extends StatefulWidget {
  const ViewfinderZoomToggle({
    super.key,
    required this.zoomLevel,
    required this.minZoom,
    required this.maxZoom,
    required this.onZoomChanged,
    this.zoomListenable,
    this.onPresetSelected,
    this.onZoomInteractionEnd,
    this.isActivelyZooming = false,
  });

  final double zoomLevel;
  final ValueListenable<double>? zoomListenable;
  final double minZoom;
  final double maxZoom;
  final ValueChanged<double> onZoomChanged;
  final ValueChanged<double>? onPresetSelected;
  final VoidCallback? onZoomInteractionEnd;
  final bool isActivelyZooming;

  @override
  State<ViewfinderZoomToggle> createState() => _ViewfinderZoomToggleState();
}

class _ViewfinderZoomToggleState extends State<ViewfinderZoomToggle> {
  bool _isHorizontalDragging = false;

  double get _currentZoom => widget.zoomListenable?.value ?? widget.zoomLevel;

  List<double> _buildPresets() {
    final presets = <double>[];
    if (widget.minZoom <= 0.75) {
      presets.add(double.parse(widget.minZoom.toStringAsFixed(1)));
    }
    presets.add(1.0);
    if (widget.maxZoom >= 1.95) {
      presets.add(2.0);
    }
    return presets;
  }

  int _matchedPresetIndex(List<double> presets, double zoom) {
    for (int i = 0; i < presets.length; i++) {
      if ((zoom - presets[i]).abs() <= 0.05) {
        return i;
      }
    }
    return -1;
  }

  String _numericPart(double zoom) {
    final roundedOneDecimal = (zoom * 10).round() / 10.0;
    if ((roundedOneDecimal - roundedOneDecimal.roundToDouble()).abs() < 0.05) {
      return '${roundedOneDecimal.round()}';
    }
    return roundedOneDecimal.toStringAsFixed(1);
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    setState(() => _isHorizontalDragging = true);
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    final factor = (1.0 + (details.delta.dx / 130.0)).clamp(0.5, 1.5);
    final next = (_currentZoom * factor)
        .clamp(widget.minZoom, widget.maxZoom)
        .toDouble();
    widget.onZoomChanged(next);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    setState(() => _isHorizontalDragging = false);
    widget.onZoomInteractionEnd?.call();
  }

  void _selectPreset(double preset) {
    HapticFeedback.selectionClick();
    final target = preset.clamp(widget.minZoom, widget.maxZoom).toDouble();
    final handler = widget.onPresetSelected ?? widget.onZoomChanged;
    handler(target);
  }

  @override
  Widget build(BuildContext context) {
    final presets = _buildPresets();
    if (presets.isEmpty) return const SizedBox.shrink();

    final animDuration = AppMotion.resolveDuration(context, AppMotion.state);
    final pillInnerWidth = presets.length * 36.0;

    Widget buildPill(double zoom) {
      final matchedPresetIdx = _matchedPresetIndex(presets, zoom);
      final showLiveSingleReadout =
          widget.isActivelyZooming ||
          _isHorizontalDragging ||
          matchedPresetIdx == -1;

      return Container(
        width: pillInnerWidth + 8.0,
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: showLiveSingleReadout
            ? _buildSingleZoomReadout(zoom, pillInnerWidth, animDuration)
            : _buildPresetRow(presets, matchedPresetIdx, animDuration),
      );
    }

    return GestureDetector(
      key: const Key('camera_zoom_toggle'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onHorizontalDragStart,
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: () {
        setState(() => _isHorizontalDragging = false);
        widget.onZoomInteractionEnd?.call();
      },
      child: widget.zoomListenable != null
          ? ValueListenableBuilder<double>(
              valueListenable: widget.zoomListenable!,
              builder: (_, zoom, _) => buildPill(zoom),
            )
          : buildPill(widget.zoomLevel),
    );
  }

  Widget _buildSingleZoomReadout(
    double zoom,
    double width,
    Duration animDuration,
  ) {
    final valueText = _numericPart(zoom);
    return Semantics(
      button: true,
      selected: true,
      label: 'Current zoom ${valueText}x, tap to reset to 1x',
      child: GestureDetector(
        key: const Key('camera_zoom_live_readout'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectPreset(1.0),
        child: AnimatedContainer(
          duration: animDuration,
          curve: AppMotion.easeOutExpo,
          width: width,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(999),
          ),
          child: _ZoomLabel(numberText: valueText, isSelected: true),
        ),
      ),
    );
  }

  Widget _buildPresetRow(
    List<double> presets,
    int matchedPresetIdx,
    Duration animDuration,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(presets.length, (i) {
        final preset = presets[i];
        final isSelected = i == matchedPresetIdx;
        final valueText = _numericPart(preset);

        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Zoom ${valueText}x',
          child: GestureDetector(
            key: Key('camera_zoom_preset_${preset.toStringAsFixed(1)}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectPreset(preset),
            child: AnimatedContainer(
              duration: animDuration,
              curve: AppMotion.easeOutExpo,
              width: 36,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: _ZoomLabel(numberText: valueText, isSelected: isSelected),
            ),
          ),
        );
      }),
    );
  }
}

/// Optically balanced zoom typography (`1x`, `2x`, `1.4x`) without tabular `'1'` gap.
class _ZoomLabel extends StatelessWidget {
  const _ZoomLabel({required this.numberText, required this.isSelected});

  final String numberText;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? AppColors.sunbeam
        : Colors.white.withValues(alpha: 0.86);
    const shadows = [Shadow(color: Colors.black54, blurRadius: 4)];

    return RichText(
      maxLines: 1,
      softWrap: false,
      text: TextSpan(
        children: [
          TextSpan(
            text: numberText,
            style: TextStyle(
              color: color,
              fontSize: isSelected ? 13.0 : 12.0,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: -0.4,
              height: 1.0,
              shadows: shadows,
            ),
          ),
          TextSpan(
            text: 'x',
            style: TextStyle(
              color: color.withValues(alpha: isSelected ? 0.92 : 0.76),
              fontSize: isSelected ? 10.0 : 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              height: 1.0,
              shadows: shadows,
            ),
          ),
        ],
      ),
    );
  }
}
