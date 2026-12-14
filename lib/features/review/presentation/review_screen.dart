import 'dart:io';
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
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/in_camera_reference_tray.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/widgets/photo_filter_strip.dart';

enum _ReviewMode {
  split('Split'),
  sideBySide('Side'),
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
    this.isUnsavedCapture = true,
  });

  final String capturedImagePath;
  final PhotoFilterPreset initialFilter;
  final bool isUnsavedCapture;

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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Save your pair first, then post it in Friends Circle.'),
      ),
    );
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
    final bool hadReference = cameraState.referenceImage != null;
    if (success && hadReference) {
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
                      ? (hadReference
                            ? 'Saved to device Photos & Shotti Vault'
                            : 'Saved to device Photos')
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

  Future<void> _openMoreActionsSheet(ReferenceImage? reference) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Compare & Export',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (reference != null)
                  _DarkroomActionTile(
                    key: Key(
                      _isSaved
                          ? 'review_post_save_export_button'
                          : 'review_export_diptych_button',
                    ),
                    icon: Icons.dashboard_customize_outlined,
                    title: 'Export Diptych',
                    subtitle: 'Create a side-by-side comparison print',
                    isBusy: _isExporting,
                    onTap: _isExporting
                        ? null
                        : () {
                            Navigator.of(sheetCtx).pop();
                            _handleExportComparison(
                              _referenceSourcePath(reference),
                            );
                          },
                  ),
                _DarkroomActionTile(
                  key: const Key('review_share_photo_button'),
                  icon: Icons.ios_share_rounded,
                  title: 'Share Photo',
                  subtitle: 'Send your captured frame',
                  isBusy: _isSharing,
                  onTap: _isSharing
                      ? null
                      : () {
                          Navigator.of(sheetCtx).pop();
                          _handleShare();
                        },
                ),
                if (_isSaved)
                  _DarkroomActionTile(
                    key: const Key('review_share_to_circle_button'),
                    icon: Icons.people_outline_rounded,
                    title: 'Share to Friends Circle',
                    subtitle: 'Post this recreation pair to Together',
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      _shareToCircle();
                    },
                  ),
              ],
            ),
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

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF09090B),
        body: SafeArea(
          child: Column(
            children: [
              // Calm darkroom top bar: 3 controls total (Back · Sliding Glass Mode · More)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Row(
                  children: [
                    _DarkGlassCircleButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Return to camera',
                      tooltip: 'Back',
                      onPressed: _popSafely,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 256),
                          child: LiquidRubberSwitcher<_ReviewMode>(
                            darkMode: true,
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
                                semanticLabel: 'Side by side comparison view',
                              ),
                              LiquidSegmentItem(
                                key: Key('review_mode_photo'),
                                value: _ReviewMode.photo,
                                label: 'Photo',
                                semanticLabel: 'Photo comparison view',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _DarkGlassCircleButton(
                      key: const Key('review_more_actions_button'),
                      icon: Icons.more_horiz_rounded,
                      semanticLabel: 'Export and share options',
                      tooltip: 'Export & Share',
                      isBusy: _isExporting || _isSharing,
                      onPressed: () => _openMoreActionsSheet(reference),
                    ),
                  ],
                ),
              ),

              // Dominant edge-to-edge darkroom comparison stage (~84% viewport)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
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
                          borderRadius: BorderRadius.circular(24),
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
                                child: _DarkGlassMicroTag(
                                  text: _showReferenceInPhotoMode
                                      ? 'VIEW SHOT'
                                      : 'VIEW REF',
                                  minTouchHeight: AppTheme.minTouchTarget,
                                  accentPink: true,
                                ),
                              ),
                            ),
                          ),
                      ],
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

              // Subtle prompt to pair a solo photo with a reference guide
              if (reference == null && !_isSaved)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: AppColors.cameraSurfaceElevated.withValues(
                        alpha: 0.90,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.layers_outlined,
                          size: 16,
                          color: AppColors.blush,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Solo photo · Attach a guide to pair in Vault',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SpringPressable(
                          key: const Key('review_attach_reference_button'),
                          pressedScale: 0.95,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            InCameraReferenceTray.show(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Attach',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Single calm bottom floating dock (Retake · Save · Tone)
              if (!_isSaved)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Row(
                    children: [
                      _DarkGlassCircleButton(
                        key: const Key('review_retake_button'),
                        icon: Icons.refresh_rounded,
                        semanticLabel: 'Retake',
                        tooltip: 'Retake',
                        onPressed: () async {
                          if (widget.isUnsavedCapture &&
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
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppButton(
                          key: const Key('review_save_button'),
                          label: reference != null ? 'Save Pair' : 'Save Photo',
                          icon: Icons.save_alt_rounded,
                          variant: AppButtonVariant.primary,
                          isLoading: _isSaving,
                          isFullWidth: true,
                          onPressed: _handleSaveToGallery,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _DarkGlassCircleButton(
                        key: const Key('review_tone_toggle_button'),
                        icon: Icons.tune_rounded,
                        semanticLabel: hasNonOriginalTone
                            ? 'Tone: ${_selectedFilter.label}'
                            : 'Tone',
                        tooltip: 'Tone',
                        isActive: _isToneDrawerOpen || hasNonOriginalTone,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _isToneDrawerOpen = !_isToneDrawerOpen,
                          );
                        },
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  key: const Key('review_post_save_actions'),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          key: const Key('review_shoot_another_button'),
                          label: 'Shoot Another',
                          icon: Icons.camera_alt_outlined,
                          variant: AppButtonVariant.secondary,
                          onPressed: _popSafely,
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

class _DarkGlassCircleButton extends StatelessWidget {
  const _DarkGlassCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
    this.isBusy = false,
  });

  final IconData icon;
  final String semanticLabel;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isActive;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isActive,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: SpringPressable(
          pressedScale: 0.92,
          onTap: isBusy ? null : onPressed,
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: AnimatedContainer(
                duration: AppMotion.resolveDuration(context, AppMotion.state),
                width: AppTheme.minTouchTarget,
                height: AppTheme.minTouchTarget,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? AppColors.primary.withValues(alpha: 0.28)
                      : const Color(0xA618171D),
                  border: Border.all(
                    color: isActive
                        ? AppColors.clayHighlight.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.16),
                    width: isActive ? 1.2 : 0.7,
                  ),
                ),
                alignment: Alignment.center,
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        icon,
                        size: 21,
                        color: isActive ? AppColors.blush : Colors.white,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkGlassMicroTag extends StatelessWidget {
  const _DarkGlassMicroTag({
    required this.text,
    this.accentPink = false,
    this.minTouchHeight,
  });

  final String text;
  final bool accentPink;
  final double? minTouchHeight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          constraints: minTouchHeight != null
              ? BoxConstraints(minHeight: minTouchHeight!)
              : const BoxConstraints(),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accentPink
                ? AppColors.primary.withValues(alpha: 0.78)
                : const Color(0x99121116),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.20),
              width: 0.6,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: AppTypography.monoTelemetry(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkroomActionTile extends StatelessWidget {
  const _DarkroomActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isBusy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SpringPressable(
        pressedScale: 0.98,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
              width: 0.7,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(icon, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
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
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.white54,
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
  bool _isDraggingSplit = false;

  @override
  Widget build(BuildContext context) {
    if (widget.reference == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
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
        final bool reduceMotion = AppMotion.reduceMotion(context);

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
              borderRadius: BorderRadius.circular(24),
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
                    child: AnimatedOpacity(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.press,
                      ),
                      opacity: _isDraggingSplit ? 0.25 : 1.0,
                      child: const _DarkGlassMicroTag(text: 'REF'),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: AnimatedOpacity(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.press,
                      ),
                      opacity: _isDraggingSplit ? 0.25 : 1.0,
                      child: const _DarkGlassMicroTag(
                        text: 'SHOT',
                        accentPink: true,
                      ),
                    ),
                  ),
                  Positioned(
                    left: dividerX - 0.75,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 1.5,
                      color: Colors.white.withValues(alpha: 0.90),
                    ),
                  ),
                  Positioned(
                    left: dividerX - 25,
                    top: (constraints.maxHeight / 2) - 25,
                    child: AnimatedScale(
                      scale: (_isDraggingSplit && !reduceMotion) ? 1.12 : 1.0,
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.press,
                      ),
                      curve: AppMotion.easeOutExpo,
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 0.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 30,
                          height: 30,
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
                            color: Color(0xFF09090B),
                            size: 18,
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (reference != null)
                  _ReferenceImageWidget(reference: reference!)
                else
                  Container(
                    color: Colors.white10,
                    alignment: Alignment.center,
                    child: const Text(
                      'None selected',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ),
                const Positioned(
                  top: 10,
                  left: 10,
                  child: _DarkGlassMicroTag(text: 'Reference'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _FilteredCapturedImage(
                  capturedPath: capturedPath,
                  colorFilter: colorFilter,
                  cacheWidth: 800,
                ),
                const Positioned(
                  top: 10,
                  left: 10,
                  child: _DarkGlassMicroTag(
                    text: 'Recreation',
                    accentPink: true,
                  ),
                ),
              ],
            ),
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
