import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Studio filter selector with live photo-thumbnail swatches and an optional
/// strength slider when a non-original filter is active.
class PhotoFilterStrip extends StatelessWidget {
  const PhotoFilterStrip({
    super.key,
    required this.capturedImagePath,
    required this.selectedFilter,
    required this.intensity,
    required this.onFilterSelected,
    required this.onIntensityChanged,
  });

  final String capturedImagePath;
  final PhotoFilterPreset selectedFilter;
  final double intensity;
  final ValueChanged<PhotoFilterPreset> onFilterSelected;
  final ValueChanged<double> onIntensityChanged;

  @override
  Widget build(BuildContext context) {
    final showStrength = selectedFilter != PhotoFilterPreset.original;
    final pct = (intensity * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showStrength)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.space20,
              0,
              AppTheme.space20,
              AppTheme.space4,
            ),
            child: Row(
              children: [
                const Text(
                  'Strength',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      activeTrackColor: AppColors.coralVibrant,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: Colors.white,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7.0,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 14.0,
                      ),
                    ),
                    child: Slider(
                      key: const Key('review_filter_intensity_slider'),
                      value: intensity,
                      min: 0.0,
                      max: 1.0,
                      semanticFormatterCallback: (v) =>
                          '${(v * 100).round()}% filter strength',
                      onChanged: onIntensityChanged,
                    ),
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cameraSurfaceElevated,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  ),
                  child: Text(
                    '$pct%',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
            itemCount: PhotoFilterPreset.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppTheme.space8),
            itemBuilder: (context, index) {
              final preset = PhotoFilterPreset.values[index];
              final isSelected = preset == selectedFilter;
              return _FilterSwatchTile(
                key: Key('filter_swatch_${preset.id}'),
                preset: preset,
                capturedImagePath: capturedImagePath,
                isSelected: isSelected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onFilterSelected(preset);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterSwatchTile extends StatelessWidget {
  const _FilterSwatchTile({
    super.key,
    required this.preset,
    required this.capturedImagePath,
    required this.isSelected,
    required this.onTap,
  });

  final PhotoFilterPreset preset;
  final String capturedImagePath;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final filter = preset.toColorFilter(1.0);
    final duration = AppMotion.resolveDuration(context, AppMotion.state);

    Widget thumb = capturedImagePath.isNotEmpty
        ? Image.file(
            File(capturedImagePath),
            fit: BoxFit.cover,
            cacheWidth: 160,
            errorBuilder: (_, _, _) => const _FallbackSwatchPreview(),
          )
        : const _FallbackSwatchPreview();

    if (filter != null) {
      thumb = ColorFiltered(colorFilter: filter, child: thumb);
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${preset.label} filter',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 62,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: AppMotion.easeOutExpo,
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.coralVibrant
                        : Colors.white.withValues(alpha: 0.14),
                    width: isSelected ? 2.0 : 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: thumb,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                preset.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackSwatchPreview extends StatelessWidget {
  const _FallbackSwatchPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF473B66), Color(0xFFBE4F76), Color(0xFFE09F67)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.photo_outlined, size: 18, color: Colors.white70),
      ),
    );
  }
}
