import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Monochrome editorial film-strip tone selector with portrait swatches and a
/// borderless strength scrubber when a non-original filter is active.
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
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      selectedFilter.label.toUpperCase(),
                      style: AppTypography.monoTelemetry(
                        color: Colors.white60,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: AppTypography.monoTelemetry(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2.5,
                      activeTrackColor: AppColors.darkroomPorcelain,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.22),
                      thumbColor: Colors.white,
                      overlayColor: Colors.white.withValues(alpha: 0.14),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6.5,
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
              ],
            ),
          ),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.fromLTRB(
              AppTheme.space16,
              8,
              AppTheme.space16,
              4,
            ),
            itemCount: PhotoFilterPreset.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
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
    final bool reduceMotion = AppMotion.reduceMotion(context);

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
          width: 60,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: (isSelected && !reduceMotion) ? 1.04 : 1.0,
                duration: duration,
                curve: AppMotion.easeOutExpo,
                child: AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.74,
                  duration: duration,
                  child: AnimatedContainer(
                    duration: duration,
                    curve: AppMotion.easeOutExpo,
                    width: 52,
                    height: 60,
                    padding: EdgeInsets.all(isSelected ? 2.5 : 0.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: isSelected
                          ? Border.all(
                              color: AppColors.darkroomPorcelain,
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        isSelected ? 9.5 : 12,
                      ),
                      child: thumb,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  preset.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : Colors.white60,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.0,
                duration: duration,
                child: Container(
                  width: 3.5,
                  height: 3.5,
                  decoration: const BoxDecoration(
                    color: AppColors.darkroomPorcelain,
                    shape: BoxShape.circle,
                  ),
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
          colors: [Color(0xFF2C2C32), Color(0xFF18181D)],
        ),
      ),
      child: const Center(
        child: CameraSoftIcon(
          type: CameraSoftIconType.gallery,
          size: 18,
          color: Colors.white60,
        ),
      ),
    );
  }
}
