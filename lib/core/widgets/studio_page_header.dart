import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Unified top-level header shared across Studio, References, and Together
/// so sibling main tabs maintain identical baseline spacing and type scale.
class StudioPageHeader extends StatelessWidget {
  const StudioPageHeader({
    super.key,
    required this.title,
    this.isBrandTitle = false,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(24, 8, 20, 16),
  });

  final String title;
  final bool isBrandTitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: isBrandTitle ? AppColors.primary : AppColors.textPrimary,
                height: 1.08,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}
