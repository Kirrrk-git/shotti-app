import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/data/image_contour_service.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_comparison_result.dart';
import 'package:shotti_app/features/pose_guidance/domain/pose_landmark.dart';

/// Ghost / Outline / Split overlay layer rendering above the live camera viewfinder.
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
    this.comparisonResult,
    this.referencePose,
    this.isPeekingLive = false,
    this.coverFill = false,
  });

  final ReferenceImage reference;
  final OverlayTransform transform;
  final void Function(Offset delta, Size containerSize) onOffsetDelta;
  final ValueChanged<double> onScaleChanged;
  final ValueChanged<bool>? onDragActiveChanged;
  final PoseComparisonResult? comparisonResult;
  final PoseFrame? referencePose;
  final bool isPeekingLive;
  final bool coverFill;

  @override
  State<GhostOverlayLayer> createState() => _GhostOverlayLayerState();
}

class _GhostOverlayLayerState extends State<GhostOverlayLayer> {
  double _baseScale = 1.0;
  double _splitFraction = 0.5;
  bool _isAdjusting = false;
  bool _dragNotificationSent = false;
  double _dragTravelDistance = 0.0;
  Uint8List? _outlineStencilBytes;
  String? _loadedReferenceKey;
  OverlayDisplayMode? _lastLoadedMode;
  bool _isExtractingOutline = false;
  int _outlineRequestId = 0;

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
      _splitFraction = 0.5;
      _isAdjusting = false;
      _dragNotificationSent = false;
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
        _isExtractingOutline = false;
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
      final int requestId = ++_outlineRequestId;
      if (_outlineStencilBytes == null && mounted) {
        setState(() => _isExtractingOutline = true);
      }
      try {
        final stencil = await ImageContourService.extractOutlineStencil(
          filePath: filePath,
          assetPath: assetPath,
          subjectBounds: subjectBounds,
        );
        if (mounted && requestId == _outlineRequestId) {
          setState(() {
            _outlineStencilBytes = stencil;
            _isExtractingOutline = false;
          });
        }
      } finally {
        if (mounted && requestId == _outlineRequestId && _isExtractingOutline) {
          setState(() => _isExtractingOutline = false);
        }
      }
    } else if (_isExtractingOutline && mounted) {
      setState(() => _isExtractingOutline = false);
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
          if (widget.coverFill) {
            if (viewAspect > refAspect) {
              fitWidth = containerSize.width;
              fitHeight = fitWidth / refAspect;
            } else {
              fitHeight = containerSize.height;
              fitWidth = fitHeight * refAspect;
            }
          } else {
            if (viewAspect > refAspect) {
              fitHeight = containerSize.height;
              fitWidth = fitHeight * refAspect;
            } else {
              fitWidth = containerSize.width;
              fitHeight = fitWidth / refAspect;
            }
          }

          final pixelOffset = Offset(
            transform.normalizedOffset.dx * (containerSize.width / 2),
            transform.normalizedOffset.dy * (containerSize.height / 2),
          );

          final Widget overlayVisual = switch (transform.displayMode) {
            OverlayDisplayMode.ghost => Opacity(
              opacity: transform.opacity.clamp(0.05, 1.0),
              child: _buildReferenceVisual(reference),
            ),
            OverlayDisplayMode.split => _buildReferenceVisual(reference),
            OverlayDisplayMode.outline => Stack(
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
                if (_isExtractingOutline && !widget.isPeekingLive)
                  IgnorePointer(
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            color: AppColors.darkroomScrim,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Tracing outline',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          };

          final transformedContent = Transform(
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
              child: OverflowBox(
                minWidth: fitWidth,
                maxWidth: fitWidth,
                minHeight: fitHeight,
                maxHeight: fitHeight,
                alignment: Alignment.center,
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
            ),
          );

          final Widget clippedContent =
              transform.displayMode == OverlayDisplayMode.split
              ? ClipRect(
                  clipper: _LiveSplitClipper(fraction: _splitFraction),
                  child: transformedContent,
                )
              : ClipRect(child: transformedContent);

          Widget guideLayer;
          if (transform.isLocked || widget.isPeekingLive) {
            guideLayer = IgnorePointer(child: clippedContent);
          } else {
            guideLayer = GestureDetector(
              behavior: HitTestBehavior.translucent,
              onScaleStart: (_) {
                _baseScale = widget.transform.scale;
                _dragNotificationSent = false;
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
                  if (!_dragNotificationSent && _dragTravelDistance >= 6.0) {
                    _dragNotificationSent = true;
                    widget.onDragActiveChanged?.call(true);
                  }
                }
              },
              onScaleEnd: (_) {
                _dragNotificationSent = false;
                _dragTravelDistance = 0.0;
                if (mounted) {
                  setState(() => _isAdjusting = false);
                }
                widget.onDragActiveChanged?.call(false);
              },
              child: clippedContent,
            );
          }

          if (transform.displayMode != OverlayDisplayMode.split) {
            return guideLayer;
          }

          final dividerX = (containerSize.width * _splitFraction).clamp(
            24.0,
            math.max(24.0, containerSize.width - 24.0),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              guideLayer,
              IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: dividerX - 1.0,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2.0,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.isPeekingLive)
                Positioned(
                  left: dividerX - 24,
                  top: (containerSize.height / 2) - 24,
                  child: Semantics(
                    slider: true,
                    label: 'Live split guide divider',
                    value:
                        '${(_splitFraction * 100).round()}% reference visible',
                    child: GestureDetector(
                      key: const Key('camera_split_divider_handle'),
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        if (containerSize.width <= 0) return;
                        setState(() {
                          _splitFraction =
                              (_splitFraction +
                                      details.delta.dx / containerSize.width)
                                  .clamp(0.15, 0.85);
                        });
                      },
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 22,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.darkroomPorcelain,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 10,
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
                    ),
                  ),
                ),
            ],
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

class _LiveSplitClipper extends CustomClipper<Rect> {
  const _LiveSplitClipper({required this.fraction});

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * fraction, size.height);
  }

  @override
  bool shouldReclip(covariant _LiveSplitClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}

class _ActiveTransformFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.90)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const len = 18.0;
    const curve = 8.0;
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, curve)
        ..quadraticBezierTo(0, 0, curve, 0)
        ..lineTo(len, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - curve, 0)
        ..quadraticBezierTo(size.width, 0, size.width, curve)
        ..lineTo(size.width, len),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - curve)
        ..quadraticBezierTo(0, size.height, curve, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - curve, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - curve,
        )
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
