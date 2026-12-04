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
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/widgets/photo_filter_strip.dart';

/// Post-capture review, filter grading, and comparison studio screen.
///
/// Features:
/// - Interactive draggable "Split Wipe" comparison curtain.
/// - Clean "Side by Side" diptych, pinch-zoomable "Recreation", and "Reference" views.
/// - Live GPU-accelerated photographic filter presets with strength slider;
///   saving/sharing renders a filtered copy while keeping the raw capture untouched.
/// - Explicit "Export side-by-side comparison" so raw saves never bake in overlays.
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

class _ReviewScreenState extends ConsumerState<ReviewScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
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
    _tabController = TabController(length: 4, vsync: this, initialIndex: 1);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
                      ? 'Saved to device photos & Shotti gallery'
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

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final reference = cameraState.referenceImage;
    final activeFilter = _activeColorFilter;

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Scaffold(
        backgroundColor: AppColors.cameraBackground,
        appBar: AppBar(
          backgroundColor: AppColors.cameraBackground,
          foregroundColor: Colors.white,
          title: const Text(
            'Review Capture',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          leading: AppIconButton(
            icon: Icons.arrow_back_rounded,
            semanticLabel: 'Return to camera',
            foregroundColor: Colors.white,
            onPressed: () => context.pop(),
          ),
          actions: [
            AppIconButton(
              icon: Icons.share_outlined,
              semanticLabel: 'Share captured photo',
              tooltip: 'Share photo',
              foregroundColor: Colors.white,
              onPressed: _isSharing ? null : _handleShare,
            ),
            const SizedBox(width: AppTheme.space8),
          ],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppColors.coralVibrant,
            indicatorWeight: 2.5,
            dividerColor: AppColors.cameraDivider,
            tabs: const [
              Tab(text: 'Split Wipe'),
              Tab(text: 'Side by Side'),
              Tab(text: 'Recreation'),
              Tab(text: 'Reference'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.space12),
                  child: TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      // Tab 0: Interactive Before/After Split Curtain
                      _SplitWipeComparisonView(
                        reference: reference,
                        capturedPath: widget.capturedImagePath,
                        colorFilter: activeFilter,
                      ),
                      // Tab 1: Side by Side Diptych
                      _SideBySideView(
                        reference: reference,
                        capturedPath: widget.capturedImagePath,
                        colorFilter: activeFilter,
                      ),
                      // Tab 2: Pinch-zoomable Recreation
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                        child: InteractiveViewer(
                          minScale: 1.0,
                          maxScale: 3.5,
                          child: _FilteredCapturedImage(
                            capturedPath: widget.capturedImagePath,
                            colorFilter: activeFilter,
                          ),
                        ),
                      ),
                      // Tab 3: Pinch-zoomable Reference
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                        child: reference != null
                            ? InteractiveViewer(
                                minScale: 1.0,
                                maxScale: 3.5,
                                child: _ReferenceImageWidget(
                                  reference: reference,
                                ),
                              )
                            : const Center(
                                child: Text(
                                  'No reference was loaded for this capture.',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),

              // Post-Capture Filter Studio Strip
              PhotoFilterStrip(
                capturedImagePath: widget.capturedImagePath,
                selectedFilter: _selectedFilter,
                intensity: _filterIntensity,
                onFilterSelected: _onFilterSelected,
                onIntensityChanged: _onIntensityChanged,
              ),

              if (reference != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
                  ),
                  child: TextButton.icon(
                    onPressed: _isExporting
                        ? null
                        : () => _handleExportComparison(
                            reference.isAsset
                                ? reference.assetPath!
                                : reference.filePath,
                          ),
                    icon: _isExporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white70,
                            ),
                          )
                        : const Icon(
                            Icons.dashboard_customize_outlined,
                            size: 18,
                          ),
                    label: const Text('Export side-by-side comparison'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

              // Primary Decision Controls: Retake vs Save
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space20,
                  vertical: AppTheme.space12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (!_isSaved &&
                              widget.capturedImagePath.isNotEmpty) {
                            try {
                              final f = File(widget.capturedImagePath);
                              if (f.existsSync()) {
                                f.deleteSync();
                              }
                            } catch (_) {}
                          }
                          context.pop();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: const Text('Retake'),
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
                        label: _isSaved ? 'Saved to photos' : 'Save to photos',
                        icon: _isSaved
                            ? Icons.check_circle_rounded
                            : Icons.save_alt_rounded,
                        variant: AppButtonVariant.primary,
                        isLoading: _isSaving,
                        onPressed: _isSaved ? null : _handleSaveToGallery,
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
                  // Base: Captured Recreation (with live filter)
                  _FilteredCapturedImage(
                    capturedPath: widget.capturedPath,
                    colorFilter: widget.colorFilter,
                    cacheWidth: 900,
                  ),

                  // Clipped Top Layer: Reference
                  ClipRect(
                    clipper: _HorizontalSplitClipper(fraction: _splitFraction),
                    child: _ReferenceImageWidget(reference: widget.reference!),
                  ),

                  // Labels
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

                  // Draggable Studio Divider Curtain Handle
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

                  // Bottom hint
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
