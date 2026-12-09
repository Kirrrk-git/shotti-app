import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Split layout pairing a flexible top showcase region with a convex bottom
/// clay arch sheet and an optional [seamBadge] centered across the apex seam.
class ClayArchSplit extends StatelessWidget {
  const ClayArchSplit({
    super.key,
    required this.topChild,
    required this.bottomChild,
    this.archGradient,
    this.archColor = AppColors.surface,
    this.archRise = 36.0,
    this.seamBadge,
    this.minTopHeight = 200.0,
    this.rimColor,
  });

  final Widget topChild;
  final Widget bottomChild;
  final Gradient? archGradient;
  final Color archColor;
  final double archRise;
  final Widget? seamBadge;
  final double minTopHeight;
  final Color? rimColor;

  @override
  Widget build(BuildContext context) {
    final double effectiveRise = math.max(0.0, archRise);
    final Color effectiveRimColor =
        rimColor ?? AppColors.claySpecular.withValues(alpha: 0.72);
    final double bottomTopPadding = seamBadge != null
        ? effectiveRise + 8.0
        : effectiveRise;

    final Widget archBottom = CustomPaint(
      painter: _ClayArchPainter(
        archRise: effectiveRise,
        archColor: archColor,
        archGradient: archGradient,
        rimColor: effectiveRimColor,
      ),
      child: Padding(
        padding: EdgeInsets.only(top: bottomTopPadding),
        child: bottomChild,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double viewportHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : double.infinity;

        final Widget splitLayout = _ArchSplitLayout(
          viewportHeight: viewportHeight,
          minTopHeight: math.max(0.0, minTopHeight),
          top: topChild,
          bottom: archBottom,
          badge: seamBadge,
        );

        if (!constraints.hasBoundedHeight) {
          return splitLayout;
        }

        return SingleChildScrollView(child: splitLayout);
      },
    );
  }
}

/// Centered brand emblem badge designed to sit across the [ClayArchSplit]
/// apex seam without clipping its warm ambient shadow.
class SeamLogoBadge extends StatelessWidget {
  const SeamLogoBadge({super.key, this.size = 64.0, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool interactive = onTap != null;
    final BorderRadius outerRadius = BorderRadius.circular(20.0);
    final BorderRadius innerRadius = BorderRadius.circular(16.0);

    final Widget badgeVisual = Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: outerRadius,
        border: Border.all(color: AppColors.clayBlushBg, width: 2.0),
        boxShadow: const [
          BoxShadow(
            color: AppColors.clayWarmShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: innerRadius,
        child: Image.asset(
          'assets/brand/shotti_app_icon.png',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) {
            return ColoredBox(
              color: AppColors.clayBlushBg,
              child: Center(
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: size * 0.45,
                  color: AppColors.primary,
                ),
              ),
            );
          },
        ),
      ),
    );

    if (!interactive) {
      return Semantics(
        button: false,
        label: 'Shotti',
        child: ExcludeSemantics(child: badgeVisual),
      );
    }

    return Semantics(
      button: true,
      enabled: true,
      label: 'Shotti',
      onTap: onTap,
      child: ExcludeSemantics(
        child: SpringPressable(
          onTap: onTap,
          enableHaptic: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppTheme.minTouchTarget,
              minHeight: AppTheme.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: badgeVisual,
            ),
          ),
        ),
      ),
    );
  }
}

class _ClayArchPainter extends CustomPainter {
  const _ClayArchPainter({
    required this.archRise,
    required this.archColor,
    required this.archGradient,
    required this.rimColor,
  });

  final double archRise;
  final Color archColor;
  final Gradient? archGradient;
  final Color rimColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double clampedRise = archRise.clamp(0.0, size.height);
    final Path fillPath = Path()
      ..moveTo(0, clampedRise)
      ..quadraticBezierTo(size.width / 2, -clampedRise, size.width, clampedRise)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    if (archGradient != null) {
      fillPaint.shader = archGradient!.createShader(Offset.zero & size);
    } else {
      fillPaint.color = archColor;
    }
    canvas.drawPath(fillPath, fillPaint);

    final Path rimPath = Path()
      ..moveTo(0, clampedRise)
      ..quadraticBezierTo(
        size.width / 2,
        -clampedRise,
        size.width,
        clampedRise,
      );

    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = rimColor;
    canvas.drawPath(rimPath, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _ClayArchPainter oldDelegate) {
    return oldDelegate.archRise != archRise ||
        oldDelegate.archColor != archColor ||
        oldDelegate.archGradient != archGradient ||
        oldDelegate.rimColor != rimColor;
  }
}

enum _ArchSlot { top, bottom, badge }

class _ArchSplitParentData extends ContainerBoxParentData<RenderBox> {
  _ArchSlot? slot;
}

class _ArchSplitLayout extends MultiChildRenderObjectWidget {
  _ArchSplitLayout({
    required this.viewportHeight,
    required this.minTopHeight,
    required Widget top,
    required Widget bottom,
    Widget? badge,
  }) : super(
         children: [
           _ArchSlotWidget(slot: _ArchSlot.top, child: top),
           _ArchSlotWidget(slot: _ArchSlot.bottom, child: bottom),
           if (badge != null)
             _ArchSlotWidget(slot: _ArchSlot.badge, child: badge),
         ],
       );

  final double viewportHeight;
  final double minTopHeight;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderArchSplitLayout(
      viewportHeight: viewportHeight,
      minTopHeight: minTopHeight,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderArchSplitLayout renderObject,
  ) {
    renderObject
      ..viewportHeight = viewportHeight
      ..minTopHeight = minTopHeight;
  }
}

class _ArchSlotWidget extends ParentDataWidget<_ArchSplitParentData> {
  const _ArchSlotWidget({required this.slot, required super.child});

  final _ArchSlot slot;

  @override
  void applyParentData(RenderObject renderObject) {
    final _ArchSplitParentData data =
        renderObject.parentData! as _ArchSplitParentData;
    if (data.slot != slot) {
      data.slot = slot;
      final RenderObject? targetParent = renderObject.parent;
      if (targetParent is RenderObject) {
        targetParent.markNeedsLayout();
      }
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _ArchSplitLayout;
}

class _RenderArchSplitLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ArchSplitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ArchSplitParentData> {
  _RenderArchSplitLayout({
    required this._viewportHeight,
    required this._minTopHeight,
  });

  double _viewportHeight;
  double get viewportHeight => _viewportHeight;
  set viewportHeight(double value) {
    if (_viewportHeight == value) return;
    _viewportHeight = value;
    markNeedsLayout();
  }

  double _minTopHeight;
  double get minTopHeight => _minTopHeight;
  set minTopHeight(double value) {
    if (_minTopHeight == value) return;
    _minTopHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ArchSplitParentData) {
      child.parentData = _ArchSplitParentData();
    }
  }

  RenderBox? _childForSlot(_ArchSlot slot) {
    RenderBox? current = firstChild;
    while (current != null) {
      final _ArchSplitParentData data =
          current.parentData! as _ArchSplitParentData;
      if (data.slot == slot) return current;
      current = data.nextSibling;
    }
    return null;
  }

  @override
  void performLayout() {
    final double width = constraints.maxWidth;
    final RenderBox? top = _childForSlot(_ArchSlot.top);
    final RenderBox? bottom = _childForSlot(_ArchSlot.bottom);
    final RenderBox? badge = _childForSlot(_ArchSlot.badge);

    double bottomHeight = 0.0;
    if (bottom != null) {
      bottom.layout(
        BoxConstraints(minWidth: width, maxWidth: width),
        parentUsesSize: true,
      );
      bottomHeight = bottom.size.height;
    }

    if (badge != null) {
      badge.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
    }

    final double targetMinTop = viewportHeight.isFinite
        ? math.max(minTopHeight, viewportHeight - bottomHeight)
        : minTopHeight;

    double topHeight = targetMinTop;
    if (top != null) {
      top.layout(
        BoxConstraints(
          minWidth: width,
          maxWidth: width,
          minHeight: targetMinTop,
        ),
        parentUsesSize: true,
      );
      topHeight = top.size.height;
      (top.parentData! as _ArchSplitParentData).offset = Offset.zero;
    }

    if (bottom != null) {
      (bottom.parentData! as _ArchSplitParentData).offset = Offset(
        0,
        topHeight,
      );
    }

    if (badge != null) {
      final double dx = (width - badge.size.width) / 2.0;
      final double dy = math.max(0.0, topHeight - badge.size.height / 2.0);
      (badge.parentData! as _ArchSplitParentData).offset = Offset(dx, dy);
    }

    size = constraints.constrain(Size(width, topHeight + bottomHeight));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }
}
