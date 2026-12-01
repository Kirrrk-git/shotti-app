import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_detail_sheet.dart';

/// Editorial paired comparison tile for displaying a recreation pair in lists.
class RecreationCard extends StatelessWidget {
  const RecreationCard({super.key, required this.pair, this.onTap});

  final RecreationPair pair;
  final VoidCallback? onTap;

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month ${local.day}, ${local.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.98,
      onTap: onTap ?? () => RecreationDetailSheet.show(context, pair),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.space12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 146,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ThumbnailView(
                          filePath: pair.referenceImagePath,
                          tag: 'Reference',
                          isAccent: false,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Expanded(
                        child: _ThumbnailView(
                          filePath: pair.recreationImagePath,
                          tag: 'Recreation',
                          isAccent: true,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pair.referenceTitle ?? 'Paired Recreation',
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            _formatDate(pair.createdAt),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (pair.isCloudBackedUp) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.cloud_done_rounded,
                              color: AppColors.success,
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailView extends StatelessWidget {
  const _ThumbnailView({
    required this.filePath,
    required this.tag,
    required this.isAccent,
  });

  final String filePath;
  final String tag;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    final Widget imageWidget = filePath.startsWith('assets/')
        ? Image.asset(
            filePath,
            fit: BoxFit.cover,
            cacheWidth: 360,
            errorBuilder: (context, error, stack) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.textMuted,
                size: 24,
              ),
            ),
          )
        : Image.file(
            File(filePath),
            fit: BoxFit.cover,
            cacheWidth: 360,
            errorBuilder: (context, error, stack) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.textMuted,
                size: 24,
              ),
            ),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          child: Container(color: AppColors.surfaceSoft, child: imageWidget),
        ),
        Positioned(
          top: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isAccent
                  ? AppColors.primary.withValues(alpha: 0.92)
                  : AppColors.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Text(
              tag,
              style: TextStyle(
                color: isAccent ? Colors.white : AppColors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
