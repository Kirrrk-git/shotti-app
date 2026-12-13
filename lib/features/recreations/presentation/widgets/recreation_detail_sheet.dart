import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

enum _DetailViewMode { splitWipe, sideBySide }

/// Full-screen obsidian darkroom viewer for a saved [RecreationPair].
///
/// Supports interactive draggable `Split Wipe`, `Side by Side` comparison,
/// telemetry readout, setup restoration, diptych export, cloud backup,
/// and deletion.
class RecreationDetailSheet extends ConsumerStatefulWidget {
  const RecreationDetailSheet({super.key, required this.pair});

  final RecreationPair pair;

  static Future<void> show(BuildContext context, RecreationPair pair) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Theme(
          data: AppTheme.cameraDarkTheme,
          child: RecreationDetailSheet(pair: pair),
        ),
      ),
    );
  }

  @override
  ConsumerState<RecreationDetailSheet> createState() =>
      _RecreationDetailSheetState();
}

class _RecreationDetailSheetState extends ConsumerState<RecreationDetailSheet> {
  _DetailViewMode _viewMode = _DetailViewMode.splitWipe;
  double _splitPosition = 0.5;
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
    } catch (_) {
      if (mounted) {
        setState(() => _isUploadingToCloud = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not back up photo right now. Check your connection and try again.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleRecreateAgain() async {
    final pair = widget.pair;
    final refPath = pair.referenceImagePath;
    final isAssetRef = refPath.startsWith('assets/');

    if (!isAssetRef && !await File(refPath).exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Original reference photo is no longer available.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final restoredTransform = OverlayTransform(
      opacity: pair.overlayOpacity,
      scale: pair.overlayScale,
      normalizedOffset: Offset(pair.overlayDx, pair.overlayDy),
      isFlippedHorizontally: pair.isFlippedHorizontally,
    );

    final cameraNotifier = ref.read(cameraControllerProvider.notifier);
    if (isAssetRef) {
      final restoredReference = ReferenceImage(
        id: pair.referenceId,
        filePath: refPath,
        width: 1080,
        height: 1440,
        importedAt: pair.createdAt,
        title: pair.referenceTitle,
      );
      cameraNotifier.setReferenceImage(restoredReference);
    } else {
      final loaded = await cameraNotifier.setReferenceFromFile(
        refPath,
        id: pair.referenceId,
        title: pair.referenceTitle,
      );
      if (!loaded && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not load original reference photo.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }

    cameraNotifier.updateOverlayTransform(restoredTransform);
    if (!mounted) return;
    Navigator.of(context).pop();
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

  Widget _buildMediaImage(String path, {BoxFit fit = BoxFit.cover}) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.broken_image_outlined, color: Colors.white54),
        ),
      );
    }
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.white54),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  _DarkIconButton(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Back to Studio',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.pair.referenceTitle ?? 'Recreation Details',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.pair.isCloudBackedUp
                              ? 'Backed up to cloud'
                              : 'Saved locally on this device',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _DarkIconButton(
                    icon: Icons.share_outlined,
                    semanticLabel: 'Share recreation photo',
                    onPressed: _handleShare,
                  ),
                  const SizedBox(width: 6),
                  _DarkIconButton(
                    icon: Icons.delete_outline_rounded,
                    semanticLabel: 'Delete this recreation',
                    iconColor: AppColors.errorOnDark,
                    onPressed: _isDeleting ? null : _handleDelete,
                  ),
                ],
              ),
            ),

            // Mode switcher pills
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.obsidianElevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DarkModePill(
                      label: 'Split Wipe',
                      selected: _viewMode == _DetailViewMode.splitWipe,
                      onTap: () =>
                          setState(() => _viewMode = _DetailViewMode.splitWipe),
                    ),
                    _DarkModePill(
                      label: 'Side by Side',
                      selected: _viewMode == _DetailViewMode.sideBySide,
                      onTap: () => setState(
                        () => _viewMode = _DetailViewMode.sideBySide,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Interactive photographic stage
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _viewMode == _DetailViewMode.splitWipe
                    ? _buildSplitWipeStage()
                    : _buildSideBySideStage(),
              ),
            ),

            // Telemetry + Notes
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final stat in [
                        'Opacity ${(widget.pair.overlayOpacity * 100).round()}%',
                        'Scale ${widget.pair.overlayScale.toStringAsFixed(1)}x',
                        widget.pair.isFlippedHorizontally
                            ? 'Mirrored'
                            : 'Standard',
                      ])
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.obsidianElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Text(
                            stat,
                            style: AppTypography.monoTelemetry(
                              color: Colors.white.withValues(alpha: 0.82),
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (widget.pair.notes != null &&
                      widget.pair.notes!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.pair.notes!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom darkroom action bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SpringPressable(
                    pressedScale: 0.97,
                    onTap: _handleRecreateAgain,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 50),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_rounded,
                            size: 19,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Shoot Again',
                            style: TextStyle(
                              color: AppColors.obsidian,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _DarkActionPill(
                          icon: Icons.dashboard_customize_outlined,
                          label: 'Export Diptych',
                          isLoading: _isExporting,
                          onTap: _handleExportComparison,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: widget.pair.isCloudBackedUp
                            ? _DarkActionPill(
                                icon: Icons.cloud_done_rounded,
                                label: 'Copy Cloud Link',
                                iconColor: AppColors.studioMint,
                                onTap: () {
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
                              )
                            : _DarkActionPill(
                                icon: Icons.cloud_upload_outlined,
                                label: 'Cloud Backup',
                                isLoading: _isUploadingToCloud,
                                onTap: _handleCloudBackup,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitWipeStage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final splitX = (width * _splitPosition).clamp(24.0, width - 24.0);

          return Semantics(
            slider: true,
            label: 'Before and after split wipe position',
            value: '${(_splitPosition * 100).round()}%',
            onIncrease: () => setState(() {
              _splitPosition = (_splitPosition + 0.1).clamp(0.08, 0.92);
            }),
            onDecrease: () => setState(() {
              _splitPosition = (_splitPosition - 0.1).clamp(0.08, 0.92);
            }),
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _splitPosition = (details.localPosition.dx / width).clamp(
                    0.08,
                    0.92,
                  );
                });
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildMediaImage(widget.pair.recreationImagePath),
                  ClipRect(
                    clipper: _WidthSplitClipper(_splitPosition),
                    child: _buildMediaImage(widget.pair.referenceImagePath),
                  ),
                  Positioned(
                    left: splitX - 1,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 2, color: Colors.white),
                  ),
                  Positioned(
                    left: splitX - 18,
                    top: constraints.maxHeight / 2 - 18,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.compare_arrows_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const Positioned(left: 12, top: 12, child: _TagPill('REF')),
                  const Positioned(right: 12, top: 12, child: _TagPill('SHOT')),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSideBySideStage() {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildMediaImage(
                  widget.pair.referenceImagePath,
                  fit: BoxFit.cover,
                ),
                const Positioned(left: 10, top: 10, child: _TagPill('REF')),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildMediaImage(
                  widget.pair.recreationImagePath,
                  fit: BoxFit.cover,
                ),
                const Positioned(left: 10, top: 10, child: _TagPill('SHOT')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WidthSplitClipper extends CustomClipper<Rect> {
  const _WidthSplitClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_WidthSplitClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

class _TagPill extends StatelessWidget {
  const _TagPill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _DarkIconButton extends StatelessWidget {
  const _DarkIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.obsidianElevated,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppTheme.minTouchTarget,
            height: AppTheme.minTouchTarget,
            child: Icon(icon, color: iconColor, size: 21),
          ),
        ),
      ),
    );
  }
}

class _DarkModePill extends StatelessWidget {
  const _DarkModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.obsidian : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkActionPill extends StatelessWidget {
  const _DarkActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLoading;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.97,
      onTap: isLoading ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.obsidianElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17, color: iconColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
