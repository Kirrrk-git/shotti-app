import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';

/// Frameless editorial empty state rendered directly on [StudioBackdrop] with
/// zero bordered box chrome, restrained typography, and optional primary CTA.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onActionPressed,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppTheme.space24,
      vertical: AppTheme.space32,
    ),
    this.showMascot = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final EdgeInsetsGeometry padding;
  final bool showMascot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showMascot) ...[
                const ShottiMascot.dreamer(size: 108, animate: true),
                const SizedBox(height: AppTheme.space12),
              ] else ...[
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE9EAEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 26, color: AppColors.obsidian),
                ),
                const SizedBox(height: AppTheme.space16),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.35,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
              if (actionLabel != null && onActionPressed != null) ...[
                const SizedBox(height: AppTheme.space20),
                AppButton(
                  label: actionLabel!,
                  onPressed: onActionPressed,
                  variant: AppButtonVariant.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
