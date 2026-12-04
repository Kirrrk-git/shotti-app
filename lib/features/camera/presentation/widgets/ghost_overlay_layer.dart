import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/data/image_contour_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// Ghost / Outline overlay layer rendering above the live camera viewfinder.
///
/// Remains strictly isolated from raw camera captures (`takePicture()`).
class GhostOverlayLayer extends StatefulWidget {
  const GhostOverlayLayer({
    super.key,
    required this.reference,
    required this.transform,
    required this.onOffsetDelta,
    required this.onScaleChanged,
    this.onDragActiveChanged,
    this.onRemoveZoneHoverChanged,
    this.onDragEnded,
    this.comparisonResult,
    this.referencePose,
    this.isPeekingLive = false,
  });

  final ReferenceImage reference;
  final OverlayTransform transform;
  final void Function(Offset delta, Size containerSize) onOffsetDelta;
  final ValueChanged<double> onScaleChanged;
  final ValueChanged<bool>? onDragActiveChanged;
  final ValueChanged<bool>? onRemoveZoneHoverChanged;
  final ValueChanged<bool>? onDragEnded;
  final PoseComparisonResult? comparisonResult;
  final PoseFrame? referencePose;
  final bool isPeekingLive;

  @override
  State<GhostOverlayLayer> createState() => _GhostOverlayLayerState();
}

class _GhostOverlayLayerState extends State<GhostOverlayLayer> {
  double _baseScale = 1.0;
  bool _isAdjusting = false;
  bool _dragThresholdReached = false;
  bool _isOverRemoveZone = false;
  double _dragTravelDistance = 0.0;
  Uint8List? _outlineStencilBytes;
  String? _loadedReferenceKey;
  OverlayDisplayMode? _lastLoadedMode;

  @override
  void initState() {
    super.initState();
    _loadOverlayData();
  }

  @override
  void didUpdateWidget(GhostOverlayLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reference.id != widget.reference.id) {
      _baseScale = widget.transform.scale;
      _isAdjusting = false;
      _dragThresholdReached = false;
      _isOverRemoveZone = false;
      _dragTravelDistance = 0.0;
    }
    if (oldWidget.reference.id != widget.reference.id ||
        oldWidget.reference.filePath != widget.reference.filePath ||
        oldWidget.reference.assetPath != widget.reference.assetPath ||
        oldWidget.transform.displayMode != widget.transform.displayMode ||
        oldWidget.referencePose != widget.referencePose) {
      if (oldWidget.reference.id != widget.reference.id ||
          oldWidget.reference.filePath != widget.reference.filePath ||
          oldWidget.reference.assetPath != widget.reference.assetPath) {
        _outlineStencilBytes = null;
      }
      _loadOverlayData();
    }
  }

  Rect? _calculateSubjectBounds(PoseFrame? pose) {
    if (pose == null || pose.landmarks.isEmpty) return null;
    double minX = 1.0, minY = 1.0, maxX = 0.0, maxY = 0.0;
    int confidentCount = 0;
    for (final lm in pose.landmarks.values) {
      if (lm.isConfident(0.40)) {
        minX = math.min(minX, lm.x);
        maxX = math.max(maxX, lm.x);
        minY = math.min(minY, lm.y);
        maxY = math.max(maxY, lm.y);
        confidentCount++;
      }
    }
    if (confidentCount < 3) return null;
    final padX = (maxX - minX) * 0.18;
    final padY = (maxY - minY) * 0.12;
    return Rect.fromLTRB(
      (minX - padX).clamp(0.0, 1.0),
      (minY - padY).clamp(0.0, 1.0),
      (maxX + padX).clamp(0.0, 1.0),
      (maxY + padY).clamp(0.0, 1.0),
    );
  }

  Future<void> _loadOverlayData() async {
    final subjectBounds = _calculateSubjectBounds(widget.referencePose);
    final boundsKey = subjectBounds != null
        ? '_${subjectBounds.left.toStringAsFixed(2)}_${subjectBounds.top.toStringAsFixed(2)}_${subjectBounds.right.toStringAsFixed(2)}_${subjectBounds.bottom.toStringAsFixed(2)}'
        : '';
    final key =
        '${widget.reference.filePath.isNotEmpty ? widget.reference.filePath : (widget.reference.assetPath ?? widget.reference.id)}$boundsKey';
    final mode = widget.transform.displayMode;

    if (key == _loadedReferenceKey && mode == _lastLoadedMode) return;
    _loadedReferenceKey = key;
    _lastLoadedMode = mode;

    final filePath = widget.reference.filePath.isNotEmpty
        ? widget.reference.filePath
        : null;
    final assetPath = widget.reference.assetPath;

    if (mode == OverlayDisplayMode.outline) {
      final stencil = await ImageContourService.extractOutlineStencil(
        filePath: filePath,
        assetPath: assetPath,
        subjectBounds: subjectBounds,
      );
      if (mounted) {
        setState(() {
          _outlineStencilBytes = stencil;
        });
      }
    }
  }

  Color _getOutlineColor(PoseComparisonResult? result) {
    if (result == null) return AppColors.ghostInk;
    if (result.isReady || result.state == PoseSimilarityState.aligned) {
      return AppColors.studioMint;
    }
    if (result.state == PoseSimilarityState.aligning) {
      return AppColors.sunbeam;
    }
    return AppColors.ghostInk;
  }

  @override
  Widget build(BuildContext context) {
    final transform = widget.transform;
    final reference = widget.reference;

    if (!transform.isVisible) {
      return const SizedBox.shrink();
    }

    final outlineColor = _getOutlineColor(widget.comparisonResult);

    return AnimatedOpacity(
      opacity: widget.isPeekingLive ? 0.0 : 1.0,
      duration: AppMotion.resolveDuration(context, AppMotion.press),
      curve: Curves.easeOut,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final containerSize = Size(
            constraints.maxWidth,
            constraints.maxHeight,
          );

          final refAspect = reference.aspectRatio > 0
              ? reference.aspectRatio
              : 1.0;
          final viewAspect = containerSize.width > 0 && containerSize.height > 0
              ? containerSize.width / containerSize.height
              : refAspect;
          final double fitWidth;
          final double fitHeight;
          if (viewAspect > refAspect) {
            fitHeight = containerSize.height;
            fitWidth = fitHeight * refAspect;
          } else {
            fitWidth = containerSize.width;
            fitHeight = fitWidth / refAspect;
          }

          final pixelOffset = Offset(
            transform.normalizedOffset.dx * (containerSize.width / 2),
            transform.normalizedOffset.dy * (containerSize.height / 2),
          );

          Widget overlayVisual;
          switch (transform.displayMode) {
            case OverlayDisplayMode.ghost:
              overlayVisual = Opacity(
                opacity: transform.opacity.clamp(0.05, 1.0),
                child: _buildReferenceVisual(reference),
              );
              break;

            case OverlayDisplayMode.outline:
              overlayVisual = Stack(
                fit: StackFit.expand,
                children: [
                  if (_outlineStencilBytes != null)
                    Opacity(
                      opacity: transform.opacity.clamp(0.2, 1.0),
                      child: Image.memory(
                        _outlineStencilBytes!,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        color: outlineColor,
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    )
                  else
                    Opacity(
                      opacity: transform.opacity.clamp(0.15, 0.85),
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          0.33,
                          0.33,
                          0.33,
                          0,
                          40,
                          0.33,
                          0.33,
                          0.33,
                          0,
                          40,
                          0.33,
                          0.33,
                          0.33,
                          0,
                          40,
                          0,
                          0,
                          0,
                          0.65,
                          0,
                        ]),
                        child: _buildReferenceVisual(reference),
                      ),
                    ),
                ],
              );
              break;
          }

          final content = Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(pixelOffset.dx, pixelOffset.dy, 0.0, 1.0)
              ..scaleByDouble(
                (transform.isFlippedHorizontally ? -1.0 : 1.0) *
                    transform.scale,
                transform.scale,
                1.0,
                1.0,
              ),
            child: Center(
              child: SizedBox(
                width: fitWidth,
                height: fitHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    overlayVisual,
                    if (_isAdjusting && !transform.isLocked)
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _ActiveTransformFramePainter(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );

          if (transform.isLocked || widget.isPeekingLive) {
            return IgnorePointer(child: content);
          }

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onScaleStart: (_) {
              _baseScale = widget.transform.scale;
              _dragThresholdReached = false;
              _isOverRemoveZone = false;
              _dragTravelDistance = 0.0;
              setState(() => _isAdjusting = true);
            },
            onScaleUpdate: (details) {
              if (details.scale != 1.0) {
                final targetScale = (_baseScale * details.scale).clamp(
                  OverlayTransform.minScale,
                  OverlayTransform.maxScale,
                );
                widget.onScaleChanged(targetScale);
              }
              if (details.focalPointDelta != Offset.zero) {
                widget.onOffsetDelta(details.focalPointDelta, containerSize);
              }

              if (details.pointerCount == 1) {
                _dragTravelDistance += details.focalPointDelta.distance;
                if (!_dragThresholdReached && _dragTravelDistance >= 6.0) {
                  _dragThresholdReached = true;
                  widget.onDragActiveChanged?.call(true);
                }
                if (_dragThresholdReached) {
                  final centerX = containerSize.width / 2;
                  final inZone =
                      (details.localFocalPoint.dx - centerX).abs() <= 96.0 &&
                      details.localFocalPoint.dy >= containerSize.height - 96.0;
                  if (inZone != _isOverRemoveZone) {
                    setState(() => _isOverRemoveZone = inZone);
                    widget.onRemoveZoneHoverChanged?.call(inZone);
                  }
                }
              } else if (_isOverRemoveZone) {
                setState(() => _isOverRemoveZone = false);
                widget.onRemoveZoneHoverChanged?.call(false);
              }
            },
            onScaleEnd: (_) {
              final shouldRemove = _isOverRemoveZone;
              _dragThresholdReached = false;
              _dragTravelDistance = 0.0;
              if (mounted) {
                setState(() {
                  _isAdjusting = false;
                  _isOverRemoveZone = false;
                });
              }
              widget.onRemoveZoneHoverChanged?.call(false);
              widget.onDragActiveChanged?.call(false);
              widget.onDragEnded?.call(shouldRemove);
            },
            child: AnimatedOpacity(
              opacity: _isOverRemoveZone ? 0.52 : 1.0,
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              child: AnimatedScale(
                scale: _isOverRemoveZone ? 0.86 : 1.0,
                duration: AppMotion.resolveDuration(context, AppMotion.state),
                curve: AppMotion.easeOutExpo,
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReferenceVisual(ReferenceImage reference) {
    if (reference.isAsset) {
      return Image.asset(
        reference.assetPath!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    }
    return Image.file(
      File(reference.filePath),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      color: Colors.black45,
      alignment: Alignment.center,
      child: const Text(
        'Reference unavailable',
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}

class _ActiveTransformFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.coralVibrant.withValues(alpha: 0.9)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 18.0;
    canvas.drawLine(Offset.zero, const Offset(len, 0), paint);
    canvas.drawLine(Offset.zero, const Offset(0, len), paint);

    canvas.drawLine(Offset(size.width, 0), Offset(size.width - len, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), paint);

    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(0, size.height - len),
      paint,
    );

    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - len, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
