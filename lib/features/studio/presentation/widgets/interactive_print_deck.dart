import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Descriptor for an individual print inside [InteractivePrintDeck].
class PrintDeckCardData {
  const PrintDeckCardData({
    required this.id,
    required this.title,
    required this.eyebrow,
    required this.mediaBuilder,
    required this.onTap,
    this.cardKey,
    this.heroTag,
    this.isLink = false,
    this.isSelected = false,
    this.onLongPress,
  });

  final String id;
  final String title;
  final String eyebrow;
  final WidgetBuilder mediaBuilder;
  final VoidCallback onTap;
  final Key? cardKey;
  final String? heroTag;
  final bool isLink;
  final bool isSelected;
  final VoidCallback? onLongPress;
}

/// Bespoke gesture-driven 3D print stack inspired by `reactbits.dev` Stack
/// and BounceCards.
///
/// Renders a fanned stack of tactile `4:5` prints with depth darkening,
/// horizontal swipe-to-cycle (`> 72dp` or flick velocity `> 480dp/s`) using
/// conflict-free horizontal drag tracking inside `ListView`, minimalist bottom
/// pagination capsules, link indicators, and long-press multi-select support.
class InteractivePrintDeck extends StatefulWidget {
  const InteractivePrintDeck({
    super.key,
    required this.items,
    this.isSelecting = false,
  });

  final List<PrintDeckCardData> items;
  final bool isSelecting;

  @override
  State<InteractivePrintDeck> createState() => _InteractivePrintDeckState();
}

class _InteractivePrintDeckState extends State<InteractivePrintDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snapController;
  int _topIndex = 0;
  double _dragDx = 0.0;
  double _snapStartDx = 0.0;

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          if (!mounted) return;
          final t = AppMotion.easeOutExpo.transform(_snapController.value);
          setState(() {
            _dragDx = ui.lerpDouble(_snapStartDx, 0.0, t) ?? 0.0;
          });
        });
  }

  @override
  void didUpdateWidget(covariant InteractivePrintDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      _topIndex = 0;
      _dragDx = 0.0;
    } else if (_topIndex >= widget.items.length) {
      _topIndex = _topIndex % widget.items.length;
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_snapController.isAnimating) {
      _snapController.stop();
    }
    setState(() {
      _dragDx = (_dragDx + details.delta.dx).clamp(-180.0, 180.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final items = widget.items;
    if (items.length <= 1) {
      _animateSnapBack();
      return;
    }

    final velocityX = details.primaryVelocity ?? 0.0;
    if (_dragDx.abs() > 72.0 || velocityX.abs() > 480.0) {
      HapticFeedback.selectionClick();
      setState(() {
        _topIndex = (_topIndex + 1) % items.length;
        _dragDx = 0.0;
      });
      return;
    }
    _animateSnapBack();
  }

  void _animateSnapBack() {
    if (AppMotion.reduceMotion(context)) {
      setState(() => _dragDx = 0.0);
      return;
    }
    _snapStartDx = _dragDx;
    _snapController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final reduceMotion = AppMotion.reduceMotion(context);
    final int visibleCount = math.min(items.length, 3);
    final double dragRatio = (_dragDx.abs() / 130.0).clamp(0.0, 1.0);
    final int normalizedTop = _topIndex % items.length;
    final PrintDeckCardData topItem = items[normalizedTop];

    final List<Widget> stackedCards = <Widget>[];
    for (int depth = visibleCount - 1; depth >= 0; depth--) {
      final int itemIdx = (normalizedTop + depth) % items.length;
      final PrintDeckCardData item = items[itemIdx];
      final bool isFront = depth == 0;

      // Subtle scatter geometry lifts rear cards forward smoothly as user drags top.
      final double settleFactor = isFront ? 0.0 : (1.0 - dragRatio * 0.35);
      final double baseX = switch (depth) {
        0 => _dragDx,
        1 => -36.0 * settleFactor,
        _ => 36.0 * settleFactor,
      };
      final double baseY = isFront
          ? -_dragDx.abs() * 0.06
          : (depth * 6.5) * settleFactor;
      final double baseRotateZ = switch (depth) {
        0 => reduceMotion ? 0.0 : (_dragDx / 420.0).clamp(-0.22, 0.22),
        1 => -0.095 * settleFactor,
        _ => 0.095 * settleFactor,
      };
      final double baseRotateY = (isFront && !reduceMotion)
          ? (-_dragDx / 900.0).clamp(-0.18, 0.18)
          : 0.0;
      final double scale = isFront
          ? (1.0 - dragRatio * 0.03)
          : (1.0 - (depth * 0.08)) + dragRatio * 0.035;
      final double scrimAlpha = isFront ? 0.0 : (0.14 * depth);

      final Matrix4 transform = Matrix4.identity()
        ..setEntry(3, 2, 0.001)
        ..translateByDouble(baseX, baseY, 0.0, 1.0)
        ..rotateZ(baseRotateZ)
        ..rotateY(baseRotateY)
        ..scaleByDouble(scale, scale, 1.0, 1.0);

      Widget card = _PrintDeckCard(
        item: item,
        isFront: isFront,
        isSelecting: widget.isSelecting,
        scrimAlpha: scrimAlpha,
      );

      if (isFront) {
        card = Semantics(
          button: true,
          selected: topItem.isSelected,
          label: 'Preview ${topItem.title}. Swipe left or right for next look.',
          child: GestureDetector(
            key: topItem.cardKey ?? const Key('studio_print_deck_top_card'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              topItem.onTap();
            },
            onLongPress: topItem.onLongPress,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: _animateSnapBack,
            child: card,
          ),
        );
      }

      stackedCards.add(
        AnimatedContainer(
          key: ValueKey<String>('deck_${item.id}'),
          duration: isFront
              ? Duration.zero
              : AppMotion.resolveDuration(
                  context,
                  const Duration(milliseconds: 240),
                ),
          curve: AppMotion.easeOutExpo,
          transformAlignment: Alignment.center,
          transform: transform,
          child: card,
        ),
      );
    }

    final int dotCount = math.min(items.length, 7);
    final int activeDot = items.length <= 7
        ? normalizedTop
        : ((normalizedTop / (items.length - 1)) * (dotCount - 1)).round().clamp(
            0,
            dotCount - 1,
          );
    final Duration dotDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 220),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 254,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: stackedCards,
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(dotCount, (index) {
              final bool isActive = index == activeDot;
              return AnimatedContainer(
                duration: dotDuration,
                curve: AppMotion.easeOutExpo,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 18 : 5,
                height: 5,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.clayBody
                      : AppColors.textPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _PrintDeckCard extends StatelessWidget {
  const _PrintDeckCard({
    required this.item,
    required this.isFront,
    required this.isSelecting,
    required this.scrimAlpha,
  });

  final PrintDeckCardData item;
  final bool isFront;
  final bool isSelecting;
  final double scrimAlpha;

  @override
  Widget build(BuildContext context) {
    Widget photo = item.mediaBuilder(context);
    if (isFront && item.heroTag != null) {
      photo = Hero(tag: item.heroTag!, child: photo);
    }

    final bool showSelectedBorder = isFront && item.isSelected;
    return Container(
      width: 192,
      height: 238,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: showSelectedBorder ? AppColors.primary : Colors.white,
          width: showSelectedBorder ? 2.8 : 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(
              alpha: isFront ? 0.18 : 0.11,
            ),
            blurRadius: isFront ? 24 : 14,
            offset: Offset(0, isFront ? 10 : 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19.5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            photo,
            if (scrimAlpha > 0)
              ColoredBox(color: Colors.black.withValues(alpha: scrimAlpha)),
            if (isFront) ...[
              if (item.isLink)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.52),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 0.7,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Transform.rotate(
                      angle: -math.pi / 4,
                      child: const Icon(
                        Icons.link_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              if (isSelecting)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: item.isSelected
                          ? AppColors.primary
                          : Colors.black.withValues(alpha: 0.45),
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                    alignment: Alignment.center,
                    child: item.isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 34, 12, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.obsidian.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.eyebrow.toUpperCase(),
                          style: AppTypography.monoTelemetry(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: const Color(0xFFFFB6D4),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
