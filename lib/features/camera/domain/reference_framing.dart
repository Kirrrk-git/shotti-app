import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';

/// Viewing-mode snapshot of how the reference sat inside the viewfinder frame.
///
/// Intentionally excludes opacity and display-mode styling: review previews and
/// comparison exports always render the crisp, true-color reference.
@immutable
class ReferenceFramingSpec {
  const ReferenceFramingSpec({
    this.scale = OverlayTransform.defaultScale,
    this.normalizedOffset = Offset.zero,
    this.isFlippedHorizontally = false,
    this.coverFill = true,
  });

  static const ReferenceFramingSpec initial = ReferenceFramingSpec();

  final double scale;
  final Offset normalizedOffset;
  final bool isFlippedHorizontally;

  /// Whether the reference covered the viewfinder frame (Match Ref/Auto) instead
  /// of fitting inside it with transparent space around it.
  final bool coverFill;

  factory ReferenceFramingSpec.fromOverlay(
    OverlayTransform transform, {
    required bool coverFill,
  }) {
    return ReferenceFramingSpec(
      scale: transform.scale,
      normalizedOffset: transform.normalizedOffset,
      isFlippedHorizontally: transform.isFlippedHorizontally,
      coverFill: coverFill,
    );
  }

  ReferenceFramingSpec copyWith({
    double? scale,
    Offset? normalizedOffset,
    bool? isFlippedHorizontally,
    bool? coverFill,
  }) {
    return ReferenceFramingSpec(
      scale: scale ?? this.scale,
      normalizedOffset: normalizedOffset ?? this.normalizedOffset,
      isFlippedHorizontally:
          isFlippedHorizontally ?? this.isFlippedHorizontally,
      coverFill: coverFill ?? this.coverFill,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceFramingSpec &&
          runtimeType == other.runtimeType &&
          scale == other.scale &&
          normalizedOffset == other.normalizedOffset &&
          isFlippedHorizontally == other.isFlippedHorizontally &&
          coverFill == other.coverFill;

  @override
  int get hashCode =>
      Object.hash(scale, normalizedOffset, isFlippedHorizontally, coverFill);
}

/// Resolved reference-layer geometry in frame-local coordinates.
///
/// The widget renderer and the gallery-export canvas both consume this placement
/// so the saved comparison matches the Review preview exactly.
@immutable
class ReferenceFramePlacement {
  const ReferenceFramePlacement({
    required this.fitRect,
    required this.pixelOffset,
    required this.scale,
    required this.isFlippedHorizontally,
  });

  /// Unscaled reference box centered in the frame before overlay transforms.
  /// It may extend beyond the frame bounds when [ReferenceFramingSpec.coverFill]
  /// is true.
  final Rect fitRect;

  /// Viewfinder translation converted to pixels for the current frame size.
  final Offset pixelOffset;

  final double scale;
  final bool isFlippedHorizontally;

  double get scaleX => isFlippedHorizontally ? -scale : scale;
}

/// Resolves the reference fit box and offset exactly like the live viewfinder.
ReferenceFramePlacement resolveReferenceFramePlacement({
  required Size frameSize,
  required double referenceAspectRatio,
  required ReferenceFramingSpec spec,
}) {
  if (frameSize.width <= 0 || frameSize.height <= 0) {
    return ReferenceFramePlacement(
      fitRect: Rect.zero,
      pixelOffset: Offset.zero,
      scale: spec.scale,
      isFlippedHorizontally: spec.isFlippedHorizontally,
    );
  }

  final double refAspect = referenceAspectRatio > 0
      ? referenceAspectRatio
      : 1.0;
  final double viewAspect = frameSize.width / frameSize.height;
  final double fitWidth;
  final double fitHeight;

  if (spec.coverFill) {
    if (viewAspect > refAspect) {
      fitWidth = frameSize.width;
      fitHeight = fitWidth / refAspect;
    } else {
      fitHeight = frameSize.height;
      fitWidth = fitHeight * refAspect;
    }
  } else {
    if (viewAspect > refAspect) {
      fitHeight = frameSize.height;
      fitWidth = fitHeight * refAspect;
    } else {
      fitWidth = frameSize.width;
      fitHeight = fitWidth / refAspect;
    }
  }

  final fitRect = Rect.fromCenter(
    center: Offset(frameSize.width / 2, frameSize.height / 2),
    width: fitWidth,
    height: fitHeight,
  );
  final pixelOffset = Offset(
    spec.normalizedOffset.dx * (frameSize.width / 2),
    spec.normalizedOffset.dy * (frameSize.height / 2),
  );

  return ReferenceFramePlacement(
    fitRect: fitRect,
    pixelOffset: pixelOffset,
    scale: spec.scale,
    isFlippedHorizontally: spec.isFlippedHorizontally,
  );
}

/// Fits [aspectRatio] inside [available] without overflowing either axis.
Size fitFrameToAspectRatio({
  required Size available,
  required double aspectRatio,
}) {
  if (available.width <= 0 || available.height <= 0) return Size.zero;
  final double aspect = aspectRatio > 0 ? aspectRatio : 3.0 / 4.0;
  if (available.width / available.height > aspect) {
    return Size(available.height * aspect, available.height);
  }
  return Size(available.width, available.width / aspect);
}
