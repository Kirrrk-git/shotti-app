import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Compact warm social-proof pill displaying up to 3 tilted rounded-square
/// avatars, an optional [badgeIcon], and a flexible non-clipping [label].
class TiltedAvatarCluster extends StatelessWidget {
  const TiltedAvatarCluster({
    super.key,
    required this.avatarAssets,
    required this.label,
    this.badgeIcon,
  });

  final List<String> avatarAssets;
  final String label;
  final IconData? badgeIcon;

  static const double _avatarSize = 32.0;
  static const double _avatarOverlapStep = 20.0;

  @override
  Widget build(BuildContext context) {
    final List<String> visibleAvatars = avatarAssets
        .take(3)
        .toList(growable: false);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: AppColors.divider, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.clayWarmShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (visibleAvatars.isNotEmpty) ...[
              _buildAvatarStack(visibleAvatars),
              const SizedBox(width: 10.0),
            ],
            if (badgeIcon != null) ...[
              Container(
                width: 24.0,
                height: 24.0,
                decoration: const BoxDecoration(
                  color: AppColors.clayBlushBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  badgeIcon,
                  size: 14.0,
                  color: AppColors.clayBerryInk,
                ),
              ),
              const SizedBox(width: 8.0),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarStack(List<String> assets) {
    final List<double> angles = switch (assets.length) {
      1 => const [0.0],
      2 => const [-8.0, 8.0],
      _ => const [-8.0, 0.0, 8.0],
    };

    final double stackWidth =
        _avatarSize + (assets.length - 1) * _avatarOverlapStep;

    return SizedBox(
      width: stackWidth,
      height: _avatarSize + 6.0,
      child: Stack(
        alignment: Alignment.centerLeft,
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < assets.length; i++)
            Positioned(
              left: i * _avatarOverlapStep,
              child: Transform.rotate(
                angle: angles[i] * math.pi / 180.0,
                child: _AvatarSquareTile(assetPath: assets[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarSquareTile extends StatelessWidget {
  const _AvatarSquareTile({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: TiltedAvatarCluster._avatarSize,
      height: TiltedAvatarCluster._avatarSize,
      decoration: BoxDecoration(
        color: AppColors.clayBlushBg,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: Colors.white, width: 2.0),
        boxShadow: const [
          BoxShadow(
            color: AppColors.clayWarmShadow,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.0),
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(
              color: AppColors.clayBlushBg,
              child: Center(
                child: Icon(
                  Icons.person_rounded,
                  size: 16.0,
                  color: AppColors.clayBerryInk,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
