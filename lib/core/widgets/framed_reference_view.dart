import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/features/camera/domain/reference_framing.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';

/// Displays the reference image framed, scaled, offset, and flipped exactly as
/// it was positioned in the viewfinder — always opaque and true-color.
///
/// The widget fills its parent box (the shot frame). When the scaled reference
/// does not cover the whole box, a dimmed cover-crop backdrop prevents empty
/// dark side bands while the foreground reference stays crisp and full-opacity.
class FramedReferenceView extends StatelessWidget {
  const FramedReferenceView({
    super.key,
    required this.imagePath,
    required this.referenceAspectRatio,
    required this.framing,
    this.cacheWidth = 800,
    this.backgroundColor = AppColors.darkroomSheet,
  });

  final String imagePath;
  final double referenceAspectRatio;
  final ReferenceFramingSpec framing;
  final int? cacheWidth;
  final Color backgroundColor;

  bool get _isAsset => imagePath.startsWith('assets/');

  @override
  Widget build(BuildContext context) {
    if (imagePath.isEmpty) {
      return ColoredBox(color: backgroundColor, child: _errorFallback());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final frameSize = Size(constraints.maxWidth, constraints.maxHeight);
        if (frameSize.isEmpty) return const SizedBox.shrink();

        final placement = resolveReferenceFramePlacement(
          frameSize: frameSize,
          referenceAspectRatio: referenceAspectRatio,
          spec: framing,
        );

        return ClipRect(
          child: ColoredBox(
            color: backgroundColor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Dimmed cover backdrop keeps uncovered areas intentional.
                KeyedSubtree(
                  key: const Key('framed_reference_backdrop'),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImage(fit: BoxFit.cover),
                      const ColoredBox(color: Color(0x8C000000)),
                    ],
                  ),
                ),
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..translateByDouble(
                      placement.pixelOffset.dx,
                      placement.pixelOffset.dy,
                      0.0,
                      1.0,
                    )
                    ..scaleByDouble(
                      placement.scaleX,
                      placement.scale,
                      1.0,
                      1.0,
                    ),
                  child: Center(
                    child: OverflowBox(
                      minWidth: placement.fitRect.width,
                      maxWidth: placement.fitRect.width,
                      minHeight: placement.fitRect.height,
                      maxHeight: placement.fitRect.height,
                      alignment: Alignment.center,
                      child: SizedBox(
                        key: const Key('framed_reference_foreground'),
                        width: placement.fitRect.width,
                        height: placement.fitRect.height,
                        child: _buildImage(fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImage({required BoxFit fit}) {
    if (_isAsset) {
      return Image.asset(
        imagePath,
        fit: fit,
        cacheWidth: cacheWidth,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => _errorFallback(),
      );
    }
    return Image.file(
      File(imagePath),
      fit: fit,
      cacheWidth: cacheWidth,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => _errorFallback(),
    );
  }

  Widget _errorFallback() {
    return ColoredBox(
      color: backgroundColor,
      child: const Center(
        child: CameraSoftIcon(
          type: CameraSoftIconType.gallery,
          color: Colors.white38,
          size: 24,
        ),
      ),
    );
  }
}
