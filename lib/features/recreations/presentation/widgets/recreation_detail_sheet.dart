import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/framed_reference_view.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/shotti_wordmark.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

enum _DetailViewMode { split, sideBySide, shot }

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatPairDate(DateTime dt) =>
    '${_shortMonths[dt.month - 1]} ${dt.day}, ${dt.year}';

/// Full-screen monochrome darkroom viewer for a saved [RecreationPair].
///
/// Mirrors the clean post-capture `ReviewScreen` aesthetic with `Split`, `Side`,
/// and `Shot` comparison modes, direct photo sharing, deletion, and one-tap
/// `New Take` setup restoration.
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
  _DetailViewMode _viewMode = _DetailViewMode.split;
  bool _showReferenceInShotMode = false;
  double _splitPosition = 0.5;
  bool _isDraggingSplit = false;
  bool _isSharing = false;
  bool _isDeleting = false;
  double? _recreationAspectRatio;
  double? _referenceAspectRatio;

  @override
  void initState() {
    super.initState();
    _probeAspects();
  }

  Future<void> _probeAspects() async {
    final recFuture = _probeAspectRatio(widget.pair.recreationImagePath);
    final refFuture = _probeAspectRatio(widget.pair.referenceImagePath);
    final results = await Future.wait<double?>([recFuture, refFuture]);
    if (!mounted) return;
    setState(() {
      _recreationAspectRatio = results[0];
      _referenceAspectRatio = results[1];
    });
  }

  Future<double?> _probeAspectRatio(String path) async {
    if (path.isEmpty) return null;
    ui.Codec? codec;
    ui.Image? image;
    try {
      final Uint8List bytes;
      if (path.startsWith('assets/')) {
        final data = await rootBundle.load(path);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } else {
        final file = File(path);
        if (!await file.exists()) return null;
        bytes = await file.readAsBytes();
      }
      codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      final frame = await codec.getNextFrame();
      image = frame.image;
      if (image.width > 0 && image.height > 0) {
        return image.width / image.height;
      }
    } catch (_) {
    } finally {
      image?.dispose();
      codec?.dispose();
    }
    return null;
  }

  Future<void> _handleRecreateAgain() async {
    final pair = widget.pair;
    final refPath = pair.referenceImagePath;
    final isAssetRef = refPath.startsWith('assets/');

    if (!isAssetRef && !await File(refPath).exists()) {
      if (!mounted) return;
      ShottiToast.show(
        context,
        message: 'Original reference photo is no longer available.',
        type: ShottiToastType.error,
        duration: const Duration(milliseconds: 2200),
      );
      return;
    }

    final restoredTransform = OverlayTransform(
      opacity: pair.overlayOpacity,
      scale: pair.overlayScale,
      normalizedOffset: Offset(pair.overlayDx, pair.overlayDy),
      isFlippedHorizontally: pair.isFlippedHorizontally,
      displayMode: pair.overlayDisplayMode,
    );

    final cameraNotifier = ref.read(cameraControllerProvider.notifier);
    if (isAssetRef) {
      int width = 1080;
      int height = 1440;
      ui.Codec? codec;
      ui.Image? image;
      try {
        final data = await rootBundle.load(refPath);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        codec = await ui.instantiateImageCodec(bytes);
        image = (await codec.getNextFrame()).image;
        if (image.width > 0 && image.height > 0) {
          width = image.width;
          height = image.height;
        }
      } catch (_) {
      } finally {
        image?.dispose();
        codec?.dispose();
      }

      final restoredReference = ReferenceImage(
        id: pair.referenceId,
        filePath: '',
        assetPath: refPath,
        width: width,
        height: height,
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
        ShottiToast.show(
          context,
          message: 'Could not load original reference photo.',
          type: ShottiToastType.error,
          duration: const Duration(milliseconds: 2200),
        );
        return;
      }
    }

    cameraNotifier.updateOverlayTransform(restoredTransform);
    cameraNotifier.setAspectRatio(
      pair.referenceCoverFill
          ? CameraAspectRatio.matchRef
          : CameraAspectRatio.full,
    );
    if (!mounted) return;
    dismissKeyboard();
    Navigator.of(context).pop();
    context.push('/capture');
  }

  Future<void> _handleShare() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);
    try {
      await mediaSaver.shareImage(widget.pair.recreationImagePath);
    } catch (_) {
      if (mounted) {
        ShottiToast.show(
          context,
          message: 'Failed to open share sheet.',
          type: ShottiToastType.error,
          duration: const Duration(milliseconds: 2200),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.darkroomSheet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete Recreation',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Remove this recreation pair and its local record from your Vault?',
          style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            style: TextButton.styleFrom(foregroundColor: Colors.white70),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.errorOnDark),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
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
          ShottiToast.show(
            context,
            message: 'Recreation deleted',
            type: ShottiToastType.info,
            duration: const Duration(milliseconds: 2000),
          );
          Navigator.of(context).pop();
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isDeleting = false);
          ShottiToast.show(
            context,
            message: 'Failed to delete recreation.',
            type: ShottiToastType.error,
            duration: const Duration(milliseconds: 2200),
          );
        }
      }
    }
  }

  Widget _buildMediaImage(
    String path, {
    BoxFit fit = BoxFit.cover,
    int? cacheWidth = 900,
  }) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => const ColoredBox(
          color: AppColors.darkroomSheet,
          child: Center(
            child: CameraSoftIcon(
              type: CameraSoftIconType.gallery,
              color: Colors.white38,
              size: 26,
            ),
          ),
        ),
      );
    }
    return Image.file(
      File(path),
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.darkroomSheet,
        child: Center(
          child: CameraSoftIcon(
            type: CameraSoftIconType.gallery,
            color: Colors.white38,
            size: 26,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? note = widget.pair.notes?.trim();
    final String titleText =
        widget.pair.referenceTitle?.trim().isNotEmpty == true
        ? widget.pair.referenceTitle!.trim()
        : 'Recreation';
    final String subtitleLine =
        '$titleText · ${_formatPairDate(widget.pair.createdAt)}';

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Scaffold(
        backgroundColor: AppColors.darkroomCanvas,
        body: SafeArea(
          child: Column(
            children: [
              // Bare floating darkroom header matching ReviewScreen
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Back to Vault',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: CameraSoftIcon(
                              type: CameraSoftIconType.back,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 256),
                          child: LiquidRubberSwitcher<_DetailViewMode>(
                            darkMode: true,
                            height: 40,
                            selectedValue: _viewMode,
                            onChanged: (nextMode) =>
                                setState(() => _viewMode = nextMode),
                            items: const [
                              LiquidSegmentItem(
                                value: _DetailViewMode.split,
                                label: 'Split',
                                semanticLabel: 'Split comparison view',
                              ),
                              LiquidSegmentItem(
                                value: _DetailViewMode.sideBySide,
                                label: 'Side',
                                semanticLabel: 'Side by side comparison view',
                              ),
                              LiquidSegmentItem(
                                value: _DetailViewMode.shot,
                                label: 'Shot',
                                semanticLabel: 'Shot comparison view',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Semantics(
                      button: true,
                      label: 'Share recreation photo',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: _isSharing ? null : _handleShare,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: _isSharing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const CameraSoftIcon(
                                    type: CameraSoftIconType.share,
                                    size: 22,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Quiet contextual line (title + capture date + optional note)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      subtitleLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.58),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.42),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Dominant edge-to-edge comparison stage
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: switch (_viewMode) {
                    _DetailViewMode.split => _buildSplitWipeStage(),
                    _DetailViewMode.sideBySide => _buildSideBySideStage(),
                    _DetailViewMode.shot => _buildShotStage(),
                  },
                ),
              ),

              // Monochrome bottom dock: Delete · New Take · visual spacer
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Delete recreation',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: _isDeleting ? null : _handleDelete,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: _isDeleting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white70,
                                    ),
                                  )
                                : CameraSoftIcon(
                                    type: CameraSoftIconType.trash,
                                    size: 21,
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'Take a new shot with this reference',
                        child: SpringPressable(
                          pressedScale: 0.97,
                          onTap: _handleRecreateAgain,
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppColors.darkroomPorcelain,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CameraSoftIcon(
                                  type: CameraSoftIconType.camera,
                                  size: 19,
                                  color: AppColors.darkroomCanvas,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'New Take',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: AppColors.darkroomCanvas,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSplitWipeStage() {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final double shotAspect =
        _recreationAspectRatio ?? _referenceAspectRatio ?? (3.0 / 4.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size stageSize = fitFrameToAspectRatio(
          available: Size(constraints.maxWidth, constraints.maxHeight),
          aspectRatio: shotAspect,
        );
        final double width = stageSize.width;
        final double height = stageSize.height;
        final double dividerX = (width * _splitPosition).clamp(
          math.min(20.0, width),
          math.max(0.0, width - 20.0),
        );
        final double increased = (_splitPosition + 0.1).clamp(0.05, 0.95);
        final double decreased = (_splitPosition - 0.1).clamp(0.05, 0.95);
        final int refPct = (_splitPosition * 100).round();

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Semantics(
              slider: true,
              label: 'Before and after split wipe position',
              value: '$refPct% reference visible',
              increasedValue: '${(increased * 100).round()}% reference visible',
              decreasedValue: '${(decreased * 100).round()}% reference visible',
              onIncrease: () => setState(() => _splitPosition = increased),
              onDecrease: () => setState(() => _splitPosition = decreased),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) =>
                    setState(() => _isDraggingSplit = true),
                onHorizontalDragUpdate: (details) {
                  if (width <= 0) return;
                  setState(() {
                    _splitPosition = (details.localPosition.dx / width).clamp(
                      0.05,
                      0.95,
                    );
                  });
                },
                onHorizontalDragEnd: (_) =>
                    setState(() => _isDraggingSplit = false),
                onHorizontalDragCancel: () =>
                    setState(() => _isDraggingSplit = false),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildMediaImage(widget.pair.recreationImagePath),
                      ClipRect(
                        clipper: _WidthSplitClipper(_splitPosition),
                        child: FramedReferenceView(
                          key: const Key('detail_split_reference'),
                          imagePath: widget.pair.referenceImagePath,
                          referenceAspectRatio:
                              _referenceAspectRatio ?? (3.0 / 4.0),
                          framing: widget.pair.referenceFraming,
                          cacheWidth: 1000,
                        ),
                      ),
                      Positioned(
                        top: 14,
                        left: 16,
                        child: AnimatedOpacity(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.press,
                          ),
                          opacity: _isDraggingSplit ? 0.25 : 1.0,
                          child: const _DetailCornerStamp(label: 'REF'),
                        ),
                      ),
                      Positioned(
                        top: 14,
                        right: 16,
                        child: AnimatedOpacity(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.press,
                          ),
                          opacity: _isDraggingSplit ? 0.25 : 1.0,
                          child: const _DetailCornerStamp(label: 'SHOT'),
                        ),
                      ),
                      Positioned(
                        left: dividerX - 0.6,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 1.2,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                      Positioned(
                        left: dividerX - 11,
                        top: (height / 2) - 19,
                        child: AnimatedScale(
                          scale: (_isDraggingSplit && !reduceMotion)
                              ? 1.08
                              : 1.0,
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.press,
                          ),
                          curve: AppMotion.easeOutExpo,
                          child: Container(
                            width: 22,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.darkroomPorcelain,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const CameraSoftIcon(
                              type: CameraSoftIconType.compareArrows,
                              color: AppColors.darkroomCanvas,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSideBySideStage() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double availW = constraints.maxWidth;
        final double availH = constraints.maxHeight;
        final double mountW = math.min(availW, 560.0);
        final double colW = ((mountW - 32) / 2).clamp(80.0, 264.0);
        final double targetAspect =
            (_recreationAspectRatio ?? _referenceAspectRatio ?? (3.0 / 4.0))
                .clamp(0.55, 1.35)
                .toDouble();
        final double photoH = math.min(
          colW / targetAspect,
          (availH - 102).clamp(110.0, availH),
        );

        return Center(
          child: Container(
            width: mountW,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.34),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 14),
                  child: Center(child: ShottiWordmark(height: 24)),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: photoH,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: FramedReferenceView(
                                    key: const Key('detail_side_reference'),
                                    imagePath: widget.pair.referenceImagePath,
                                    referenceAspectRatio:
                                        _referenceAspectRatio ?? (3.0 / 4.0),
                                    framing: widget.pair.referenceFraming,
                                    cacheWidth: 800,
                                  ),
                                ),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0x12171216),
                                        width: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 24,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '01',
                                    style: AppTypography.monoTelemetry(
                                      color: const Color(0xFF8C8892),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Flexible(
                                    child: Text(
                                      'Reference',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFF4A4650),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: photoH,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: _buildMediaImage(
                                    widget.pair.recreationImagePath,
                                    fit: BoxFit.cover,
                                    cacheWidth: 800,
                                  ),
                                ),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0x12171216),
                                        width: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 24,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '02',
                                    style: AppTypography.monoTelemetry(
                                      color: const Color(0xFF8C8892),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Flexible(
                                    child: Text(
                                      'Recreation',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFF171216),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildShotStage() {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final double activeAspect =
            _recreationAspectRatio ?? _referenceAspectRatio ?? (3.0 / 4.0);
        final Size stageSize = fitFrameToAspectRatio(
          available: Size(constraints.maxWidth, constraints.maxHeight),
          aspectRatio: activeAspect,
        );
        final double imgW = stageSize.width;
        final double imgH = stageSize.height;

        final double minSide = math.min(imgW, imgH);
        final double inset = (minSide * 0.045).clamp(12.0, 20.0);
        final double thumbScale = (minSide / 310.0).clamp(0.82, 1.15);

        return Center(
          child: SizedBox(
            key: const Key('detail_shot_stage'),
            width: imgW,
            height: imgH,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 3.5,
                    child: AnimatedSwitcher(
                      duration: AppMotion.resolveDuration(
                        context,
                        const Duration(milliseconds: 380),
                      ),
                      switchInCurve: Curves.easeInOutCubic,
                      switchOutCurve: Curves.easeInOutCubic,
                      transitionBuilder: (child, anim) {
                        if (reduceMotion) return child;
                        return FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 1.018,
                              end: 1.0,
                            ).animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: _showReferenceInShotMode
                          ? SizedBox.expand(
                              key: const ValueKey('detail_shot_ref'),
                              child: FramedReferenceView(
                                key: const Key('detail_shot_reference'),
                                imagePath: widget.pair.referenceImagePath,
                                referenceAspectRatio:
                                    _referenceAspectRatio ?? (3.0 / 4.0),
                                framing: widget.pair.referenceFraming,
                                cacheWidth: 1000,
                              ),
                            )
                          : SizedBox.expand(
                              key: const ValueKey('detail_shot_rec'),
                              child: _buildMediaImage(
                                widget.pair.recreationImagePath,
                                fit: BoxFit.cover,
                                cacheWidth: 1000,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  right: inset,
                  bottom: inset,
                  child: StackedPrintSwapThumb(
                    showingReference: _showReferenceInShotMode,
                    scale: thumbScale,
                    referenceImage: FramedReferenceView(
                      imagePath: widget.pair.referenceImagePath,
                      referenceAspectRatio:
                          _referenceAspectRatio ?? (3.0 / 4.0),
                      framing: widget.pair.referenceFraming,
                      cacheWidth: 220,
                    ),
                    recreationImage: _buildMediaImage(
                      widget.pair.recreationImagePath,
                      fit: BoxFit.cover,
                      cacheWidth: 220,
                    ),
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _showReferenceInShotMode =
                            !_showReferenceInShotMode,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailCornerStamp extends StatelessWidget {
  const _DetailCornerStamp({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTypography.monoTelemetry(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
      ).copyWith(shadows: const [Shadow(color: Colors.black54, blurRadius: 8)]),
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
