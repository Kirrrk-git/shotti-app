import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';

/// Consistent top-right Profile & Gallery trigger shared across main tabs.
class ProfileAvatarButton extends StatelessWidget {
  const ProfileAvatarButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open profile and gallery',
      child: Tooltip(
        message: 'Profile & Gallery',
        child: SpringPressable(
          pressedScale: 0.92,
          onTap: () {
            HapticFeedback.selectionClick();
            context.go('/profile');
          },
          child: SizedBox(
            width: AppTheme.minTouchTarget,
            height: AppTheme.minTouchTarget,
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: const ShottiMascot.avatar(size: 32),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
