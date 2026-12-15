import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';

/// Displays a Shotti-styled spring dialog with soft rounded corners (`28dp`),
/// crisp white elevation, and neutral obsidian/slate controls.
Future<T?> showShottiDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduceMotion = AppMotion.reduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x52171216),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240),
    // Material supplies the theme's DefaultTextStyle. Without it, custom
    // dialog content inherits Flutter's yellow/green underlined error style.
    pageBuilder: (dialogCtx, _, _) =>
        Material(type: MaterialType.transparency, child: builder(dialogCtx)),
    transitionBuilder: (_, animation, _, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOutExpo,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Reusable pure-white dialog card container matching Shotti's minimalist
/// aesthetic (`28dp` radius, soft shadow, neutral `#E9EAEE` / `obsidian` actions).
class ShottiDialogCard extends StatelessWidget {
  const ShottiDialogCard({
    super.key,
    required this.title,
    this.subtitle,
    this.content,
    this.cancelLabel,
    this.onCancel,
    this.confirmLabel,
    this.onConfirm,
    this.isDestructive = false,
  });

  final String title;
  final String? subtitle;
  final Widget? content;
  final String? cancelLabel;
  final VoidCallback? onCancel;
  final String? confirmLabel;
  final VoidCallback? onConfirm;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24171216),
                    blurRadius: 32,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 16),
                    content!,
                  ],
                  if (cancelLabel != null || confirmLabel != null) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (cancelLabel != null)
                          Expanded(
                            child: SpringPressable(
                              pressedScale: 0.96,
                              onTap:
                                  onCancel ?? () => Navigator.of(context).pop(),
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE9EAEE),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  cancelLabel!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (cancelLabel != null && confirmLabel != null)
                          const SizedBox(width: 10),
                        if (confirmLabel != null)
                          Expanded(
                            child: SpringPressable(
                              pressedScale: 0.96,
                              onTap: onConfirm,
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: isDestructive
                                      ? AppColors.error
                                      : AppColors.obsidian,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  confirmLabel!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
