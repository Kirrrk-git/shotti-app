import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/inbox/data/link_preview_service.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';
import 'package:shotti_app/features/inbox/presentation/inbox_actions.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

/// Thumbnail for an inbox entry: its local image, or a platform-styled
/// gradient card with a centered frosted glyph medallion.
class InboxThumbnail extends StatelessWidget {
  const InboxThumbnail({super.key, required this.item, this.size = 56});

  final InboxReference item;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: item.hasImage
            ? Image.file(
                File(item.imagePath!),
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => _brokenImageFallback(),
              )
            : PlatformGradientCard(platform: item.platform, size: size),
      ),
    );
  }

  Widget _brokenImageFallback() => ColoredBox(
    color: AppColors.surfaceSoft,
    child: Icon(
      Icons.broken_image_outlined,
      color: AppColors.primary,
      size: size * 0.45,
    ),
  );
}

/// Platform-tinted gradient card with centered frosted medallion.
/// TikTok cards render a subtle 3-tone dark east gradient (white, semi-magenta,
/// cyan over deep black) and the custom TikTok musical-note silhouette.
class PlatformGradientCard extends StatelessWidget {
  const PlatformGradientCard({
    super.key,
    required this.platform,
    this.size = 56,
  });

  final SharedPlatform platform;
  final double size;

  @override
  Widget build(BuildContext context) {
    final medallionSize = (size * 0.44).clamp(28.0, 50.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(gradient: _gradientFor(platform)),
        ),
        if (platform == SharedPlatform.tiktok) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.95, -0.55),
                radius: 1.05,
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.90, 0.15),
                radius: 1.0,
                colors: [
                  const Color(0xFFFE2C55).withValues(alpha: 0.16),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.85, 0.78),
                radius: 1.0,
                colors: [
                  const Color(0xFF25F4EE).withValues(alpha: 0.14),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
        Center(
          child: Container(
            width: medallionSize,
            height: medallionSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            alignment: Alignment.center,
            child: platform == SharedPlatform.tiktok
                ? CustomPaint(
                    size: Size.square(medallionSize * 0.56),
                    painter: const _TikTokLogoPainter(),
                  )
                : Icon(
                    platformIcon(platform),
                    color: Colors.white,
                    size: medallionSize * 0.52,
                  ),
          ),
        ),
      ],
    );
  }

  static LinearGradient _gradientFor(SharedPlatform platform) =>
      switch (platform) {
        SharedPlatform.tiktok => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, 0.55, 1.0],
          colors: [Color(0xFF0B0B0E), Color(0xFF101116), Color(0xFF181219)],
        ),
        SharedPlatform.instagram => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B152A), Color(0xFF8C1D52), Color(0xFFD95B43)],
        ),
        SharedPlatform.facebook => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF17243D), Color(0xFF28457A)],
        ),
        SharedPlatform.web => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B141E), Color(0xFF59243A)],
        ),
      };
}

/// Custom vector TikTok musical-note emblem with cyan/magenta chroma offset.
class _TikTokLogoPainter extends CustomPainter {
  const _TikTokLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeWidth = w * 0.16;

    Path buildNote(double dx, double dy) {
      final path = Path();
      // Lower J-hook bowl
      path.moveTo(w * 0.42 + dx, h * 0.52 + dy);
      path.cubicTo(
        w * 0.20 + dx,
        h * 0.52 + dy,
        w * 0.16 + dx,
        h * 0.84 + dy,
        w * 0.40 + dx,
        h * 0.86 + dy,
      );
      path.cubicTo(
        w * 0.54 + dx,
        h * 0.87 + dy,
        w * 0.58 + dx,
        h * 0.74 + dy,
        w * 0.58 + dx,
        h * 0.64 + dy,
      );
      // Vertical stem up to top flag
      path.lineTo(w * 0.58 + dx, h * 0.15 + dy);
      // Top sweeping flag
      path.cubicTo(
        w * 0.60 + dx,
        h * 0.29 + dy,
        w * 0.72 + dx,
        h * 0.37 + dy,
        w * 0.85 + dx,
        h * 0.37 + dy,
      );
      return path;
    }

    Paint paintWith(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final offset = w * 0.055;
    canvas.drawPath(
      buildNote(-offset, -offset * 0.7),
      paintWith(const Color(0xFF25F4EE)),
    );
    canvas.drawPath(
      buildNote(offset, offset * 0.7),
      paintWith(const Color(0xFFFE2C55)),
    );
    canvas.drawPath(buildNote(0, 0), paintWith(Colors.white));
  }

  @override
  bool shouldRepaint(covariant _TikTokLogoPainter oldDelegate) => false;
}

/// Interactive import sheet for a shared URL: tries fetching public post
/// images first, letting the user choose `Save as Photo` (real shootable
/// image) or `Save as Link` without auto-saving clutter.
class ShareUrlImportSheet extends ConsumerStatefulWidget {
  const ShareUrlImportSheet({super.key, required this.url});

  final Uri url;

  static Future<void> show(BuildContext context, Uri url) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => ShareUrlImportSheet(url: url),
    );
  }

  @override
  ConsumerState<ShareUrlImportSheet> createState() =>
      _ShareUrlImportSheetState();
}

class _ShareUrlImportSheetState extends ConsumerState<ShareUrlImportSheet> {
  LinkPreviewResult? _result;
  bool _loading = true;
  bool _saving = false;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch());
  }

  Future<void> _fetch() async {
    final res = await ref
        .read(linkPreviewServiceProvider)
        .fetchPreview(widget.url);
    if (!mounted) return;
    setState(() {
      _result = res;
      _loading = false;
      _selectedIndex = 0;
    });
  }

  Future<void> _cleanupUnused(List<String> paths, {String? keep}) async {
    for (final p in paths) {
      if (p == keep) continue;
      try {
        final f = File(p);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  Future<void> _saveAsPhoto() async {
    final paths = _result?.imagePaths ?? const [];
    if (_saving || paths.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _saving = true);

    final chosen = paths[_selectedIndex];
    final saved = await ref
        .read(referenceInboxProvider.notifier)
        .saveImageFile(chosen);
    await _cleanupUnused(paths, keep: saved?.imagePath);

    if (!mounted) return;
    Navigator.of(context).pop();
    if (saved == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not save photo.')));
    }
  }

  Future<void> _saveAsLink() async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    setState(() => _saving = true);

    final paths = _result?.imagePaths ?? const [];
    final keep = paths.isNotEmpty ? paths[_selectedIndex] : null;
    await _cleanupUnused(paths, keep: keep);

    await ref
        .read(referenceInboxProvider.notifier)
        .saveUrlBookmark(
          widget.url,
          previewState: _result?.state ?? InboxPreviewState.urlReceived,
          previewImagePath: keep,
          title: _result?.title,
        );

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickScreenshotAsPhoto() async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    setState(() => _saving = true);
    await ref.read(referenceInboxProvider.notifier).saveImageFile(picked.path);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final platform = SharedUrlParser.detectPlatform(widget.url);
    final paths = _result?.imagePaths ?? const [];
    final hasPhotos = paths.isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.space20,
          0,
          AppTheme.space20,
          AppTheme.space20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Import from ${platform.label}',
                      key: const Key('added_to_shotti_title'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: () {
                    unawaited(_cleanupUnused(paths));
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              Container(
                height: 184,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: AppColors.surfaceSoft,
                  border: Border.all(color: AppColors.studioBorder),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Checking public post media...',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else if (hasPhotos) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 210,
                  child: Image.file(
                    File(paths[_selectedIndex]),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        PlatformGradientCard(platform: platform, size: 160),
                  ),
                ),
              ),
              if (paths.length > 1) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 58,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: paths.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final selected = index == _selectedIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedIndex = index),
                        child: Container(
                          width: 58,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.studioBorder,
                              width: selected ? 2.4 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.file(
                            File(paths[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                key: const Key('intake_save_as_photo'),
                label: 'Save as Photo',
                variant: AppButtonVariant.brand,
                isLoading: _saving,
                isFullWidth: true,
                onPressed: _saveAsPhoto,
              ),
              const SizedBox(height: 10),
              AppButton(
                key: const Key('intake_save_as_link'),
                label: 'Save as Link',
                variant: AppButtonVariant.secondary,
                isFullWidth: true,
                onPressed: _saving ? null : _saveAsLink,
              ),
            ] else ...[
              Container(
                height: 148,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.studioBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PlatformGradientCard(platform: platform, size: 148),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Text(
                        'Private or no public photo',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                key: const Key('intake_save_as_link'),
                label: 'Save as Link',
                variant: AppButtonVariant.brand,
                isLoading: _saving,
                isFullWidth: true,
                onPressed: _saveAsLink,
              ),
              const SizedBox(height: 10),
              AppButton(
                key: const Key('intake_attach_screenshot'),
                label: 'Pick Screenshot',
                variant: AppButtonVariant.secondary,
                isFullWidth: true,
                onPressed: _saving ? null : _pickScreenshotAsPhoto,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Lightweight `Added to SHOTTI` confirmation shown right after an inbound
/// image share. Offers the fastest next step per entry and never blocks.
class AddedToShottiSheet extends ConsumerWidget {
  const AddedToShottiSheet({super.key, required this.items});

  final List<InboxReference> items;

  static Future<void> show(BuildContext context, List<InboxReference> items) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => AddedToShottiSheet(items: items),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(referenceInboxProvider).value ?? const [];
    final live = {for (final entry in inbox) entry.id: entry};
    final rows = [for (final item in items) live[item.id] ?? item];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space20,
            0,
            AppTheme.space20,
            AppTheme.space16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Added to SHOTTI',
                  key: const Key('added_to_shotti_title'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space4),
              const Text(
                'Ready to shoot on this device.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppTheme.space16),
              for (final item in rows) ...[
                _IntakeRow(item: item),
                const SizedBox(height: AppTheme.space12),
              ],
              AppButton(
                key: const Key('added_to_shotti_done'),
                label: 'Done',
                variant: AppButtonVariant.secondary,
                isFullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntakeRow extends ConsumerWidget {
  const _IntakeRow({required this.item});

  final InboxReference item;

  Future<void> _shoot(BuildContext context, WidgetRef ref) async {
    HapticFeedback.selectionClick();
    final navigator = Navigator.of(context);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final loaded = await loadInboxReferenceIntoCamera(
      camera: ref.read(cameraControllerProvider.notifier),
      item: item,
    );
    if (loaded) {
      navigator.pop();
      router.push('/capture');
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That photo is no longer available on this device.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        InboxThumbnail(item: item),
        const SizedBox(width: AppTheme.space12),
        Expanded(
          child: Text(
            item.displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: AppTheme.space8),
        TextButton(
          key: Key('intake_shoot_${item.id}'),
          style: TextButton.styleFrom(
            minimumSize: const Size(
              AppTheme.minTouchTarget,
              AppTheme.minTouchTarget,
            ),
            foregroundColor: AppColors.primary,
          ),
          onPressed: () => _shoot(context, ref),
          child: const Text(
            'Shoot it',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Mounts above the app shell and presents either [AddedToShottiSheet] (for
/// direct image shares) or [ShareUrlImportSheet] (for URL shares).
class ShareIntakeHost extends ConsumerStatefulWidget {
  const ShareIntakeHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShareIntakeHost> createState() => _ShareIntakeHostState();
}

class _ShareIntakeHostState extends ConsumerState<ShareIntakeHost> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShowPending();
    });
  }

  void _maybeShowPending() {
    if (_showing || !mounted) return;
    final items = ref.read(pendingIntakeProvider);
    if (items.isNotEmpty) {
      _showing = true;
      ref.read(pendingIntakeProvider.notifier).clear();
      AddedToShottiSheet.show(context, items).whenComplete(() {
        _showing = false;
        if (mounted) _maybeShowPending();
      });
      return;
    }

    final url = ref.read(pendingUrlShareProvider);
    if (url != null) {
      _showing = true;
      ref.read(pendingUrlShareProvider.notifier).clear();
      ShareUrlImportSheet.show(context, url).whenComplete(() {
        _showing = false;
        if (mounted) _maybeShowPending();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<InboxReference>>(
      pendingIntakeProvider,
      (_, _) => _maybeShowPending(),
    );
    ref.listen<Uri?>(pendingUrlShareProvider, (_, _) => _maybeShowPending());
    return widget.child;
  }
}
