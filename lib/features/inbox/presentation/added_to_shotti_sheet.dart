import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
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

/// Minimalist, edge-to-edge platform link card with authentic vector brand marks.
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
    final double glyphSize = (size * 0.44).clamp(24.0, 44.0);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: _gradientFor(platform)),
      child: Center(
        child: switch (platform) {
          SharedPlatform.tiktok => CustomPaint(
            size: Size.square(glyphSize),
            painter: const _TikTokLogoPainter(),
          ),
          SharedPlatform.instagram => CustomPaint(
            size: Size.square(glyphSize),
            painter: const _InstagramLogoPainter(),
          ),
          SharedPlatform.facebook => CustomPaint(
            size: Size.square(glyphSize),
            painter: const _FacebookLogoPainter(),
          ),
          SharedPlatform.web => Transform.rotate(
            angle: -math.pi / 4,
            child: Icon(
              Icons.link_rounded,
              color: Colors.white,
              size: glyphSize * 0.92,
            ),
          ),
        },
      ),
    );
  }

  static LinearGradient _gradientFor(SharedPlatform platform) =>
      switch (platform) {
        SharedPlatform.tiktok => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C0C10), Color(0xFF17141B)],
        ),
        SharedPlatform.instagram => const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFFFEDA75),
            Color(0xFFFA7E1E),
            Color(0xFFD62976),
            Color(0xFF962FBF),
          ],
        ),
        SharedPlatform.facebook => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1877F2), Color(0xFF0E5AC0)],
        ),
        SharedPlatform.web => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF231D22), Color(0xFF362832)],
        ),
      };
}

/// Bold vector TikTok note emblem with crisp cyan/magenta chroma offset.
class _TikTokLogoPainter extends CustomPainter {
  const _TikTokLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeWidth = w * 0.19;

    void drawLayer(double dx, double dy, Color color) {
      final Paint strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final Path path = Path()
        ..moveTo(w * 0.44 + dx, h * 0.52 + dy)
        ..cubicTo(
          w * 0.18 + dx,
          h * 0.52 + dy,
          w * 0.14 + dx,
          h * 0.85 + dy,
          w * 0.39 + dx,
          h * 0.87 + dy,
        )
        ..cubicTo(
          w * 0.54 + dx,
          h * 0.88 + dy,
          w * 0.58 + dx,
          h * 0.74 + dy,
          w * 0.58 + dx,
          h * 0.64 + dy,
        )
        ..lineTo(w * 0.58 + dx, h * 0.14 + dy)
        ..cubicTo(
          w * 0.60 + dx,
          h * 0.29 + dy,
          w * 0.73 + dx,
          h * 0.37 + dy,
          w * 0.86 + dx,
          h * 0.37 + dy,
        );
      canvas.drawPath(path, strokePaint);
    }

    final double offset = w * 0.055;
    drawLayer(-offset, -offset * 0.7, const Color(0xFF25F4EE));
    drawLayer(offset, offset * 0.7, const Color(0xFFFE2C55));
    drawLayer(0, 0, Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TikTokLogoPainter oldDelegate) => false;
}

/// Clean vector Instagram camera emblem in pure white.
class _InstagramLogoPainter extends CustomPainter {
  const _InstagramLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double strokeWidth = w * 0.105;

    final Paint strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.10, h * 0.10, w * 0.80, h * 0.80),
        Radius.circular(w * 0.24),
      ),
      strokePaint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.20, strokePaint);
    canvas.drawCircle(Offset(w * 0.72, h * 0.28), w * 0.055, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _InstagramLogoPainter oldDelegate) => false;
}

/// Bold vector Facebook lowercase `f` emblem in pure white.
class _FacebookLogoPainter extends CustomPainter {
  const _FacebookLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.175
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Path stem = Path()
      ..moveTo(w * 0.50, h * 0.88)
      ..lineTo(w * 0.50, h * 0.28)
      ..cubicTo(w * 0.50, h * 0.14, w * 0.58, h * 0.10, w * 0.72, h * 0.11);
    canvas.drawPath(stem, strokePaint);
    canvas.drawLine(
      Offset(w * 0.34, h * 0.46),
      Offset(w * 0.68, h * 0.46),
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FacebookLogoPainter oldDelegate) => false;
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
  bool _savedChosenPhoto = false;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch());
  }

  @override
  void dispose() {
    if (!_savedChosenPhoto && (_result?.imagePaths.isNotEmpty ?? false)) {
      unawaited(_cleanupUnused(_result!.imagePaths));
    }
    super.dispose();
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
    _savedChosenPhoto = saved != null;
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
                      return Semantics(
                        button: true,
                        selected: selected,
                        label: 'Image option ${index + 1}',
                        child: GestureDetector(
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
                  'Added to Shotti',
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
    dismissKeyboard();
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
