import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';

/// Reusable plain-language error view with actionable recovery path.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.title,
    required this.message,
    this.actionHint,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.onSecondaryAction,
    this.secondaryActionLabel,
    this.isFullScreen = false,
  });

  final String title;
  final String message;
  final String? actionHint;
  final VoidCallback? onRetry;
  final String retryLabel;
  final VoidCallback? onSecondaryAction;
  final String? secondaryActionLabel;
  final bool isFullScreen;

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 30,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              if (actionHint != null) ...[
                const SizedBox(height: AppTheme.space8),
                Text(
                  actionHint!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
              const SizedBox(height: AppTheme.space24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (onSecondaryAction != null &&
                      secondaryActionLabel != null) ...[
                    AppButton(
                      label: secondaryActionLabel!,
                      onPressed: onSecondaryAction,
                      variant: AppButtonVariant.secondary,
                    ),
                    const SizedBox(width: AppTheme.space12),
                  ],
                  if (onRetry != null)
                    AppButton(
                      label: retryLabel,
                      onPressed: onRetry,
                      variant: AppButtonVariant.primary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (isFullScreen) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: content),
      );
    }

    return content;
  }
}
