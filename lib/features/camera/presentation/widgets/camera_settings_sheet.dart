import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';

/// Matte obsidian bottom sheet for secondary camera composition tools.
class CameraSettingsSheet extends StatelessWidget {
  const CameraSettingsSheet({
    super.key,
    required this.isGridEnabled,
    required this.isLevelerEnabled,
    required this.isFlippedHorizontally,
    required this.hasReference,
    required this.onToggleGrid,
    required this.onToggleLeveler,
    required this.onToggleFlip,
    required this.onResetOverlay,
  });

  final bool isGridEnabled;
  final bool isLevelerEnabled;
  final bool isFlippedHorizontally;
  final bool hasReference;
  final VoidCallback onToggleGrid;
  final VoidCallback onToggleLeveler;
  final VoidCallback onToggleFlip;
  final VoidCallback onResetOverlay;

  static Future<void> show(
    BuildContext context, {
    required bool isGridEnabled,
    required bool isLevelerEnabled,
    required bool isFlippedHorizontally,
    required bool hasReference,
    required VoidCallback onToggleGrid,
    required VoidCallback onToggleLeveler,
    required VoidCallback onToggleFlip,
    required VoidCallback onResetOverlay,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CameraSettingsSheet(
        isGridEnabled: isGridEnabled,
        isLevelerEnabled: isLevelerEnabled,
        isFlippedHorizontally: isFlippedHorizontally,
        hasReference: hasReference,
        onToggleGrid: onToggleGrid,
        onToggleLeveler: onToggleLeveler,
        onToggleFlip: onToggleFlip,
        onResetOverlay: onResetOverlay,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cameraSurface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusLarge),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space20,
            vertical: AppTheme.space16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cameraDivider,
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              const Text(
                'Camera & Guide Tools',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppTheme.space12),

              SwitchListTile(
                secondary: const Icon(
                  Icons.grid_3x3_rounded,
                  color: AppColors.coralVibrant,
                ),
                title: const Text(
                  'Rule of Thirds Grid',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Assist photo framing geometry',
                  style: TextStyle(color: Colors.white60),
                ),
                value: isGridEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.coralVibrant,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  onToggleGrid();
                },
              ),

              SwitchListTile(
                secondary: const Icon(
                  Icons.straighten_rounded,
                  color: AppColors.studioMint,
                ),
                title: const Text(
                  'Horizon Leveler',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Live tilt and horizon indicator',
                  style: TextStyle(color: Colors.white60),
                ),
                value: isLevelerEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.studioMint,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  onToggleLeveler();
                },
              ),

              if (hasReference) ...[
                const Divider(color: AppColors.cameraDivider, height: 16),

                ListTile(
                  leading: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.coralVibrant,
                  ),
                  title: const Text(
                    'Mirror Guide Horizontally',
                    style: TextStyle(color: Colors.white),
                  ),
                  trailing: Text(
                    isFlippedHorizontally ? 'Flipped' : 'Normal',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onToggleFlip();
                  },
                ),

                ListTile(
                  leading: const Icon(
                    Icons.restart_alt_rounded,
                    color: AppColors.sunbeam,
                  ),
                  title: const Text(
                    'Reset Size & Center Position',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onResetOverlay();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
