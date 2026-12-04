import 'package:flutter/material.dart';

/// Page-swiping physics tuned to require a deliberate, unmistakable horizontal
/// swipe before changing top-level app pages.
///
/// Prevents accidental page switches during diagonal vertical scrolling or
/// interactions with inner horizontal strips, filter chips, and sliders:
/// - Requires dragging >= [intentionalDragThresholdPx] (`42dp`) horizontally
///   before the pager begins moving.
/// - Commits to an adjacent page only when dragged past
///   [commitDistanceFraction] (`38%` of viewport width) OR when released with a
///   deliberate fast swipe (`>= 1150 px/s` and `>= 12%` displacement).
/// - Otherwise springs smoothly back to [settledPage].
class IntentionalPageScrollPhysics extends PageScrollPhysics {
  const IntentionalPageScrollPhysics({
    super.parent,
    this.settledPage = 0,
    this.pageCount = 4,
    this.intentionalDragThresholdPx = 42.0,
    this.commitDistanceFraction = 0.38,
    this.minFlingProgressFraction = 0.12,
    this.intentionalFlingVelocity = 1150.0,
  });

  final int settledPage;
  final int pageCount;
  final double intentionalDragThresholdPx;
  final double commitDistanceFraction;
  final double minFlingProgressFraction;
  final double intentionalFlingVelocity;

  @override
  IntentionalPageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return IntentionalPageScrollPhysics(
      parent: buildParent(ancestor),
      settledPage: settledPage,
      pageCount: pageCount,
      intentionalDragThresholdPx: intentionalDragThresholdPx,
      commitDistanceFraction: commitDistanceFraction,
      minFlingProgressFraction: minFlingProgressFraction,
      intentionalFlingVelocity: intentionalFlingVelocity,
    );
  }

  @override
  double? get dragStartDistanceMotionThreshold => intentionalDragThresholdPx;

  @override
  double get minFlingDistance => 96.0;

  @override
  double get minFlingVelocity => intentionalFlingVelocity;

  /// Computes the target pixel offset given current [position] and release [velocity].
  double computeTargetPixels(ScrollMetrics position, double velocity) {
    final double pageWidth = position.viewportDimension;
    if (pageWidth <= 0 || pageCount <= 1) return position.pixels;

    final int maxIndex = pageCount - 1;
    final int anchor = settledPage.clamp(0, maxIndex);
    final double currentFraction = position.pixels / pageWidth;
    final double delta = currentFraction - anchor;

    int targetPage = anchor;
    if (delta >= commitDistanceFraction) {
      targetPage = (anchor + delta.ceil()).clamp(0, maxIndex);
    } else if (delta <= -commitDistanceFraction) {
      targetPage = (anchor + delta.floor()).clamp(0, maxIndex);
    } else if (velocity >= intentionalFlingVelocity &&
        delta >= minFlingProgressFraction) {
      targetPage = (anchor + 1).clamp(0, maxIndex);
    } else if (velocity <= -intentionalFlingVelocity &&
        delta <= -minFlingProgressFraction) {
      targetPage = (anchor - 1).clamp(0, maxIndex);
    }

    return targetPage * pageWidth;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final Tolerance tolerance = toleranceFor(position);
    final double target = computeTargetPixels(position, velocity);
    if (target != position.pixels) {
      return ScrollSpringSimulation(
        spring,
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }
    return null;
  }

  @override
  bool get allowImplicitScrolling => false;
}
