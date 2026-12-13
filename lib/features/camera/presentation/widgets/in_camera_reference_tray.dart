import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';

/// In-camera modal reference picker giving instant access to:
/// - `Photos` (device system photo picker)
/// - `Saved Queue` (bookmarked references)
/// - `Samples` (curated starter references)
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
    _selectedTab = ref.read(savedLookbookProvider).isNotEmpty ? 1 : 2;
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

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final savedIds = ref.watch(savedLookbookProvider);
    final savedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final samples = ref
        .watch(sampleReferenceServiceProvider)
        .getSampleReferences();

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
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.cameraSurfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      _TraySegmentTab(
                        key: const Key('tray_tab_photos'),
                        label: 'Photos',
                        isSelected: _selectedTab == 0,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTab = 0);
                        },
                      ),
                      _TraySegmentTab(
                        key: const Key('tray_tab_saved'),
                        label: savedItems.isEmpty
                            ? 'Saved Queue'
                            : 'Saved Queue (${savedItems.length})',
                        isSelected: _selectedTab == 1,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTab = 1);
                        },
                      ),
                      _TraySegmentTab(
                        key: const Key('tray_tab_samples'),
                        label: 'Samples',
                        isSelected: _selectedTab == 2,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTab = 2);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              const Divider(height: 1, color: AppColors.cameraDivider),
              Flexible(
                child: switch (_selectedTab) {
                  0 => _buildPhotosTab(),
                  1 => _buildSavedQueueTab(savedItems),
                  _ => _buildSamplesTab(samples),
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

  Widget _buildSavedQueueTab(List<DemoShowcaseItem> savedItems) {
    if (savedItems.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_outline_rounded,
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
              'Bookmark references to queue them here for quick access in Camera.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: AppTheme.space16),
            AppButton(
              label: 'Browse Samples',
              variant: AppButtonVariant.primary,
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedTab = 2);
              },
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
      itemCount: savedItems.length,
      itemBuilder: (context, index) {
        final item = savedItems[index];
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

  Widget _buildSamplesTab(List<SampleReferenceItem> samples) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.space20),
      shrinkWrap: true,
      itemCount: samples.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppTheme.space12),
      itemBuilder: (context, index) {
        final sample = samples[index];
        final isLoading = _loadingSampleId == sample.id;
        return SpringPressable(
          key: Key('tray_sample_${sample.id}'),
          pressedScale: 0.98,
          onTap: isLoading ? null : () => _selectSample(sample),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.space12),
            decoration: BoxDecoration(
              color: AppColors.cameraSurfaceElevated,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(color: AppColors.cameraDivider),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  child: SizedBox(
                    width: 68,
                    height: 84,
                    child: Image.asset(
                      sample.assetPath,
                      fit: BoxFit.cover,
                      cacheWidth: 220,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.clayHighlight.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              sample.category,
                              style: const TextStyle(
                                color: AppColors.blush,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (isLoading)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.clayHighlight,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sample.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sample.tips,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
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

class _TraySegmentTab extends StatelessWidget {
  const _TraySegmentTab({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.state),
            curve: AppMotion.easeOutExpo,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.cameraSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(
                      color: AppColors.clayHighlight.withValues(alpha: 0.6),
                      width: 1,
                    )
                  : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
