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
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/framed_reference_view.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/shotti_wordmark.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/widgets/photo_filter_strip.dart';

enum _ReviewMode {
  split('Split'),
  sideBySide('Side'),
  photo('Shot');

  const _ReviewMode(this.label);
  final String label;
}

/// Editorial darkroom review and comparison studio screen.
///
/// Defaults to interactive "Split Wipe" comparison when a reference is active,
/// switches cleanly between Split, Contact-Sheet Diptych (`Side`), and
/// gallery proof (`Photo`), keeps optional `Tone` filters accessible, and
/// preserves explicit diptych export.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    required this.capturedImagePath,
    this.initialFilter = PhotoFilterPreset.original,
    this.isUnsavedCapture = true,
    this.capturedFrameAspectRatio,
  });

  final String capturedImagePath;
  final PhotoFilterPreset initialFilter;
  final bool isUnsavedCapture;

  /// Viewfinder aspect ratio used to crop the shot, available before probing.
  final double? capturedFrameAspectRatio;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  _ReviewMode _mode = _ReviewMode.split;
  bool _showReferenceInPhotoMode = false;
  late bool _isToneDrawerOpen;
  bool _isSaving = false;
  bool _isSharing = false;
  bool _savedPhotoOnly = false;
  bool _savedSideBySide = false;
  double? _capturedAspectRatio;

  bool get _hasSavedAnything => _savedPhotoOnly || _savedSideBySide;

  /// Stage always follows the captured shot framing, never the raw reference.
  double get _shotAspectRatio {
    final double? probed = _capturedAspectRatio;
    if (probed != null && probed > 0) return probed;
    final double? passed = widget.capturedFrameAspectRatio;
    if (passed != null && passed > 0) return passed;
    return 3.0 / 4.0;
  }

  ReferenceFramingSpec _referenceFramingFor(CameraState cameraState) {
    return ReferenceFramingSpec.fromOverlay(
      cameraState.overlayTransform,
      coverFill: cameraState.aspectRatio == CameraAspectRatio.matchRef,
    );
  }

  late PhotoFilterPreset _selectedFilter;
  double _filterIntensity = 1.0;

  String? _cachedRenderKey;
  String? _cachedFilteredPath;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _isToneDrawerOpen = widget.initialFilter != PhotoFilterPreset.original;
    _probeCapturedAspectRatio();
  }

  Future<void> _probeCapturedAspectRatio() async {
    if (widget.capturedImagePath.isEmpty) return;
    ui.Codec? codec;
    ui.Image? image;
    try {
      final file = File(widget.capturedImagePath);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      final frame = await codec.getNextFrame();
      image = frame.image;
      if (mounted && image.width > 0 && image.height > 0) {
        setState(() {
          _capturedAspectRatio = image!.width / image.height;
        });
      }
    } catch (_) {
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  ColorFilter? get _activeColorFilter =>
      _selectedFilter.toColorFilter(_filterIntensity);

  void _onFilterSelected(PhotoFilterPreset preset) {
    setState(() {
      _selectedFilter = preset;
      if (preset != PhotoFilterPreset.original && _filterIntensity <= 0.05) {
        _filterIntensity = 1.0;
      }
      _savedPhotoOnly = false;
      _savedSideBySide = false;
    });
  }

  void _onIntensityChanged(double value) {
    setState(() {
      _filterIntensity = value;
      _savedPhotoOnly = false;
      _savedSideBySide = false;
    });
  }

  void _popSafely() {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _finishToStudio() {
    ref.read(cameraControllerProvider.notifier).clearReference();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/studio');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// Resolves the image path to save/share/export, rendering a filtered copy
  /// at full resolution only when a non-original filter is active.
  Future<String> _resolveEffectiveOutputPath() async {
    if (!_selectedFilter.isActiveAt(_filterIntensity)) {
      return widget.capturedImagePath;
    }

    final key = '${_selectedFilter.id}_${(_filterIntensity * 100).round()}';
    if (_cachedRenderKey == key && _cachedFilteredPath != null) {
      return _cachedFilteredPath!;
    }

    final mediaSaver = ref.read(mediaSaverServiceProvider);
    final renderedPath = await mediaSaver.renderFilteredCopy(
      sourcePath: widget.capturedImagePath,
      preset: _selectedFilter,
      intensity: _filterIntensity,
    );
    _cachedRenderKey = key;
    _cachedFilteredPath = renderedPath;
    return renderedPath;
  }

  Future<void> _handleSaveSelections({
    ReferenceImage? reference,
    required bool savePhotoOnly,
    required bool saveSideBySide,
  }) async {
    if (!savePhotoOnly && !saveSideBySide) return;
    setState(() => _isSaving = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);

    bool photoOk = false;
    bool sideOk = false;
    String outputPath = widget.capturedImagePath;
    final cameraState = ref.read(cameraControllerProvider);
    final framing = _referenceFramingFor(cameraState);
    try {
      outputPath = await _resolveEffectiveOutputPath();
      if (savePhotoOnly) {
        photoOk = await mediaSaver.saveToGallery(outputPath);
      }
      if (saveSideBySide && reference != null) {
        final compositePath = await mediaSaver.createComparisonImage(
          referencePath: _referenceSourcePath(reference),
          capturedPath: outputPath,
          referenceFraming: framing,
        );
        sideOk = await mediaSaver.saveToGallery(compositePath);
      }
    } catch (e) {
      AppLogger.e(
        'Failed to save review output: $e',
        component: 'ReviewScreen',
        error: e,
      );
    }

    final bool anySuccess = photoOk || sideOk;
    if (anySuccess && reference != null && !_hasSavedAnything) {
      try {
        await ref
            .read(recreationsControllerProvider.notifier)
            .saveRecreation(
              capturedPath: outputPath,
              reference: reference,
              overlayTransform: cameraState.overlayTransform,
              referenceCoverFill:
                  cameraState.aspectRatio == CameraAspectRatio.matchRef,
            );
      } catch (e) {
        AppLogger.w(
          'Failed to persist recreation pair to local database: $e',
          component: 'ReviewScreen',
        );
      }
    }

    if (mounted) {
      setState(() {
        _isSaving = false;
        _savedPhotoOnly = _savedPhotoOnly || photoOk;
        _savedSideBySide = _savedSideBySide || sideOk;
      });

      if (anySuccess) {
        HapticFeedback.lightImpact();
      }

      final String statusText;
      if (photoOk && sideOk) {
        statusText = 'Saved photo & side-by-side print to Photos';
      } else if (photoOk) {
        statusText = 'Saved photo to device Photos';
      } else if (sideOk) {
        statusText = 'Saved side-by-side print to Photos';
      } else {
        statusText = 'Unable to save. Check storage permissions.';
      }

      ShottiToast.show(
        context,
        message: statusText,
        type: anySuccess ? ShottiToastType.success : ShottiToastType.error,
        duration: const Duration(milliseconds: 2200),
      );
    }
  }

  Future<void> _handleShare() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);
    try {
      final outputPath = await _resolveEffectiveOutputPath();
      await mediaSaver.shareImage(outputPath);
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

  String _referenceSourcePath(ReferenceImage reference) =>
      sourcePathForReference(reference);

  Future<void> _openSaveChoiceSheet(ReferenceImage reference) async {
    HapticFeedback.selectionClick();
    bool selectPhoto = !_savedPhotoOnly || _savedSideBySide;
    bool selectSideBySide = _savedPhotoOnly && !_savedSideBySide;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.darkroomSheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return Theme(
          data: AppTheme.cameraDarkTheme,
          child: StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              final bool canSave = selectPhoto || selectSideBySide;
              final String confirmLabel = (selectPhoto && selectSideBySide)
                  ? 'Save Both'
                  : selectPhoto
                  ? 'Save Photo'
                  : selectSideBySide
                  ? 'Save Side-by-Side'
                  : 'Choose an option';

              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Save to Photos',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DarkroomSelectableOption(
                        key: const Key('review_save_shot_only_button'),
                        iconType: CameraSoftIconType.camera,
                        title: 'Photo Only',
                        subtitle: 'Your recreated shot',
                        isSelected: selectPhoto,
                        isAlreadySaved: _savedPhotoOnly,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => selectPhoto = !selectPhoto);
                        },
                      ),
                      const SizedBox(height: 8),
                      _DarkroomSelectableOption(
                        key: const Key('review_save_side_by_side_button'),
                        iconType: CameraSoftIconType.diptych,
                        title: 'Side-by-Side',
                        subtitle: 'Reference & shot together as one print',
                        isSelected: selectSideBySide,
                        isAlreadySaved: _savedSideBySide,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheetState(
                            () => selectSideBySide = !selectSideBySide,
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        key: const Key('review_confirm_save_button'),
                        label: confirmLabel,
                        variant: AppButtonVariant.primary,
                        isFullWidth: true,
                        onPressed: canSave
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                _handleSaveSelections(
                                  reference: reference,
                                  savePhotoOnly: selectPhoto,
                                  saveSideBySide: selectSideBySide,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final reference = cameraState.referenceImage;
    final activeFilter = _activeColorFilter;
    final hasNonOriginalTone = _selectedFilter != PhotoFilterPreset.original;
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final ReferenceFramingSpec referenceFraming = _referenceFramingFor(
      cameraState,
    );
    final double shotAspectRatio = _shotAspectRatio;

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Scaffold(
        backgroundColor: AppColors.darkroomCanvas,
        body: SafeArea(
          child: Column(
            children: [
              // Bare floating darkroom header: Back · Mode Switcher (when paired) · More
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Return to camera',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: _popSafely,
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
                        child: reference != null
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 256,
                                ),
                                child: LiquidRubberSwitcher<_ReviewMode>(
                                  darkMode: true,
                                  height: 40,
                                  selectedValue: _mode,
                                  onChanged: (nextMode) =>
                                      setState(() => _mode = nextMode),
                                  items: const [
                                    LiquidSegmentItem(
                                      key: Key('review_mode_split'),
                                      value: _ReviewMode.split,
                                      label: 'Split',
                                      semanticLabel: 'Split comparison view',
                                    ),
                                    LiquidSegmentItem(
                                      key: Key('review_mode_side_by_side'),
                                      value: _ReviewMode.sideBySide,
                                      label: 'Side',
                                      semanticLabel:
                                          'Side by side comparison view',
                                    ),
                                    LiquidSegmentItem(
                                      key: Key('review_mode_photo'),
                                      value: _ReviewMode.photo,
                                      label: 'Shot',
                                      semanticLabel: 'Shot comparison view',
                                    ),
                                  ],
                                ),
                              )
                            : hasNonOriginalTone
                            ? Text(
                                '${_selectedFilter.label.toUpperCase()} · ${(_filterIntensity * 100).round()}%',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.monoTelemetry(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Semantics(
                      button: true,
                      label: 'Share photo',
                      child: SpringPressable(
                        key: const Key('review_share_photo_button'),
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

              // Dominant edge-to-edge darkroom comparison stage
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: switch (_mode) {
                    _ReviewMode.split => _SplitWipeComparisonView(
                      reference: reference,
                      referenceFraming: referenceFraming,
                      shotAspectRatio: shotAspectRatio,
                      capturedPath: widget.capturedImagePath,
                      colorFilter: activeFilter,
                    ),
                    _ReviewMode.sideBySide => _SideBySideView(
                      reference: reference,
                      referenceFraming: referenceFraming,
                      shotAspectRatio: shotAspectRatio,
                      capturedPath: widget.capturedImagePath,
                      colorFilter: activeFilter,
                    ),
                    _ReviewMode.photo => LayoutBuilder(
                      builder: (context, constraints) {
                        final Size stageSize = fitFrameToAspectRatio(
                          available: Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          ),
                          aspectRatio: shotAspectRatio,
                        );
                        final double imgW = stageSize.width;
                        final double imgH = stageSize.height;

                        final double minSide = math.min(imgW, imgH);
                        final double inset = (minSide * 0.045).clamp(
                          12.0,
                          20.0,
                        );
                        final double thumbScale = (minSide / 310.0).clamp(
                          0.82,
                          1.15,
                        );

                        return Center(
                          child: SizedBox(
                            key: const Key('review_shot_stage'),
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
                                      child:
                                          (_showReferenceInPhotoMode &&
                                              reference != null)
                                          ? SizedBox.expand(
                                              key: const ValueKey(
                                                'photo_view_ref',
                                              ),
                                              child: FramedReferenceView(
                                                key: const Key(
                                                  'review_shot_reference',
                                                ),
                                                imagePath: _referenceSourcePath(
                                                  reference,
                                                ),
                                                referenceAspectRatio:
                                                    reference.aspectRatio,
                                                framing: referenceFraming,
                                                cacheWidth: 1000,
                                              ),
                                            )
                                          : SizedBox.expand(
                                              key: const ValueKey(
                                                'photo_view_shot',
                                              ),
                                              child: _FilteredCapturedImage(
                                                capturedPath:
                                                    widget.capturedImagePath,
                                                colorFilter: activeFilter,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                if (reference != null)
                                  Positioned(
                                    right: inset,
                                    bottom: inset,
                                    child: StackedPrintSwapThumb(
                                      showingReference:
                                          _showReferenceInPhotoMode,
                                      scale: thumbScale,
                                      referenceImage: FramedReferenceView(
                                        imagePath: _referenceSourcePath(
                                          reference,
                                        ),
                                        referenceAspectRatio:
                                            reference.aspectRatio,
                                        framing: referenceFraming,
                                        cacheWidth: 220,
                                      ),
                                      recreationImage: _FilteredCapturedImage(
                                        capturedPath: widget.capturedImagePath,
                                        colorFilter: activeFilter,
                                        fit: BoxFit.cover,
                                        cacheWidth: 220,
                                      ),
                                      onToggle: () {
                                        HapticFeedback.selectionClick();
                                        setState(
                                          () => _showReferenceInPhotoMode =
                                              !_showReferenceInPhotoMode,
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  },
                ),
              ),

              // Smooth expanding post-capture Tone drawer
              AnimatedSize(
                duration: AppMotion.resolveDuration(
                  context,
                  const Duration(milliseconds: 220),
                ),
                curve: AppMotion.easeOutExpo,
                alignment: Alignment.topCenter,
                child: _isToneDrawerOpen
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppTheme.space4),
                        child: PhotoFilterStrip(
                          capturedImagePath: widget.capturedImagePath,
                          selectedFilter: _selectedFilter,
                          intensity: _filterIntensity,
                          onFilterSelected: _onFilterSelected,
                          onIntensityChanged: _onIntensityChanged,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // Sleek monochrome bottom dock with intuitive post-save Done path
              Padding(
                key: const ValueKey('review_pre_save_dock'),
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Retake',
                      child: SpringPressable(
                        key: const Key('review_retake_button'),
                        pressedScale: 0.90,
                        onTap: () async {
                          if (widget.isUnsavedCapture &&
                              !_hasSavedAnything &&
                              widget.capturedImagePath.isNotEmpty) {
                            try {
                              final f = File(widget.capturedImagePath);
                              if (await f.exists()) {
                                await f.delete();
                              }
                            } catch (_) {}
                          }
                          if (mounted) {
                            _popSafely();
                          }
                        },
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: CameraSoftIcon(
                              type: CameraSoftIconType.retake,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (!_hasSavedAnything)
                      Expanded(
                        child: AppButton(
                          key: const Key('review_save_button'),
                          label: 'Save',
                          variant: AppButtonVariant.primary,
                          isLoading: _isSaving,
                          isFullWidth: true,
                          onPressed: reference != null
                              ? () => _openSaveChoiceSheet(reference)
                              : () => _handleSaveSelections(
                                  savePhotoOnly: true,
                                  saveSideBySide: false,
                                ),
                        ),
                      )
                    else if (reference != null) ...[
                      Expanded(
                        child: _CompactSaveMorePill(
                          key: const Key('review_save_button'),
                          isLoading: _isSaving,
                          onTap: () => _openSaveChoiceSheet(reference),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          key: const Key('review_done_button'),
                          label: 'Done',
                          variant: AppButtonVariant.primary,
                          isFullWidth: true,
                          onPressed: _finishToStudio,
                        ),
                      ),
                    ] else
                      Expanded(
                        child: AppButton(
                          key: const Key('review_done_button'),
                          label: 'Done',
                          variant: AppButtonVariant.primary,
                          isFullWidth: true,
                          onPressed: _finishToStudio,
                        ),
                      ),
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      toggled: _isToneDrawerOpen || hasNonOriginalTone,
                      label: hasNonOriginalTone
                          ? 'Tone: ${_selectedFilter.label}'
                          : 'Tone',
                      child: SpringPressable(
                        key: const Key('review_tone_toggle_button'),
                        pressedScale: 0.90,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _isToneDrawerOpen = !_isToneDrawerOpen,
                          );
                        },
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedContainer(
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.state,
                                ),
                                curve: AppMotion.easeOutExpo,
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isToneDrawerOpen
                                      ? AppColors.darkroomPorcelain
                                      : Colors.transparent,
                                ),
                                alignment: Alignment.center,
                                child: CameraSoftIcon(
                                  type: CameraSoftIconType.tone,
                                  size: _isToneDrawerOpen ? 20 : 22,
                                  color: _isToneDrawerOpen
                                      ? AppColors.darkroomCanvas
                                      : Colors.white,
                                ),
                              ),
                              if (!_isToneDrawerOpen && hasNonOriginalTone)
                                Positioned(
                                  bottom: 4,
                                  child: Container(
                                    width: 4.5,
                                    height: 4.5,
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
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactSaveMorePill extends StatelessWidget {
  const _CompactSaveMorePill({
    super.key,
    required this.isLoading,
    required this.onTap,
  });

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Save another format',
      child: SpringPressable(
        pressedScale: 0.97,
        onTap: isLoading ? null : onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: const ShapeDecoration(
            color: AppColors.darkroomSurface,
            shape: StadiumBorder(),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: Colors.white,
                  ),
                )
              : const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Save',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DarkroomSelectableOption extends StatelessWidget {
  const _DarkroomSelectableOption({
    super.key,
    required this.iconType,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    this.isAlreadySaved = false,
  });

  final CameraSoftIconType iconType;
  final String title;
  final String subtitle;
  final bool isSelected;
  final bool isAlreadySaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.resolveDuration(
      context,
      AppMotion.state,
    );
    return Semantics(
      button: true,
      checked: isSelected,
      label: '$title, $subtitle',
      child: SpringPressable(
        pressedScale: 0.98,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOutExpo,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.darkroomSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: CameraSoftIcon(
                    type: iconType,
                    size: 21,
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isAlreadySaved) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Saved',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: duration,
                curve: AppMotion.easeOutExpo,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? AppColors.darkroomPorcelain
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.darkroomPorcelain
                        : Colors.white30,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? const CameraSoftIcon(
                        type: CameraSoftIconType.check,
                        size: 13,
                        color: AppColors.darkroomCanvas,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilteredCapturedImage extends StatelessWidget {
  const _FilteredCapturedImage({
    required this.capturedPath,
    required this.colorFilter,
    this.fit = BoxFit.contain,
    this.cacheWidth,
  });

  final String capturedPath;
  final ColorFilter? colorFilter;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final image = Image.file(
      File(capturedPath),
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.darkroomSheet,
        child: Center(
          child: CameraSoftIcon(
            type: CameraSoftIconType.gallery,
            color: Colors.white38,
            size: 28,
          ),
        ),
      ),
    );
    if (colorFilter == null) return image;
    return ColorFiltered(colorFilter: colorFilter!, child: image);
  }
}

class _SplitWipeComparisonView extends StatefulWidget {
  const _SplitWipeComparisonView({
    required this.reference,
    required this.referenceFraming,
    required this.shotAspectRatio,
    required this.capturedPath,
    required this.colorFilter,
  });

  final ReferenceImage? reference;
  final ReferenceFramingSpec referenceFraming;
  final double shotAspectRatio;
  final String capturedPath;
  final ColorFilter? colorFilter;

  @override
  State<_SplitWipeComparisonView> createState() =>
      _SplitWipeComparisonViewState();
}

class _SplitWipeComparisonViewState extends State<_SplitWipeComparisonView> {
  double _splitFraction = 0.5;
  bool _isDraggingSplit = false;

  @override
  Widget build(BuildContext context) {
    if (widget.reference == null) {
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: _FilteredCapturedImage(
            capturedPath: widget.capturedPath,
            colorFilter: widget.colorFilter,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size stageSize = fitFrameToAspectRatio(
          available: Size(constraints.maxWidth, constraints.maxHeight),
          aspectRatio: widget.shotAspectRatio,
        );
        final double width = stageSize.width;
        final double height = stageSize.height;
        final double dividerX = (width * _splitFraction).clamp(
          math.min(20.0, width),
          math.max(0.0, width - 20.0),
        );
        final increased = (_splitFraction + 0.1).clamp(0.05, 0.95);
        final decreased = (_splitFraction - 0.1).clamp(0.05, 0.95);
        final bool reduceMotion = AppMotion.reduceMotion(context);
        final int refPct = (_splitFraction * 100).round();

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Semantics(
              slider: true,
              label: 'Before and after split comparison',
              value: '$refPct% reference visible',
              increasedValue: '${(increased * 100).round()}% reference visible',
              decreasedValue: '${(decreased * 100).round()}% reference visible',
              onIncrease: () {
                setState(() {
                  _splitFraction = increased;
                });
              },
              onDecrease: () {
                setState(() {
                  _splitFraction = decreased;
                });
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) {
                  setState(() => _isDraggingSplit = true);
                },
                onHorizontalDragUpdate: (details) {
                  if (width <= 0) return;
                  setState(() {
                    _splitFraction = (details.localPosition.dx / width).clamp(
                      0.05,
                      0.95,
                    );
                  });
                },
                onHorizontalDragEnd: (_) {
                  setState(() => _isDraggingSplit = false);
                },
                onHorizontalDragCancel: () {
                  setState(() => _isDraggingSplit = false);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _FilteredCapturedImage(
                        capturedPath: widget.capturedPath,
                        colorFilter: widget.colorFilter,
                        fit: BoxFit.cover,
                        cacheWidth: 900,
                      ),
                      ClipRect(
                        clipper: _HorizontalSplitClipper(
                          fraction: _splitFraction,
                        ),
                        child: FramedReferenceView(
                          key: const Key('review_split_reference'),
                          imagePath: sourcePathForReference(widget.reference!),
                          referenceAspectRatio: widget.reference!.aspectRatio,
                          framing: widget.referenceFraming,
                          cacheWidth: 1000,
                        ),
                      ),
                      // Borderless editorial corner micro-stamps
                      Positioned(
                        top: 14,
                        left: 16,
                        child: AnimatedOpacity(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.press,
                          ),
                          opacity: _isDraggingSplit ? 0.25 : 1.0,
                          child: const _EditorialCornerStamp(label: 'REF'),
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
                          child: const _EditorialCornerStamp(label: 'SHOT'),
                        ),
                      ),
                      // Crisp 1.2px white vertical light-beam divider
                      Positioned(
                        left: dividerX - 0.6,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 1.2,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                      // Sculpted porcelain pill grip with matching double-chevron icon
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
}

class _EditorialCornerStamp extends StatelessWidget {
  const _EditorialCornerStamp({required this.label});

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

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  const _HorizontalSplitClipper({required this.fraction});

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * fraction, size.height);
  }

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}

/// Editorial darkroom contact-sheet diptych mount with `01 Reference` and
/// `02 Recreation` footer strips.
class _SideBySideView extends StatelessWidget {
  const _SideBySideView({
    required this.reference,
    required this.referenceFraming,
    required this.shotAspectRatio,
    required this.capturedPath,
    required this.colorFilter,
  });

  final ReferenceImage? reference;
  final ReferenceFramingSpec referenceFraming;
  final double shotAspectRatio;
  final String capturedPath;
  final ColorFilter? colorFilter;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth;
        final availH = constraints.maxHeight;
        final double mountW = math.min(availW, 560.0);
        final colW = ((mountW - 32) / 2).clamp(80.0, 264.0);
        final double targetAspect = shotAspectRatio.clamp(0.55, 1.35);
        final photoH = math.min(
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
                                  child: reference != null
                                      ? FramedReferenceView(
                                          key: const Key(
                                            'review_side_reference',
                                          ),
                                          imagePath: sourcePathForReference(
                                            reference!,
                                          ),
                                          referenceAspectRatio:
                                              reference!.aspectRatio,
                                          framing: referenceFraming,
                                          cacheWidth: 800,
                                        )
                                      : Container(
                                          color: const Color(0xFFF0EFF2),
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'None selected',
                                            style: TextStyle(
                                              color: Color(0xFF7D5F69),
                                              fontSize: 12,
                                            ),
                                          ),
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
                                  child: _FilteredCapturedImage(
                                    capturedPath: capturedPath,
                                    colorFilter: colorFilter,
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
}

String sourcePathForReference(ReferenceImage reference) {
  return reference.isAsset && reference.assetPath != null
      ? reference.assetPath!
      : reference.filePath;
}
