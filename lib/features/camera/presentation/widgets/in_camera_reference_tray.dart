import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/inbox_actions.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

/// In-camera modal reference picker giving instant access to:
/// - `Photos` (device system photo picker)
/// - `Saved` (bookmarked references & saved inbox photos)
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
  late int _selectedTab;
  String? _loadingSampleId;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    final hasInboxPhotos =
        (ref.read(referenceInboxProvider).value ?? const <InboxReference>[])
            .any((item) => item.isShootable);
    _selectedTab =
        (hasInboxPhotos || ref.read(savedLookbookProvider).isNotEmpty) ? 1 : 0;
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

  Future<void> _selectSample(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    setState(() => _loadingSampleId = sample.id);

    try {
      await ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingSampleId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not load reference.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _selectInboxItem(InboxReference item) async {
    HapticFeedback.selectionClick();
    setState(() => _loadingSampleId = item.id);
    final loaded = await loadInboxReferenceIntoCamera(
      camera: ref.read(cameraControllerProvider.notifier),
      item: item,
    );
    if (!mounted) return;
    if (loaded) {
      Navigator.of(context).pop();
    } else {
      setState(() => _loadingSampleId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('That saved photo is no longer available on device.'),
          backgroundColor: AppColors.error,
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

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        decoration: const BoxDecoration(
          color: AppColors.cameraSurface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: AppTheme.space12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cameraDivider,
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
                          foregroundColor: AppColors.coralVibrant,
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Clear'),
                      ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: 'Close reference tray',
                      foregroundColor: Colors.white,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space20,
                ),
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
              const SizedBox(height: AppTheme.space12),
              const Divider(height: 1, color: AppColors.cameraDivider),
              Flexible(
                child: switch (_selectedTab) {
                  0 => _buildPhotosTab(),
                  _ => _buildSavedQueueTab(inboxPhotos, savedItems),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotosTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.space20),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.space20),
        decoration: BoxDecoration(
          color: AppColors.cameraSurfaceElevated,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: AppColors.cameraDivider),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 36,
              color: AppColors.clayHighlight,
            ),
            const SizedBox(height: AppTheme.space12),
            const Text(
              'Import from your photos',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTheme.space8),
            const Text(
              'Pick any inspiration photo or screenshot from your device. It stays private and never burns into your capture.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppTheme.space20),
            AppButton(
              key: const Key('tray_pick_from_photos_button'),
              label: 'Pick from Device Photos',
              icon: Icons.add_photo_alternate_outlined,
              isFullWidth: true,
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
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ShottiBookmarkIcon(
              filled: false,
              size: 34,
              color: Colors.white54,
            ),
            const SizedBox(height: AppTheme.space12),
            const Text(
              'No saved references yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            const Text(
              'Bookmark references or share photos to Shotti for quick access in Camera.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: AppTheme.space16),
            AppButton(
              label: 'Pick from Device Photos',
              icon: Icons.add_photo_alternate_outlined,
              variant: AppButtonVariant.primary,
              isLoading: _isPickingPhoto,
              onPressed: _pickFromDevicePhotos,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(AppTheme.space20),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index < inboxPhotos.length) {
          final inboxItem = inboxPhotos[index];
          final isLoading = _loadingSampleId == inboxItem.id;
          final path = inboxItem.imagePath!;
          return SpringPressable(
            key: Key('tray_inbox_${inboxItem.id}'),
            pressedScale: 0.97,
            onTap: isLoading ? null : () => _selectInboxItem(inboxItem),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  path.startsWith('assets/')
                      ? Image.asset(path, fit: BoxFit.cover, cacheWidth: 400)
                      : Image.file(
                          File(path),
                          fit: BoxFit.cover,
                          cacheWidth: 400,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.cameraSurfaceElevated,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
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
                        stops: const [0.55, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      inboxItem.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isLoading)
                    Container(
                      color: Colors.black45,
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.clayHighlight,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        final item = savedItems[index - inboxPhotos.length];
        final isLoading = _loadingSampleId == item.sample.id;
        return SpringPressable(
          key: Key('tray_saved_${item.sample.id}'),
          pressedScale: 0.97,
          onTap: isLoading ? null : () => _selectSample(item.sample),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  item.sample.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 400,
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
                      stops: const [0.55, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Text(
                    item.sample.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isLoading)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.clayHighlight,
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
