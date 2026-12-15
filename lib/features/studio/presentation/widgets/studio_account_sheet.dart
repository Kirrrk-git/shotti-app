import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_dialog.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/auth/presentation/widgets/auth_modal_sheet.dart';
import 'package:shotti_app/features/studio/presentation/studio_preferences.dart';

/// Apple-inspired grouped Account & Settings page opened from [StudioScreen].
///
/// Houses cloud sign-in/sign-out, smooth sliding Launch screen selector
/// (`Studio` vs `Camera`), on-device privacy assurance, and `Replay onboarding`.
class StudioAccountSheet extends ConsumerWidget {
  const StudioAccountSheet({super.key});

  static Future<void> show(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => const StudioAccountSheet(),
        transitionsBuilder: (_, animation, _, child) {
          if (reduceMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.easeOutExpo,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).value;
    final bool isConnected = user != null && !user.isAnonymous;
    final bool launchToCamera = ref.watch(launchDirectlyToCameraProvider);

    final String? avatarUrl = isConnected ? user.avatarUrl : null;
    final String initial = isConnected && user.effectiveName.trim().isNotEmpty
        ? user.effectiveName.trim()[0].toUpperCase()
        : '';

    return Scaffold(
      key: const Key('studio_account_sheet'),
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Back to Vault',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Settings',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      24,
                      12,
                      24,
                      AppTheme.floatingNavBottomClearance + 24,
                    ),
                    children: [
                      // Account card (unified 22dp radius, whisper-soft elevation)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x07171216),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                _ProfileCircleAvatar(
                                  avatarUrl: avatarUrl,
                                  initial: initial,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isConnected
                                            ? user.effectiveName
                                            : 'Guest',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isConnected
                                            ? (user.email ?? 'Signed in')
                                            : 'Sign in to sync pairs and share with friends.',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.35,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            if (!isConnected)
                              AppButton(
                                key: const Key('settings_sign_in_button'),
                                label: 'Sign In or Create Account',
                                icon: Icons.person_outline_rounded,
                                isFullWidth: true,
                                onPressed: () async {
                                  final router = GoRouter.of(context);
                                  await AuthModalSheet.show(
                                    context,
                                    showReplayOnboarding: false,
                                  );
                                  if (!context.mounted) return;
                                  final signedInUser =
                                      ref.read(authNotifierProvider).value ??
                                      ref.read(authStateProvider).value;
                                  if (signedInUser != null) {
                                    Navigator.of(context).pop();
                                    router.go('/studio');
                                  }
                                },
                              )
                            else
                              AppButton(
                                key: const Key('settings_sign_out_button'),
                                label: 'Sign Out',
                                icon: Icons.logout_rounded,
                                variant: AppButtonVariant.neutral,
                                isFullWidth: true,
                                onPressed: () async {
                                  final router = GoRouter.of(context);
                                  final bool? confirmed =
                                      await showShottiDialog<bool>(
                                        context: context,
                                        builder: (dialogCtx) =>
                                            ShottiDialogCard(
                                              title: 'Sign out?',
                                              subtitle: 'Your local Vault photos and pairs will stay on this device.',
                                              cancelLabel: 'Cancel',
                                              onCancel: () =>
                                                  Navigator.of(dialogCtx)
                                                      .pop(false),
                                              confirmLabel: 'Sign Out',
                                              isDestructive: true,
                                              onConfirm: () =>
                                                  Navigator.of(dialogCtx)
                                                      .pop(true),
                                            ),
                                      );
                                  if (confirmed != true) return;
                                  await ref
                                      .read(authNotifierProvider.notifier)
                                      .signOut();
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                    router.go('/studio');
                                  }
                                },
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'CAMERA & LAUNCH',
                          style: AppTypography.monoTelemetry(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x07171216),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Launch screen',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Opens first whenever you start Shotti.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _SlidingStartSelector(
                              launchToCamera: launchToCamera,
                              onChanged: (cameraFirst) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(
                                      launchDirectlyToCameraProvider.notifier,
                                    )
                                    .setEnabled(cameraFirst);
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'PRIVACY & GUIDE',
                          style: AppTypography.monoTelemetry(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x07171216),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              const ListTile(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 6,
                                ),
                                leading: Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.success,
                                ),
                                title: Text(
                                  'Local-first privacy',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  'Photos stay on your device unless you choose to share.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Divider(
                                height: 1,
                                indent: 20,
                                endIndent: 20,
                                color: AppColors.divider.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                              ListTile(
                                key: const Key(
                                  'settings_replay_onboarding_button',
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 6,
                                ),
                                leading: const Icon(
                                  Icons.replay_rounded,
                                  color: AppColors.textPrimary,
                                ),
                                title: const Text(
                                  'Replay guide',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  final router = GoRouter.of(context);
                                  Navigator.of(context).pop();
                                  router.push('/onboarding');
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidingStartSelector extends StatelessWidget {
  const _SlidingStartSelector({
    required this.launchToCamera,
    required this.onChanged,
  });

  final bool launchToCamera;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 290),
    );
    return Container(
      height: AppTheme.minTouchTarget + 8,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EAEE),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: const Cubic(0.25, 0.85, 0.35, 1.0),
            alignment: launchToCamera
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x16171216),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _StartScreenSegment(
                  key: const Key('settings_start_screen_studio'),
                  label: 'Vault',
                  selected: !launchToCamera,
                  onTap: () => onChanged(false),
                ),
              ),
              Expanded(
                child: _StartScreenSegment(
                  key: const Key('settings_launch_to_camera_switch'),
                  label: 'Camera',
                  selected: launchToCamera,
                  onTap: () => onChanged(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileCircleAvatar extends StatelessWidget {
  const _ProfileCircleAvatar({required this.avatarUrl, required this.initial});

  final String? avatarUrl;
  final String initial;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.studioBorder, width: 1.5),
        ),
        child: ClipOval(
          child: Image.network(
            avatarUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallbackCircle(),
          ),
        ),
      );
    }
    return _fallbackCircle();
  }

  Widget _fallbackCircle() {
    return Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE9EAEE),
      ),
      alignment: Alignment.center,
      child: initial.isNotEmpty
          ? Text(
              initial,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.obsidian,
              ),
            )
          : const ShottiProfileIcon(size: 26, color: AppColors.obsidian),
    );
  }
}

class _StartScreenSegment extends StatelessWidget {
  const _StartScreenSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Open $label on launch',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
