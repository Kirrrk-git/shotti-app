import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Presentation mode for the reference overlay.
enum OverlayDisplayMode {
  ghost,
  outline,
  split;

  String get label {
    switch (this) {
      case OverlayDisplayMode.ghost:
        return 'Ghost';
      case OverlayDisplayMode.outline:
        return 'Outline';
      case OverlayDisplayMode.split:
        return 'Split';
    }
  }
}

/// Immutable domain model representing geometric and visual properties of the ghost overlay.
///
/// Follows docs/MASTERPLAN.md and camera_media.md rules:
/// - Uses normalized offset coordinates to remain stable across orientation and layout changes.
/// - Allows adjusting opacity, scale, position, lock state, horizontal flip, display mode, and temporary visibility.
@immutable
class OverlayTransform {
  const OverlayTransform({
    this.opacity = defaultOpacity,
    this.scale = defaultScale,
    this.normalizedOffset = Offset.zero,
    this.isFlippedHorizontally = false,
    this.isLocked = false,
    this.isVisible = true,
    this.displayMode = OverlayDisplayMode.ghost,
  });

  /// Default starting opacity (35%).
  static const double defaultOpacity = 0.35;

  /// Minimum opacity allowed (10% to prevent invisible ghost image confusion).
  static const double minOpacity = 0.10;

  /// Maximum opacity (100% full reference inspection).
  static const double maxOpacity = 1.00;

  /// Default scale (1.0x).
  static const double defaultScale = 1.0;

  /// Minimum scale factor (0.4x).
  static const double minScale = 0.4;

  /// Maximum scale factor (3.0x).
  static const double maxScale = 3.0;

  /// Ghost image opacity [minOpacity, maxOpacity].
  final double opacity;

  /// Zoom/scale factor [minScale, maxScale].
  final double scale;

  /// Position offset in normalized coordinates [-1.0, 1.0].
  final Offset normalizedOffset;

  /// Whether the reference is horizontally flipped (for mirror-image poses).
  final bool isFlippedHorizontally;

  /// Whether overlay adjustments are locked against inadvertent touch events.
  final bool isLocked;

  /// Whether the overlay is currently visible on the live viewfinder.
  final bool isVisible;

  /// Selected presentation rendering mode (defaults to Ghost).
  final OverlayDisplayMode displayMode;

  /// Creates a clean, centered overlay transform state.
  static const OverlayTransform initial = OverlayTransform();

  OverlayTransform copyWith({
    double? opacity,
    double? scale,
    Offset? normalizedOffset,
    bool? isFlippedHorizontally,
    bool? isLocked,
    bool? isVisible,
    OverlayDisplayMode? displayMode,
  }) {
    return OverlayTransform(
      opacity: opacity != null
          ? opacity.clamp(minOpacity, maxOpacity)
          : this.opacity,
      scale: scale != null ? scale.clamp(minScale, maxScale) : this.scale,
      normalizedOffset: normalizedOffset ?? this.normalizedOffset,
      isFlippedHorizontally:
          isFlippedHorizontally ?? this.isFlippedHorizontally,
      isLocked: isLocked ?? this.isLocked,
      isVisible: isVisible ?? this.isVisible,
      displayMode: displayMode ?? this.displayMode,
    );
  }

  /// Resets position and scale to centered defaults while preserving opacity and lock preference.
  OverlayTransform resetGeometry() {
    return copyWith(
      scale: defaultScale,
      normalizedOffset: Offset.zero,
      isFlippedHorizontally: false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverlayTransform &&
          runtimeType == other.runtimeType &&
          opacity == other.opacity &&
          scale == other.scale &&
          normalizedOffset == other.normalizedOffset &&
          isFlippedHorizontally == other.isFlippedHorizontally &&
          isLocked == other.isLocked &&
          isVisible == other.isVisible &&
          displayMode == other.displayMode;

  @override
  int get hashCode => Object.hash(
    opacity,
    scale,
    normalizedOffset,
    isFlippedHorizontally,
    isLocked,
    isVisible,
    displayMode,
  );
}
