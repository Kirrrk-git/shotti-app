import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/router/app_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';

/// Modal bottom sheet allowing users to explore and select pre-bundled
/// sample reference photographs for camera alignment.
class SampleReferenceSheet extends ConsumerStatefulWidget {
  const SampleReferenceSheet({super.key, this.isFromCamera = false});

  final bool isFromCamera;

  static Future<void> show(BuildContext context, {bool isFromCamera = false}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SampleReferenceSheet(isFromCamera: isFromCamera),
    );
  }

  @override
  ConsumerState<SampleReferenceSheet> createState() =>
      _SampleReferenceSheetState();
}

class _SampleReferenceSheetState extends ConsumerState<SampleReferenceSheet> {
  String? _loadingSampleId;

  Future<void> _selectSample(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    setState(() => _loadingSampleId = sample.id);

    final messenger = ScaffoldMessenger.of(context);

    try {
      await ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample);

      if (mounted) {
        final isFromCamera = widget.isFromCamera;
        Navigator.of(context).pop();

        if (!isFromCamera) {
          ref.read(appRouterProvider).push('/capture');
        }

        messenger.showSnackBar(
          SnackBar(
            content: Text('Loaded guide: ${sample.title}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingSampleId = null);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not load sample reference.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    HapticFeedback.selectionClick();
    final isFromCamera = widget.isFromCamera;
    final router = ref.read(appRouterProvider);
    final notifier = ref.read(cameraControllerProvider.notifier);

    Navigator.of(context).pop();

    final imported = await notifier.importReferenceFromGallery();
    if (imported && !isFromCamera) {
      router.push('/capture');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sampleService = ref.watch(sampleReferenceServiceProvider);
    final samples = sampleService.getSampleReferences();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: AppTheme.space12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space20,
                AppTheme.space16,
                AppTheme.space12,
                AppTheme.space8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Try a sample reference',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppTheme.space4),
                        Text(
                          'Choose an inspiration photo to frame over your camera',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'Close sample references sheet',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            Flexible(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppTheme.space20),
                itemCount: samples.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppTheme.space12),
                itemBuilder: (context, index) {
                  final sample = samples[index];
                  final isLoading = _loadingSampleId == sample.id;

                  return _SampleCard(
                    sample: sample,
                    isLoading: isLoading,
                    onTap: () => _selectSample(sample),
                  );
                },
              ),
            ),

            const Divider(height: 1),

            Padding(
              padding: const EdgeInsets.all(AppTheme.space16),
              child: AppButton(
                label: 'Choose photo from your library instead',
                icon: Icons.photo_library_outlined,
                variant: AppButtonVariant.secondary,
                isFullWidth: true,
                onPressed: _pickFromGallery,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({
    required this.sample,
    required this.isLoading,
    required this.onTap,
  });

  final SampleReferenceItem sample;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringPressable(
      pressedScale: 0.98,
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.space12),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              child: SizedBox(
                width: 80,
                height: 100,
                child: Image.asset(
                  sample.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 260,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.surface,
                    child: const Icon(
                      Icons.image_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.space16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusFull,
                          ),
                        ),
                        child: Text(
                          sample.category,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space8),
                  Text(
                    sample.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppTheme.space4),
                  Text(
                    sample.description,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppTheme.space8),
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 14,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          sample.tips,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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
