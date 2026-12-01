import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/profile_avatar_button.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/sample_reference_sheet.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_card.dart';

/// Home screen faithfully structured after the Shotti editorial reference:
/// brand header with activity bell & avatar, two-column "Reference. Recreate. Repeat."
/// hero with tilted portrait card, full-width gradient "Start Shooting" CTA,
/// horizontal "Explore Popular" strip, and "Join the community" banner.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _importAndOpenCamera(BuildContext context, WidgetRef ref) async {
    final imported = await ref
        .read(cameraControllerProvider.notifier)
        .importReferenceFromGallery();
    if (imported && context.mounted) {
      context.push('/capture');
    }
  }

  Future<void> _openSampleInCamera(
    BuildContext context,
    WidgetRef ref,
    SampleReferenceItem sample,
  ) async {
    HapticFeedback.selectionClick();
    await ref
        .read(cameraControllerProvider.notifier)
        .selectSampleReference(sample);
    if (context.mounted) {
      context.push('/capture');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final heroSample = SampleReferenceService.samples.first;
    final popularItems = DemoShowcaseCatalog.popularHomeItems;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(
              top: AppTheme.space8,
              bottom: AppTheme.floatingNavBottomClearance,
            ),
            children: [
              // Top Brand Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space20,
                ),
                child: Row(
                  children: [
                    const ShottiMascot.state(
                      ShottiPose.poseFloaty,
                      size: 28,
                      animate: false,
                      glow: false,
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Expanded(
                      child: Text(
                        'Shotti',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                    _NotificationBellButton(
                      hasUnread: (recreationsAsync.value?.isNotEmpty ?? false),
                      onPressed: () => _showActivitySheet(context, ref),
                    ),
                    const ProfileAvatarButton(key: Key('home_profile_button')),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space20),

              // Two-Column Editorial Hero
              StaggeredEntrance(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _EditorialHeroRow(
                        heroSample: heroSample,
                        onTapHeroPhoto: () =>
                            _openSampleInCamera(context, ref, heroSample),
                      ),
                      const SizedBox(height: AppTheme.space24),
                      _GradientShootCta(
                        onPressed: () => context.push('/capture'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Explore Popular Section
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space24,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'Explore Popular',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/explore'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space8,
                          vertical: AppTheme.space8,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('See all'),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.space8),
              SizedBox(
                height: 184,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space24,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: popularItems.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppTheme.space12),
                  itemBuilder: (context, index) {
                    final item = popularItems[index];
                    return _PopularShotCard(
                      sample: item.sample,
                      badgeText: item.popularBadgeText ?? item.formattedLikes,
                      onTap: () =>
                          _openSampleInCamera(context, ref, item.sample),
                    );
                  },
                ),
              ),

              const SizedBox(height: AppTheme.space20),

              // Join the community banner
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space24,
                ),
                child: _JoinCommunityBanner(
                  onTap: () => context.go('/friends'),
                ),
              ),

              // User's recent local recreations (shown cleanly when present)
              recreationsAsync.when(
                data: (pairs) {
                  if (pairs.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space24,
                      28,
                      AppTheme.space24,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Recent recreations',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/profile'),
                              child: const Text('Gallery'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space12),
                        ...pairs.take(3).map((pair) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTheme.space16,
                            ),
                            child: RecreationCard(pair: pair),
                          );
                        }),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActivitySheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            AppTheme.space12,
            AppTheme.space20,
            AppTheme.space24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                Row(
                  children: [
                    const ShottiMascot.avatar(size: 38),
                    const SizedBox(width: AppTheme.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Studio Quick Actions',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            'Local-first privacy • Overlays never burn into saves',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: 'Close studio actions',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.space16),
                AppButton(
                  label: 'Import photo from library',
                  icon: Icons.photo_library_outlined,
                  isFullWidth: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _importAndOpenCamera(context, ref);
                  },
                ),
                const SizedBox(height: AppTheme.space12),
                AppButton(
                  label: 'Browse starter samples',
                  icon: Icons.collections_outlined,
                  variant: AppButtonVariant.secondary,
                  isFullWidth: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    SampleReferenceSheet.show(context);
                  },
                ),
                const SizedBox(height: AppTheme.space8),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/onboarding');
                  },
                  icon: const Icon(Icons.school_outlined, size: 18),
                  label: const Text('Replay interactive studio guide'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.hasUnread,
    required this.onPressed,
  });

  final bool hasUnread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Studio activity and quick actions',
      child: Tooltip(
        message: 'Studio actions',
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: AppTheme.minTouchTarget,
            height: AppTheme.minTouchTarget,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 25,
                    color: AppColors.textPrimary,
                  ),
                  Positioned(
                    top: 1,
                    right: 1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: hasUnread
                            ? AppColors.coralVibrant
                            : AppColors.coralVibrant.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorialHeroRow extends StatelessWidget {
  const _EditorialHeroRow({
    required this.heroSample,
    required this.onTapHeroPhoto,
  });

  final SampleReferenceItem heroSample;
  final VoidCallback onTapHeroPhoto;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 310;
        final textBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reference.\nRecreate.',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.7,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Repeat.',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontSize: 31,
                fontWeight: FontWeight.w800,
                height: 1.10,
                letterSpacing: -0.7,
                color: const Color(0xFF6B46F6),
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              'Upload a photo or explore trending shots.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        );

        final polaroidCard = SpringPressable(
          pressedScale: 0.96,
          onTap: onTapHeroPhoto,
          child: Semantics(
            button: true,
            label: 'Try ${heroSample.title} reference photo',
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Transform.rotate(
                  angle: 0.085,
                  child: Container(
                    width: isCompact ? 112 : 126,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: AspectRatio(
                        aspectRatio: 0.84,
                        child: Image.asset(
                          heroSample.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 320,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -8,
                  left: -10,
                  child: IgnorePointer(
                    child: CustomPaint(
                      size: const Size(18, 18),
                      painter: _SparkleStarPainter(
                        color: const Color(0xFF7B5CFA),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: textBlock),
            const SizedBox(width: AppTheme.space12),
            polaroidCard,
          ],
        );
      },
    );
  }
}

class _GradientShootCta extends StatelessWidget {
  const _GradientShootCta({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Start Shooting — open camera viewfinder',
      child: SpringPressable(
        pressedScale: 0.97,
        onTap: onPressed,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF8B64FF), Color(0xFF6B46F6), AppColors.primary],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.30),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.space16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Start Shooting',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PopularShotCard extends StatelessWidget {
  const _PopularShotCard({
    required this.sample,
    required this.badgeText,
    required this.onTap,
  });

  final SampleReferenceItem sample;
  final String badgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.96,
      onTap: onTap,
      child: Container(
        width: 126,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.surfaceSoft,
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              sample.assetPath,
              fit: BoxFit.cover,
              cacheWidth: 340,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.55, 1.0],
                  colors: [Colors.transparent, Color(0xB814111E)],
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 14,
                    color: AppColors.sunbeam,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      badgeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinCommunityBanner extends StatelessWidget {
  const _JoinCommunityBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Join the community — share shots and find more references',
      child: SpringPressable(
        pressedScale: 0.98,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFFEDE4FF), Color(0xFFE7DAFF), Color(0xFFF3ECFF)],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const ShottiMascot.state(
                ShottiPose.posePeekaboo,
                size: 56,
                animate: false,
                glow: false,
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Join the community',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Share your shots & find more references!',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SparkleStarPainter extends CustomPainter {
  const _SparkleStarPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;
    final inner = r * 0.28;

    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx + inner, cy - inner, size.width, cy)
      ..quadraticBezierTo(cx + inner, cy + inner, cx, size.height)
      ..quadraticBezierTo(cx - inner, cy + inner, 0, cy)
      ..quadraticBezierTo(cx - inner, cy - inner, cx, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparkleStarPainter oldDelegate) =>
      oldDelegate.color != color;
}
