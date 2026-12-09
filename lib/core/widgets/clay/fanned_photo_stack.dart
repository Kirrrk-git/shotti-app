import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Displays up to 3 overlapping Polaroid-framed rounded photo tiles fanned
/// gently behind a center foreground photo.
class FannedPhotoStack extends StatelessWidget {
  const FannedPhotoStack({
    super.key,
    required this.imageAssets,
    this.cardWidth = 112.0,
    this.cardHeight = 148.0,
    this.onTap,
  });

  final List<String> imageAssets;
  final double cardWidth;
  final double cardHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final List<String> items = imageAssets.take(3).toList(growable: false);
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final List<_FannedCardSpec> cards = _buildSpecs(items);
    final double stackWidth = items.length == 1
        ? cardWidth + 16.0
        : cardWidth * 1.98;
    final double stackHeight = cardHeight + 28.0;

    final Widget stack = SizedBox(
      width: stackWidth,
      height: stackHeight,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (final spec in cards)
            Transform.translate(
              offset: spec.offset,
              child: Transform.rotate(
                angle: spec.angleDegrees * math.pi / 180.0,
                child: _PolaroidTile(
                  assetPath: spec.assetPath,
                  width: cardWidth,
                  height: cardHeight,
                ),
              ),
            ),
        ],
      ),
    );

    final Widget scaled = FittedBox(fit: BoxFit.scaleDown, child: stack);

    if (onTap == null) {
      return scaled;
    }

    return Semantics(
      button: true,
      enabled: true,
      label: 'Sample photo stack',
      onTap: onTap,
      child: ExcludeSemantics(
        child: SpringPressable(onTap: onTap, enableHaptic: true, child: scaled),
      ),
    );
  }

  List<_FannedCardSpec> _buildSpecs(List<String> items) {
    if (items.length == 1) {
      return [
        _FannedCardSpec(
          assetPath: items[0],
          angleDegrees: 0.0,
          offset: Offset.zero,
        ),
      ];
    }

    if (items.length == 2) {
      return [
        _FannedCardSpec(
          assetPath: items[1],
          angleDegrees: -10.0,
          offset: Offset(-cardWidth * 0.24, 6.0),
        ),
        _FannedCardSpec(
          assetPath: items[0],
          angleDegrees: 0.0,
          offset: Offset(cardWidth * 0.14, 0.0),
        ),
      ];
    }

    return [
      _FannedCardSpec(
        assetPath: items[1],
        angleDegrees: -10.0,
        offset: Offset(-cardWidth * 0.36, 8.0),
      ),
      _FannedCardSpec(
        assetPath: items[2],
        angleDegrees: 8.0,
        offset: Offset(cardWidth * 0.36, 10.0),
      ),
      _FannedCardSpec(
        assetPath: items[0],
        angleDegrees: 0.0,
        offset: Offset.zero,
      ),
    ];
  }
}

class _FannedCardSpec {
  const _FannedCardSpec({
    required this.assetPath,
    required this.angleDegrees,
    required this.offset,
  });

  final String assetPath;
  final double angleDegrees;
  final Offset offset;
}

class _PolaroidTile extends StatelessWidget {
  const _PolaroidTile({
    required this.assetPath,
    required this.width,
    required this.height,
  });

  final String assetPath;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: const [
          BoxShadow(
            color: AppColors.clayWarmShadow,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.0),
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(
              color: AppColors.clayBlushBg,
              child: Center(
                child: Icon(
                  Icons.photo_camera_rounded,
                  color: AppColors.clayBerryInk,
                  size: 28,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
