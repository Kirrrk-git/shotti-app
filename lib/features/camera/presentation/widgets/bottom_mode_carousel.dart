import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

/// Bottom horizontal snapping Filter & Shutter carousel centered around the Shutter ring:
/// `[gallery]  ( [CENTER SHUTTER RING] )  [warm]  [kindred]  [crisp]  [mist]  [matte]  [mono]`.
///
/// Scrolling or tapping any filter circle glides and snaps it into the center Shutter ring
/// while showing the live camera stream through each filter swatch.
class BottomModeCarousel extends StatefulWidget {
  const BottomModeCarousel({
    super.key,
    required this.controller,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onCapturePressed,
    required this.isInitialized,
    required this.isCapturing,
    required this.countdownRemaining,
    required this.hasActiveGuide,
    required this.reference,
    required this.recentPhotoPath,
    required this.onGalleryTap,
  });

  final CameraController? controller;
  final PhotoFilterPreset selectedFilter;
  final ValueChanged<PhotoFilterPreset> onFilterChanged;
  final VoidCallback onCapturePressed;
  final bool isInitialized;
  final bool isCapturing;
  final int? countdownRemaining;
  final bool hasActiveGuide;
  final ReferenceImage? reference;
  final String? recentPhotoPath;
  final VoidCallback onGalleryTap;

  @override
  State<BottomModeCarousel> createState() => _BottomModeCarouselState();
}

class _BottomModeCarouselState extends State<BottomModeCarousel> {
  static const List<PhotoFilterPreset> _presets = PhotoFilterPreset.values;

  late PageController _pageController;
  double _lastViewportFraction = 0.235;
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentPageIndex = _pageForPreset(widget.selectedFilter);
    _pageController = PageController(
      initialPage: _currentPageIndex,
      viewportFraction: _lastViewportFraction,
    );
  }

  int _pageForPreset(PhotoFilterPreset preset) {
    final idx = _presets.indexOf(preset);
    return idx < 0 ? 0 : idx;
  }

  @override
  void didUpdateWidget(covariant BottomModeCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetIndex = _pageForPreset(widget.selectedFilter);
    if (targetIndex != _currentPageIndex && _pageController.hasClients) {
      _currentPageIndex = targetIndex;
      _pageController.animateToPage(
        targetIndex,
        duration: AppMotion.resolveDuration(context, AppMotion.transition),
        curve: AppMotion.easeOutExpo,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _ensureViewportFraction(double fraction) {
    if ((fraction - _lastViewportFraction).abs() < 0.002) return;
    final page = _pageController.hasClients
        ? (_pageController.page?.round() ?? _currentPageIndex)
        : _currentPageIndex;
    _lastViewportFraction = fraction;
    final old = _pageController;
    _pageController = PageController(
      initialPage: page,
      viewportFraction: fraction,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  String _labelForPreset(PhotoFilterPreset preset) {
    return switch (preset) {
      PhotoFilterPreset.original => 'camera',
      PhotoFilterPreset.warmFilm => 'warm',
      PhotoFilterPreset.kindredGlow => 'kindred',
      PhotoFilterPreset.crispEditorial => 'crisp',
      PhotoFilterPreset.coolMist => 'mist',
      PhotoFilterPreset.softMatte => 'matte',
      PhotoFilterPreset.bwStudio => 'mono',
    };
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final step = (width * 0.235).clamp(84.0, 96.0);
        final fraction = (step / width).clamp(0.18, 0.35);
        _ensureViewportFraction(fraction);

        final canCapture = widget.isInitialized && !widget.isCapturing;
        final isCountingDown = widget.countdownRemaining != null;
        final ringColor = isCountingDown
            ? AppColors.coralVibrant
            : !canCapture
            ? Colors.white38
            : widget.hasActiveGuide
            ? AppColors.lavender400
            : AppColors.studioMint;

        return SizedBox(
          width: width,
          height: 108,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 1. Snapping Filter & Camera Carousel
              PageView.builder(
                controller: _pageController,
                itemCount: _presets.length,
                physics: const PageScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                onPageChanged: (index) {
                  if (_currentPageIndex == index) return;
                  _currentPageIndex = index;
                  HapticFeedback.selectionClick();
                  widget.onFilterChanged(_presets[index]);
                },
                itemBuilder: (context, index) {
                  final preset = _presets[index];
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      final page = _pageController.hasClients
                          ? (_pageController.page ??
                                _currentPageIndex.toDouble())
                          : _currentPageIndex.toDouble();
                      final dist = (page - index).abs().clamp(0.0, 1.0);
                      final centerWeight = 1.0 - dist;
                      final orbSize = lerpDouble(58.0, 68.0, centerWeight)!;
                      final isSnapped = dist < 0.25;

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 82,
                            child: Center(
                              child: GestureDetector(
                                key: Key('camera_filter_${preset.id}'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (isSnapped) {
                                    if (canCapture || isCountingDown) {
                                      HapticFeedback.selectionClick();
                                      widget.onCapturePressed();
                                    }
                                  } else {
                                    HapticFeedback.selectionClick();
                                    _pageController.animateToPage(
                                      index,
                                      duration: AppMotion.resolveDuration(
                                        context,
                                        AppMotion.transition,
                                      ),
                                      curve: AppMotion.easeOutExpo,
                                    );
                                  }
                                },
                                child: SizedBox(
                                  width: orbSize,
                                  height: orbSize,
                                  child: _buildFilterOrb(
                                    preset: preset,
                                    isSnapped: isSnapped,
                                    canCapture: canCapture,
                                    isCountingDown: isCountingDown,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _labelForPreset(preset),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: isSnapped ? Colors.white : Colors.white54,
                              fontSize: 11.5,
                              fontWeight: isSnapped
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

              // 2. Bigger Gallery circle shifted cleanly further left of `camera`
              AnimatedBuilder(
                animation: _pageController,
                builder: (context, _) {
                  final page = _pageController.hasClients
                      ? (_pageController.page ?? _currentPageIndex.toDouble())
                      : _currentPageIndex.toDouble();
                  final dx = (-1.14 - page) * step;
                  final opacity = (1.0 - page * 1.15).clamp(0.0, 1.0);
                  if (opacity <= 0.01) return const SizedBox.shrink();

                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Opacity(
                      opacity: opacity,
                      child: IgnorePointer(
                        ignoring: opacity < 0.35,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 82,
                              child: Center(
                                child: _GalleryCircleTile(
                                  reference: widget.reference,
                                  recentPhotoPath: widget.recentPhotoPath,
                                  onTap: widget.onGalleryTap,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'gallery',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: widget.reference != null
                                    ? Colors.white
                                    : Colors.white54,
                                fontSize: 11.5,
                                fontWeight: widget.reference != null
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // 3. Stationary Center Colored Shutter Ring (strictly hollow stroke — no shadow bleed over filters)
              IgnorePointer(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.state,
                      ),
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: ringColor, width: 3.6),
                      ),
                    ),
                    const SizedBox(height: 19),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterOrb({
    required PhotoFilterPreset preset,
    required bool isSnapped,
    required bool canCapture,
    required bool isCountingDown,
  }) {
    if (isSnapped && widget.isCapturing) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),
      );
    }

    if (isSnapped && isCountingDown) {
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.coralVibrant,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            '${widget.countdownRemaining}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
      );
    }

    if (preset == PhotoFilterPreset.original) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: canCapture ? Colors.white : Colors.white24,
          shape: BoxShape.circle,
        ),
      );
    }

    final colorFilter = preset.toColorFilter(1.0);
    Widget preview = _LiveCameraFilterPreview(
      controller: widget.controller,
      isInitialized: widget.isInitialized,
    );
    if (colorFilter != null) {
      preview = ColorFiltered(colorFilter: colorFilter, child: preview);
    }

    return ClipOval(
      child: ColoredBox(
        color: AppColors.cameraSurfaceElevated,
        child: RepaintBoundary(child: preview),
      ),
    );
  }
}

/// Renders the live hardware camera feed inside each circular filter swatch without stretching.
class _LiveCameraFilterPreview extends StatelessWidget {
  const _LiveCameraFilterPreview({
    required this.controller,
    required this.isInitialized,
  });

  final CameraController? controller;
  final bool isInitialized;

  @override
  Widget build(BuildContext context) {
    final activeController = controller;
    if (!isInitialized ||
        activeController == null ||
        !activeController.value.isInitialized ||
        activeController.value.previewSize == null) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3E3B46), Color(0xFF212029)],
          ),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.lens_blur_rounded,
          color: Colors.white60,
          size: 22,
        ),
      );
    }

    final rawRatio = activeController.value.aspectRatio;
    final portraitRatio = rawRatio <= 0.0
        ? (9.0 / 16.0)
        : (rawRatio > 1.0 ? (1.0 / rawRatio) : rawRatio);

    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment.center,
            child: SizedBox(
              width: 120 * portraitRatio,
              height: 120,
              child: CameraPreview(activeController),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thick dark-padded gallery thumbnail circle matching the left carousel slot.
class _GalleryCircleTile extends StatelessWidget {
  const _GalleryCircleTile({
    required this.reference,
    required this.recentPhotoPath,
    required this.onTap,
  });

  final ReferenceImage? reference;
  final String? recentPhotoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasRef = reference != null;
    final hasRecentPath =
        recentPhotoPath != null && recentPhotoPath!.isNotEmpty;
    final isRecentAsset =
        hasRecentPath && recentPhotoPath!.startsWith('assets/');
    final hasRecentFile =
        !hasRef &&
        hasRecentPath &&
        !isRecentAsset &&
        File(recentPhotoPath!).existsSync();
    final hasRecentAsset = !hasRef && isRecentAsset;

    return Semantics(
      button: true,
      label: hasRef ? 'Manage active guide or gallery' : 'Open gallery',
      child: GestureDetector(
        key: const Key('camera_gallery_button'),
        onTap: onTap,
        child: Container(
          width: 66,
          height: 66,
          padding: const EdgeInsets.all(8.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF222226),
            border: hasRef
                ? Border.all(
                    color: AppColors.lavender400.withValues(alpha: 0.85),
                    width: 1.5,
                  )
                : null,
          ),
          child: ClipOval(
            child: ColoredBox(
              color: AppColors.cameraSurfaceElevated,
              child: hasRef
                  ? _buildRefImage(reference!)
                  : hasRecentFile
                  ? Image.file(
                      File(recentPhotoPath!),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.photo_library_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    )
                  : hasRecentAsset
                  ? Image.asset(
                      recentPhotoPath!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.photo_library_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    )
                  : const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRefImage(ReferenceImage ref) {
    if (ref.isAsset && ref.filePath.isEmpty) {
      return Image.asset(
        ref.assetPath!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 160,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.photo_outlined, color: Colors.white70, size: 18),
      );
    }
    return Image.file(
      File(ref.filePath),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      cacheWidth: 160,
      errorBuilder: (_, _, _) => ref.isAsset
          ? Image.asset(
              ref.assetPath!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            )
          : const Icon(Icons.photo_outlined, color: Colors.white70, size: 18),
    );
  }
}
