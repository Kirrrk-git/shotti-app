import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/widgets/photo_filter_strip.dart';

enum _ReviewMode {
  split('Split'),
  sideBySide('Side by Side'),
  photo('Photo');

  const _ReviewMode(this.label);
  final String label;
}

/// Post-capture review and comparison studio screen.
///
/// Defaults to interactive "Split Wipe" comparison, keeps optional "Tone"
/// grading collapsed until requested, preserves explicit diptych export,
/// and provides clear post-save continuation actions.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    required this.capturedImagePath,
    this.initialFilter = PhotoFilterPreset.original,
  });

  final String capturedImagePath;
  final PhotoFilterPreset initialFilter;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  _ReviewMode _mode = _ReviewMode.split;
  bool _showReferenceInPhotoMode = false;
  late bool _isToneDrawerOpen;
  bool _isSaving = false;
  bool _isExporting = false;
  bool _isSharing = false;
  bool _isSaved = false;

  late PhotoFilterPreset _selectedFilter;
  double _filterIntensity = 1.0;

  String? _cachedRenderKey;
  String? _cachedFilteredPath;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _isToneDrawerOpen = widget.initialFilter != PhotoFilterPreset.original;
  }

  ColorFilter? get _activeColorFilter =>
      _selectedFilter.toColorFilter(_filterIntensity);

  void _onFilterSelected(PhotoFilterPreset preset) {
    setState(() {
      _selectedFilter = preset;
      if (preset != PhotoFilterPreset.original && _filterIntensity <= 0.05) {
        _filterIntensity = 1.0;
      }
      _isSaved = false;
    });
  }

  void _onIntensityChanged(double value) {
    setState(() {
      _filterIntensity = value;
      _isSaved = false;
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

  void _goToStudio() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/studio');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _shareToCircle() {
    final user = ref.read(authNotifierProvider).value;
    final isConnected = user != null && !user.isAnonymous;
    if (!isConnected) {
      AuthModalSheet.show(context);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/together?tab=friends');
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

  Future<void> _handleSaveToGallery() async {
    setState(() => _isSaving = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);

    bool success = false;
    String outputPath = widget.capturedImagePath;
    try {
      outputPath = await _resolveEffectiveOutputPath();
      success = await mediaSaver.saveToGallery(outputPath);
    } catch (e) {
      AppLogger.e(
        'Failed to prepare or save photo: $e',
        component: 'ReviewScreen',
        error: e,
      );
    }

    final cameraState = ref.read(cameraControllerProvider);
    if (success && cameraState.referenceImage != null) {
      try {
        await ref
            .read(recreationsControllerProvider.notifier)
            .saveRecreation(
              capturedPath: outputPath,
              reference: cameraState.referenceImage!,
              overlayTransform: cameraState.overlayTransform,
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
        _isSaved = success;
      });

      if (success) {
        HapticFeedback.lightImpact();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (success)
                const ShottiMascot.state(
                  ShottiPose.actSaved,
                  size: 28,
                  glow: false,
                )
              else
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(
                  success
                      ? 'Saved to device photos & Shotti studio'
                      : 'Unable to save. Check storage permissions.',
                ),
              ),
            ],
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          ),
        ),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                SizedBox(width: AppTheme.space8),
                Expanded(child: Text('Failed to open share sheet.')),
              ],
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  Future<void> _handleExportComparison(String referencePath) async {
    setState(() => _isExporting = true);
    final mediaSaver = ref.read(mediaSaverServiceProvider);

    try {
      final outputPath = await _resolveEffectiveOutputPath();
      final compositePath = await mediaSaver.createComparisonImage(
        referencePath: referencePath,
        capturedPath: outputPath,
      );

      if (mounted) {
        setState(() => _isExporting = false);
        await mediaSaver.shareImage(
          compositePath,
          text: 'My Shotti recreation comparison',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                SizedBox(width: AppTheme.space8),
                Expanded(child: Text('Failed to generate comparison export.')),
              ],
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
          ),
        );
      }
    }
  }

  String _referenceSourcePath(ReferenceImage reference) {
    return reference.isAsset && reference.assetPath != null
        ? reference.assetPath!
        : reference.filePath;
  }

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final reference = cameraState.referenceImage;
    final activeFilter = _activeColorFilter;
    final hasNonOriginalTone = _selectedFilter != PhotoFilterPreset.original;

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Scaffold(
        backgroundColor: AppColors.cameraBackground,
        body: SafeArea(
          child: Column(
            children: [
              // Compact full-bleed dark review header + 3-mode comparison switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: Row(
                  children: [
                    AppIconButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Return to camera',
                      foregroundColor: Colors.white,
                      onPressed: _popSafely,
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 278),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: AppColors.cameraSurfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Row(
                            children: _ReviewMode.values.map((mode) {
                              final isSelected = _mode == mode;
                              final key = switch (mode) {
                                _ReviewMode.split => const Key(
                                  'review_mode_split',
                                ),
                                _ReviewMode.sideBySide => const Key(
                                  'review_mode_side_by_side',
                                ),
                                _ReviewMode.photo => const Key(
                                  'review_mode_photo',
                                ),
                              };
                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: isSelected,
                                  label: '${mode.label} comparison view',
                                  child: GestureDetector(
                                    key: key,
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _mode = mode);
                                    },
                                    child: AnimatedContainer(
                                      duration: AppMotion.resolveDuration(
                                        context,
                                        AppMotion.state,
                                      ),
                                      curve: AppMotion.easeOutExpo,
                                      constraints: const BoxConstraints(
                                        minHeight: AppTheme.minTouchTarget,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.cameraSurface
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: isSelected
                                            ? Border.all(
                                                color: AppColors.clayHighlight
                                                    .withValues(alpha: 0.65),
                                              )
                                            : null,
                                      ),
                                      child: Text(
                                        mode.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.white70,
                                          fontSize: 12,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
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
                    AppIconButton(
                      icon: Icons.share_outlined,
                      semanticLabel: 'Share captured photo',
                      tooltip: 'Share photo',
                      foregroundColor: Colors.white,
                      onPressed: _isSharing ? null : _handleShare,
                    ),
                  ],
                ),
              ),

              // Main comparison canvas
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space12,
                    AppTheme.space4,
                    AppTheme.space12,
                    AppTheme.space8,
                  ),
                  child: switch (_mode) {
                    _ReviewMode.split => _SplitWipeComparisonView(
                      reference: reference,
                      capturedPath: widget.capturedImagePath,
                      colorFilter: activeFilter,
                    ),
                    _ReviewMode.sideBySide => _SideBySideView(
                      reference: reference,
                      capturedPath: widget.capturedImagePath,
                      colorFilter: activeFilter,
                    ),
                    _ReviewMode.photo => Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMedium,
                          ),
                          child: InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 3.5,
                            child:
                                (_showReferenceInPhotoMode && reference != null)
                                ? _ReferenceImageWidget(reference: reference)
                                : _FilteredCapturedImage(
                                    capturedPath: widget.capturedImagePath,
                                    colorFilter: activeFilter,
                                  ),
                          ),
                        ),
                        if (reference != null)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Semantics(
                              button: true,
                              label: _showReferenceInPhotoMode
                                  ? 'Switch to captured photo'
                                  : 'Switch to reference photo',
                              child: SpringPressable(
                                pressedScale: 0.95,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _showReferenceInPhotoMode =
                                        !_showReferenceInPhotoMode,
                                  );
                                },
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: AppTheme.minTouchTarget,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    _showReferenceInPhotoMode
                                        ? 'View Photo'
                                        : 'View Ref',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  },
                ),
              ),

              // Secondary tool row: Tone + Export Diptych anchored consistently before and after save
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space16,
                  vertical: 4,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _SecondaryToolPill(
                      key: const Key('review_tone_toggle_button'),
                      icon: Icons.tune_rounded,
                      label: hasNonOriginalTone
                          ? 'Tone: ${_selectedFilter.label}'
                          : 'Tone',
                      isActive: _isToneDrawerOpen || hasNonOriginalTone,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _isToneDrawerOpen = !_isToneDrawerOpen);
                      },
                    ),
                    if (reference != null)
                      _SecondaryToolPill(
                        key: Key(
                          _isSaved
                              ? 'review_post_save_export_button'
                              : 'review_export_diptych_button',
                        ),
                        icon: Icons.dashboard_customize_outlined,
                        label: 'Export Diptych',
                        isBusy: _isExporting,
                        onTap: _isExporting
                            ? null
                            : () => _handleExportComparison(
                                _referenceSourcePath(reference),
                              ),
                      ),
                    if (_isSaved)
                      _SecondaryToolPill(
                        key: const Key('review_share_to_circle_button'),
                        icon: Icons.people_outline_rounded,
                        label: 'Share to Circle',
                        onTap: _shareToCircle,
                      ),
                  ],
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

              // Primary Decision Bar or Post-Save Continuation Strip
              if (!_isSaved)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space20,
                    AppTheme.space8,
                    AppTheme.space20,
                    AppTheme.space12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('review_retake_button'),
                          onPressed: () {
                            if (widget.capturedImagePath.isNotEmpty) {
                              try {
                                final f = File(widget.capturedImagePath);
                                if (f.existsSync()) {
                                  f.deleteSync();
                                }
                              } catch (_) {}
                            }
                            _popSafely();
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 19),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Retake'),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppColors.cameraSurfaceElevated,
                            side: const BorderSide(
                              color: AppColors.cameraDivider,
                            ),
                            minimumSize: const Size(0, AppTheme.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: AppButton(
                          key: const Key('review_save_button'),
                          label: reference != null ? 'Save Pair' : 'Save Photo',
                          icon: Icons.save_alt_rounded,
                          variant: AppButtonVariant.primary,
                          isLoading: _isSaving,
                          onPressed: _handleSaveToGallery,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  key: const Key('review_post_save_actions'),
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space20,
                    AppTheme.space8,
                    AppTheme.space20,
                    AppTheme.space12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('review_shoot_another_button'),
                          onPressed: _popSafely,
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Shoot Another'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppColors.cameraSurfaceElevated,
                            side: const BorderSide(
                              color: AppColors.cameraDivider,
                            ),
                            minimumSize: const Size(0, AppTheme.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: AppButton(
                          key: const Key('review_done_button'),
                          label: 'Done',
                          icon: Icons.check_rounded,
                          variant: AppButtonVariant.primary,
                          onPressed: _goToStudio,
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

class _SecondaryToolPill extends StatelessWidget {
  const _SecondaryToolPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.isBusy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isActive;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final borderColor = isActive
        ? AppColors.clayHighlight.withValues(alpha: 0.85)
        : AppColors.cameraDivider;
    final fillColor = isActive
        ? AppColors.clayHighlight.withValues(alpha: 0.16)
        : AppColors.cameraSurfaceElevated;

    return Semantics(
      button: true,
      toggled: isActive,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white70,
                    ),
                  )
                else
                  Icon(
                    icon,
                    size: 16,
                    color: isActive ? AppColors.blush : Colors.white70,
                  ),
                const SizedBox(width: 6),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: isActive
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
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
    this.cacheWidth,
  });

  final String capturedPath;
  final ColorFilter? colorFilter;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final image = Image.file(
      File(capturedPath),
      fit: BoxFit.contain,
      cacheWidth: cacheWidth,
    );
    if (colorFilter == null) return image;
    return ColorFiltered(colorFilter: colorFilter!, child: image);
  }
}

class _SplitWipeComparisonView extends StatefulWidget {
  const _SplitWipeComparisonView({
    required this.reference,
    required this.capturedPath,
    required this.colorFilter,
  });

  final ReferenceImage? reference;
  final String capturedPath;
  final ColorFilter? colorFilter;

  @override
  State<_SplitWipeComparisonView> createState() =>
      _SplitWipeComparisonViewState();
}

class _SplitWipeComparisonViewState extends State<_SplitWipeComparisonView> {
  double _splitFraction = 0.5;

  @override
  Widget build(BuildContext context) {
    if (widget.reference == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        child: _FilteredCapturedImage(
          capturedPath: widget.capturedPath,
          colorFilter: widget.colorFilter,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final dividerX = (width * _splitFraction).clamp(20.0, width - 20.0);
        final increased = (_splitFraction + 0.1).clamp(0.05, 0.95);
        final decreased = (_splitFraction - 0.1).clamp(0.05, 0.95);

        return Semantics(
          slider: true,
          label: 'Before and after split comparison',
          value: '${(_splitFraction * 100).round()}% reference visible',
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
            onHorizontalDragUpdate: (details) {
              if (width <= 0) return;
              setState(() {
                _splitFraction = (details.localPosition.dx / width).clamp(
                  0.05,
                  0.95,
                );
              });
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _FilteredCapturedImage(
                    capturedPath: widget.capturedPath,
                    colorFilter: widget.colorFilter,
                    cacheWidth: 900,
                  ),
                  ClipRect(
                    clipper: _HorizontalSplitClipper(fraction: _splitFraction),
                    child: _ReferenceImageWidget(reference: widget.reference!),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                      ),
                      child: const Text(
                        'Reference',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                      ),
                      child: const Text(
                        'Recreation',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: dividerX - 1.5,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 3, color: Colors.white),
                  ),
                  Positioned(
                    left: dividerX - 18,
                    top: (constraints.maxHeight / 2) - 18,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.compare_arrows_rounded,
                        color: AppColors.cameraBackground,
                        size: 20,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        child: Text(
                          'Drag slider to compare framing',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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

class _SideBySideView extends StatelessWidget {
  const _SideBySideView({
    required this.reference,
    required this.capturedPath,
    required this.colorFilter,
  });

  final ReferenceImage? reference;
  final String capturedPath;
  final ColorFilter? colorFilter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white12,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Text(
                  'Reference',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  child: reference != null
                      ? _ReferenceImageWidget(reference: reference!)
                      : Container(
                          color: Colors.white10,
                          alignment: Alignment.center,
                          child: const Text(
                            'None selected',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: const Text(
                  'Recreation',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  child: _FilteredCapturedImage(
                    capturedPath: capturedPath,
                    colorFilter: colorFilter,
                    cacheWidth: 800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReferenceImageWidget extends StatelessWidget {
  const _ReferenceImageWidget({required this.reference});

  final ReferenceImage reference;

  @override
  Widget build(BuildContext context) {
    if (reference.isAsset && reference.filePath.isEmpty) {
      return Image.asset(
        reference.assetPath!,
        fit: BoxFit.contain,
        cacheWidth: 800,
      );
    }
    return Image.file(
      File(reference.filePath),
      fit: BoxFit.contain,
      cacheWidth: 800,
      errorBuilder: (_, _, _) => reference.isAsset
          ? Image.asset(reference.assetPath!, fit: BoxFit.contain)
          : const Center(
              child: Icon(Icons.broken_image_outlined, color: Colors.white54),
            ),
    );
  }
}
