import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared responsive studio bounds and grid column metrics across screens.
abstract final class StudioLayoutMetrics {
  /// Maximum readable content measure for tablet and foldable viewports.
  static const double maxContentWidth = 840.0;

  /// Computes responsive column counts while keeping compact phone layouts at 2.
  static int columnsForWidth(
    double availableWidth, {
    int minColumns = 2,
    int maxColumns = 4,
    double targetItemWidth = 220.0,
  }) {
    if (availableWidth < 520.0) {
      return minColumns;
    }
    return math.max(
      minColumns,
      math.min(maxColumns, (availableWidth / targetItemWidth).floor()),
    );
  }
}

/// Constrains scrollable studio content to [StudioLayoutMetrics.maxContentWidth]
/// on wide screens while staying edge-to-edge on compact phones.
class StudioContentFrame extends StatelessWidget {
  const StudioContentFrame({
    super.key,
    required this.child,
    this.maxWidth = StudioLayoutMetrics.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
