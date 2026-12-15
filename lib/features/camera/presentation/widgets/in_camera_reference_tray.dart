import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/camera/data/device_gallery_service.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/inbox_actions.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

/// Fixed-height in-camera modal reference picker with identical 3-column grid
/// rhythm across both tabs:
/// - `Photos`: Live device photo gallery preview + `All Photos` system picker tile
/// - `Saved`: Bookmarked references & saved inbox photos
class InCameraReferenceTray extends ConsumerStatefulWidget {
  const InCameraReferenceTray({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const InCameraReferenceTray(),
    );
  }

  @override
  ConsumerState<InCameraReferenceTray> createState() =>
      _InCameraReferenceTrayState();
}

class _InCameraReferenceTrayState extends ConsumerState<InCameraReferenceTray> {
  static const SliverGridDelegateWithFixedCrossAxisCount _gridDelegate =
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.80,
      );

  static const EdgeInsets _gridPadding = EdgeInsets.fromLTRB(16, 14, 16, 20);
  static const double _tileRadius = 14.0;

  int _selectedTab = 0;
  String? _loadingTileId;
  bool _isPickingPhoto = false;
  bool _isLoadingGallery = true;
  bool _isRequestingPermission = false;
  GalleryAccessStatus _galleryStatus = GalleryAccessStatus.unsupported;
  List<DeviceGalleryPhoto> _devicePhotos = const <DeviceGalleryPhoto>[];

  @override
  void initState() {
    super.initState();
    _loadGalleryPreview();
  }

  Future<void> _loadGalleryPreview() async {
    final galleryService = ref.read(deviceGalleryServiceProvider);
    final status = await galleryService.checkPermission();
    if (!mounted) return;

    if (status == GalleryAccessStatus.granted ||
        status == GalleryAccessStatus.limited) {
      final photos = await galleryService.loadRecentPhotos(limit: 48);
      if (!mounted) return;
      setState(() {
        _galleryStatus = status;
        _devicePhotos = photos;
        _isLoadingGallery = false;
      });
      return;
    }

    setState(() {
      _galleryStatus = status;
      _devicePhotos = const <DeviceGalleryPhoto>[];
      _isLoadingGallery = false;
    });
  }

  Future<void> _requestGalleryPermission() async {
    if (_isRequestingPermission) return;
    HapticFeedback.selectionClick();
    setState(() => _isRequestingPermission = true);

    final galleryService = ref.read(deviceGalleryServiceProvider);
    final status = await galleryService.requestPermission();
    if (!mounted) return;

    if (status == GalleryAccessStatus.granted ||
        status == GalleryAccessStatus.limited) {
      setState(() {
        _isRequestingPermission = false;
        _isLoadingGallery = true;
        _galleryStatus = status;
      });
      final photos = await galleryService.loadRecentPhotos(limit: 48);
      if (!mounted) return;
      setState(() {
        _devicePhotos = photos;
        _isLoadingGallery = false;
      });
      return;
    }

    setState(() {
      _isRequestingPermission = false;
      _galleryStatus = status;
    });
  }

  Future<void> _pickFromDevicePhotos() async {
    if (_isPickingPhoto) return;
    HapticFeedback.selectionClick();
    setState(() => _isPickingPhoto = true);

    final notifier = ref.read(cameraControllerProvider.notifier);
    final imported = await notifier.importReferenceFromGallery();

    if (!mounted) return;
    setState(() => _isPickingPhoto = false);
    if (imported) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _selectDevicePhoto(DeviceGalleryPhoto photo) async {
    if (_loadingTileId != null) return;
    HapticFeedback.selectionClick();
    setState(() => _loadingTileId = 'gallery_${photo.id}');

    final galleryService = ref.read(deviceGalleryServiceProvider);
    final path = await galleryService.resolvePhotoToFilePath(photo);
    if (!mounted) return;

    if (path != null && path.isNotEmpty) {
      final loaded = await ref
          .read(cameraControllerProvider.notifier)
          .setReferenceFromFile(
            path,
            id: 'gallery_${photo.id}',
            title: 'Gallery photo',
          );
      if (!mounted) return;
      if (loaded) {
        Navigator.of(context).pop();
        return;
      }
    }

    setState(() => _loadingTileId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: const Text('Could not load that photo.'),
      ),
    );
  }

  Future<void> _selectSample(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    setState(() => _loadingTileId = sample.id);

    try {
      await ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingTileId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            elevation: 0,
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: const Text('Could not load reference.'),
          ),
        );
      }
    }
  }

  Future<void> _selectInboxItem(InboxReference item) async {
    HapticFeedback.selectionClick();
    setState(() => _loadingTileId = item.id);
    final loaded = await loadInboxReferenceIntoCamera(
      camera: ref.read(cameraControllerProvider.notifier),
      item: item,
    );
    if (!mounted) return;
    if (loaded) {
      Navigator.of(context).pop();
    } else {
      setState(() => _loadingTileId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          elevation: 0,
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: const Text(
            'That saved photo is no longer available on device.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final savedIds = ref.watch(savedLookbookProvider);
    final savedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final inboxPhotos =
        (ref.watch(referenceInboxProvider).value ?? const <InboxReference>[])
            .where((item) => item.isShootable && item.imagePath != null)
            .toList();
    final totalSavedCount = inboxPhotos.length + savedItems.length;

    final double screenHeight = MediaQuery.sizeOf(context).height;
    final double sheetHeight = math.min(
      screenHeight * 0.68,
      (screenHeight * 0.64).clamp(400.0, 540.0),
    );
    final bool isBusyLoading = _isPickingPhoto || _loadingTileId != null;

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: SizedBox(
        height: sheetHeight,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.darkroomSheet,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLarge),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: AppTheme.space12),
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space20,
                    AppTheme.space12,
                    AppTheme.space12,
                    AppTheme.space8,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Choose Reference',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (cameraState.hasReference)
                        TextButton(
                          key: const Key('tray_clear_reference_button'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(cameraControllerProvider.notifier)
                                .clearReference();
                            Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text('Clear'),
                        ),
                      Semantics(
                        button: true,
                        label: 'Close reference tray',
                        child: SpringPressable(
                          pressedScale: 0.90,
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: CameraSoftIcon(
                                type: CameraSoftIconType.close,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space20,
                  ),
                  child: AbsorbPointer(
                    absorbing: isBusyLoading,
                    child: LiquidRubberSwitcher<int>(
                      darkMode: true,
                      height: 48,
                      selectedValue: _selectedTab,
                      onChanged: (next) => setState(() => _selectedTab = next),
                      items: [
                        const LiquidSegmentItem(
                          key: Key('tray_tab_photos'),
                          value: 0,
                          label: 'Photos',
                        ),
                        LiquidSegmentItem(
                          key: const Key('tray_tab_saved'),
                          value: 1,
                          label: 'Saved',
                          badgeCount: totalSavedCount,
                          semanticLabel: 'Saved references ($totalSavedCount)',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space12),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AbsorbPointer(
                        absorbing: isBusyLoading,
                        child: AnimatedSwitcher(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.state,
                          ),
                          switchInCurve: AppMotion.easeOutExpo,
                          switchOutCurve: Curves.easeOut,
                          child: KeyedSubtree(
                            key: ValueKey<int>(_selectedTab),
                            child: switch (_selectedTab) {
                              0 => _buildPhotosTab(),
                              _ => _buildSavedQueueTab(inboxPhotos, savedItems),
                            },
                          ),
                        ),
                      ),
                      if (isBusyLoading)
                        Positioned.fill(
                          child: ColoredBox(
                            color: AppColors.darkroomCanvas.withValues(
                              alpha: 0.68,
                            ),
                            child: Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(
                                    sigmaX: 14,
                                    sigmaY: 14,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 11,
                                    ),
                                    color: AppColors.darkroomSheet.withValues(
                                      alpha: 0.92,
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.0,
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Text(
                                          'Loading reference...',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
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

  Widget _buildPhotosTab() {
    if (_isLoadingGallery) {
      if (_galleryStatus == GalleryAccessStatus.unsupported ||
          _devicePhotos.isEmpty) {
        return _buildPhotosImportFallback();
      }

      return GridView.builder(
        padding: _gridPadding,
        gridDelegate: _gridDelegate,
        itemCount: 9,
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.darkroomSurface,
            borderRadius: BorderRadius.circular(_tileRadius),
          ),
        ),
      );
    }

    if (_galleryStatus == GalleryAccessStatus.denied) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CameraSoftIcon(
                type: CameraSoftIconType.gallery,
                size: 32,
                color: Colors.white70,
              ),
              const SizedBox(height: 12),
              const Text(
                'Preview your gallery',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Allow photo access to browse recent shots right here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              AppButton(
                key: const Key('tray_grant_gallery_access_button'),
                label: 'Allow Photo Access',
                variant: AppButtonVariant.primary,
                isLoading: _isRequestingPermission,
                onPressed: _requestGalleryPermission,
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('tray_pick_from_photos_button'),
                onPressed: _isPickingPhoto ? null : _pickFromDevicePhotos,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white70,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(
                  _isPickingPhoto
                      ? 'Opening photos...'
                      : 'Browse system photos',
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_galleryStatus == GalleryAccessStatus.unsupported ||
        _devicePhotos.isEmpty) {
      return _buildPhotosImportFallback();
    }

    return GridView.builder(
      padding: _gridPadding,
      gridDelegate: _gridDelegate,
      itemCount: 1 + _devicePhotos.length,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Semantics(
            button: true,
            label: 'Open system photo picker',
            child: SpringPressable(
              key: const Key('tray_pick_from_photos_button'),
              pressedScale: 0.96,
              onTap: _isPickingPhoto ? null : _pickFromDevicePhotos,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.darkroomSurface,
                  borderRadius: BorderRadius.circular(_tileRadius),
                ),
                padding: const EdgeInsets.all(10),
                child: _isPickingPhoto
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            CameraSoftIcon(
                              type: CameraSoftIconType.gallery,
                              size: 24,
                              color: Colors.white,
                            ),
                            SizedBox(height: 7),
                            Text(
                              'All Photos',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          );
        }

        final photo = _devicePhotos[index - 1];
        final tileKey = 'gallery_${photo.id}';
        final isLoading = _loadingTileId == tileKey;

        return SpringPressable(
          key: Key('tray_gallery_${photo.id}'),
          pressedScale: 0.96,
          onTap: isLoading ? null : () => _selectDevicePhoto(photo),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_tileRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo.thumbnailBytes != null)
                  Image.memory(
                    photo.thumbnailBytes!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.darkroomSurface,
                      child: Center(
                        child: CameraSoftIcon(
                          type: CameraSoftIconType.gallery,
                          color: Colors.white38,
                          size: 20,
                        ),
                      ),
                    ),
                  )
                else if (photo.filePath != null && photo.filePath!.isNotEmpty)
                  Image.file(
                    File(photo.filePath!),
                    fit: BoxFit.cover,
                    cacheWidth: 300,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.darkroomSurface,
                      child: Center(
                        child: CameraSoftIcon(
                          type: CameraSoftIconType.gallery,
                          color: Colors.white38,
                          size: 20,
                        ),
                      ),
                    ),
                  )
                else
                  const ColoredBox(
                    color: AppColors.darkroomSurface,
                    child: Center(
                      child: CameraSoftIcon(
                        type: CameraSoftIconType.gallery,
                        color: Colors.white38,
                        size: 20,
                      ),
                    ),
                  ),
                if (isLoading)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotosImportFallback() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CameraSoftIcon(
              type: CameraSoftIconType.gallery,
              size: 32,
              color: Colors.white54,
            ),
            const SizedBox(height: AppTheme.space12),
            const Text(
              'Import from your photos',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pick any inspiration photo from your device. It stays private and never burns into your shot.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            AppButton(
              key: const Key('tray_pick_from_photos_button'),
              label: 'Pick from Device Photos',
              variant: AppButtonVariant.primary,
              isLoading: _isPickingPhoto,
              onPressed: _pickFromDevicePhotos,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedQueueTab(
    List<InboxReference> inboxPhotos,
    List<DemoShowcaseItem> savedItems,
  ) {
    final totalCount = inboxPhotos.length + savedItems.length;
    if (totalCount == 0) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ShottiBookmarkIcon(
                filled: false,
                size: 32,
                color: Colors.white54,
              ),
              const SizedBox(height: AppTheme.space12),
              const Text(
                'No saved references yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bookmark looks in Discover or share photos to Shotti to keep them ready here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              AppButton(
                key: const Key('tray_explore_discover_button'),
                label: 'Explore Discover',
                variant: AppButtonVariant.primary,
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  ref.read(cameraControllerProvider.notifier).clearReference();
                  Navigator.of(context).pop();
                  router?.go('/references');
                },
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: _gridPadding,
      gridDelegate: _gridDelegate,
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index < inboxPhotos.length) {
          final inboxItem = inboxPhotos[index];
          final isLoading = _loadingTileId == inboxItem.id;
          final path = inboxItem.imagePath!;
          return SpringPressable(
            key: Key('tray_inbox_${inboxItem.id}'),
            pressedScale: 0.96,
            onTap: isLoading ? null : () => _selectInboxItem(inboxItem),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_tileRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  path.startsWith('assets/')
                      ? Image.asset(path, fit: BoxFit.cover, cacheWidth: 320)
                      : Image.file(
                          File(path),
                          fit: BoxFit.cover,
                          cacheWidth: 320,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.darkroomSurface,
                            child: Center(
                              child: CameraSoftIcon(
                                type: CameraSoftIconType.gallery,
                                color: Colors.white54,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.72),
                        ],
                        stops: const [0.58, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 7,
                    child: Text(
                      inboxItem.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isLoading)
                    Container(
                      color: Colors.black45,
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        final item = savedItems[index - inboxPhotos.length];
        final isLoading = _loadingTileId == item.sample.id;
        return SpringPressable(
          key: Key('tray_saved_${item.sample.id}'),
          pressedScale: 0.96,
          onTap: isLoading ? null : () => _selectSample(item.sample),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_tileRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  item.sample.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.72),
                      ],
                      stops: const [0.58, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 7,
                  child: Text(
                    item.sample.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isLoading)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
