import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

/// Modal bottom sheet presenting recreation details, comparison,
/// setup restoration, export, and deletion.
class RecreationDetailSheet extends ConsumerStatefulWidget {
  const RecreationDetailSheet({super.key, required this.pair});

  final RecreationPair pair;

  static Future<void> show(BuildContext context, RecreationPair pair) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => RecreationDetailSheet(pair: pair),
    );
  }

  @override
  ConsumerState<RecreationDetailSheet> createState() =>
      _RecreationDetailSheetState();
}

class _RecreationDetailSheetState extends ConsumerState<RecreationDetailSheet> {
  bool _isExporting = false;
  bool _isDeleting = false;
  bool _isUploadingToCloud = false;

  Future<void> _handleCloudBackup() async {
    setState(() => _isUploadingToCloud = true);

    try {
      final url = await ref
          .read(recreationsControllerProvider.notifier)
          .backupRecreationToCloud(widget.pair.id);

      if (mounted) {
        setState(() => _isUploadingToCloud = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.cloud_done_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: AppTheme.space8),
                const Expanded(
                  child: Text('Photo securely backed up to cloud.'),
                ),
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: url));
                  },
                  child: const Text(
                    'Copy link',
                    style: TextStyle(color: AppColors.sunbeam),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingToCloud = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload photo: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleRecreateAgain() async {
    Navigator.of(context).pop();

    final refFile = File(widget.pair.referenceImagePath);
    if (!refFile.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Original reference photo is no longer available.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final restoredReference = ReferenceImage(
      id: widget.pair.referenceId,
      filePath: widget.pair.referenceImagePath,
      width: 1080,
      height: 1920,
      importedAt: widget.pair.createdAt,
      title: widget.pair.referenceTitle,
    );

    final restoredTransform = OverlayTransform(
      opacity: widget.pair.overlayOpacity,
      scale: widget.pair.overlayScale,
      normalizedOffset: Offset(widget.pair.overlayDx, widget.pair.overlayDy),
      isFlippedHorizontally: widget.pair.isFlippedHorizontally,
    );

    final cameraNotifier = ref.read(cameraControllerProvider.notifier);
    cameraNotifier.setReferenceImage(restoredReference);
    cameraNotifier.updateOverlayTransform(restoredTransform);

    context.push('/capture');
  }

  Future<void> _handleShare() async {
    final mediaSaver = ref.read(mediaSaverServiceProvider);
    try {
      await mediaSaver.shareImage(widget.pair.recreationImagePath);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to open system share sheet.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleExportComparison() async {
    setState(() => _isExporting = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);

    try {
      final exportPath = await mediaSaver.createComparisonImage(
        referencePath: widget.pair.referenceImagePath,
        capturedPath: widget.pair.recreationImagePath,
      );

      if (mounted) {
        setState(() => _isExporting = false);
        await mediaSaver.shareImage(
          exportPath,
          text: 'Recreation comparison captured with Shotti',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isExporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate comparison export.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Recreation'),
        content: const Text(
          'Are you sure you want to delete this recreation pair? This removes the local record and app-saved files.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isDeleting = true);
      try {
        await ref
            .read(recreationsControllerProvider.notifier)
            .deleteRecreation(widget.pair.id);

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Recreation pair deleted.')),
          );
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isDeleting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete recreation pair.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space20,
                vertical: AppTheme.space8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.pair.referenceTitle ?? 'Recreation Details',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'Saved locally on this device',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'Close details',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.space20),
                children: [
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                      border: Border.all(color: AppColors.divider),
                    ),
                    padding: const EdgeInsets.all(AppTheme.space8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusFull,
                                  ),
                                ),
                                child: const Text(
                                  'Reference',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusMedium,
                                  ),
                                  child: Image.file(
                                    File(widget.pair.referenceImagePath),
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stack) =>
                                        const Center(
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTheme.space8),
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTint,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusFull,
                                  ),
                                ),
                                child: const Text(
                                  'Recreation',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusMedium,
                                  ),
                                  child: Image.file(
                                    File(widget.pair.recreationImagePath),
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stack) =>
                                        const Center(
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.space16),

                  Container(
                    padding: const EdgeInsets.all(AppTheme.space16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Overlay Setup Snapshot',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppTheme.space12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _SnapshotBadge(
                              label: 'Opacity',
                              value:
                                  '${(widget.pair.overlayOpacity * 100).round()}%',
                              icon: Icons.opacity_rounded,
                            ),
                            _SnapshotBadge(
                              label: 'Scale',
                              value:
                                  '${widget.pair.overlayScale.toStringAsFixed(1)}x',
                              icon: Icons.zoom_in_rounded,
                            ),
                            _SnapshotBadge(
                              label: 'Flipped',
                              value: widget.pair.isFlippedHorizontally
                                  ? 'Yes'
                                  : 'No',
                              icon: Icons.flip_rounded,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (widget.pair.notes != null &&
                      widget.pair.notes!.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.space16),
                    Text(
                      'Notes',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.pair.notes!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],

                  const SizedBox(height: AppTheme.space24),

                  AppButton(
                    label: 'Recreate again with this setup',
                    icon: Icons.camera_alt_rounded,
                    isFullWidth: true,
                    onPressed: _handleRecreateAgain,
                  ),
                  const SizedBox(height: AppTheme.space12),

                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Share photo',
                          icon: Icons.share_outlined,
                          variant: AppButtonVariant.secondary,
                          onPressed: _handleShare,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: AppButton(
                          label: 'Export pair',
                          icon: Icons.dashboard_customize_outlined,
                          variant: AppButtonVariant.secondary,
                          isLoading: _isExporting,
                          onPressed: _handleExportComparison,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space12),

                  if (widget.pair.isCloudBackedUp)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space12,
                        vertical: AppTheme.space8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successTint,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_done_rounded,
                            color: AppColors.success,
                            size: 20,
                          ),
                          const SizedBox(width: AppTheme.space8),
                          const Expanded(
                            child: Text(
                              'Backed up to cloud',
                              style: TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: widget.pair.cloudRecreationUrl!,
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Cloud link copied.'),
                                ),
                              );
                            },
                            child: const Text('Copy URL'),
                          ),
                        ],
                      ),
                    )
                  else
                    AppButton(
                      label: 'Back up photo to cloud',
                      icon: Icons.cloud_upload_outlined,
                      variant: AppButtonVariant.secondary,
                      isFullWidth: true,
                      isLoading: _isUploadingToCloud,
                      onPressed: _handleCloudBackup,
                    ),
                  const SizedBox(height: AppTheme.space12),

                  Center(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                      onPressed: _isDeleting ? null : _handleDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(
                        _isDeleting ? 'Deleting...' : 'Delete this recreation',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnapshotBadge extends StatelessWidget {
  const _SnapshotBadge({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
