import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/added_to_shotti_sheet.dart';
import 'package:shotti_app/features/inbox/presentation/inbox_actions.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_detail_sheet.dart';
import 'package:shotti_app/features/references/presentation/reference_preview_page.dart';
import 'package:shotti_app/features/studio/presentation/widgets/studio_account_sheet.dart';

/// Unified item model for Ready to Shoot (photos, queued samples, and links).
class _ReadyItem {
  const _ReadyItem.inbox(InboxReference item)
    : inboxItem = item,
      sampleItem = null;

  const _ReadyItem.sample(DemoShowcaseItem item)
    : inboxItem = null,
      sampleItem = item;

  final InboxReference? inboxItem;
  final DemoShowcaseItem? sampleItem;

  bool get isUrl =>
      inboxItem?.kind == InboxItemKind.url && inboxItem?.sourceUrl != null;

  bool get isPhoto => !isUrl;

  String get selectionKey => inboxItem != null
      ? 'inbox:${inboxItem!.id}'
      : 'sample:${sampleItem!.sample.id}';

  Key get cardKey => inboxItem != null
      ? Key('studio_inbox_${inboxItem!.id}')
      : Key('studio_queue_${sampleItem!.sample.id}');

  String get semanticLabel => isUrl
      ? 'Open ${inboxItem!.displayTitle}'
      : 'Preview ${inboxItem?.displayTitle ?? sampleItem!.sample.title}';
}

/// Option A Home Workbench (`/studio`) with base-8 spacing (`8/16/24/32`),
/// creative asymmetric Ready to Shoot Bento + full Vault, long-press multi-select
/// deletion, full-screen reference previews, and horizontal Starter carousel.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  final Set<String> _showingStarterRefIds = {};
  final Set<String> _selectedKeys = {};
  bool _isPickingReference = false;

  bool get _isSelecting => _selectedKeys.isNotEmpty;

  Future<void> _pickReferenceAndShoot() async {
    if (_isPickingReference) return;
    HapticFeedback.selectionClick();
    setState(() => _isPickingReference = true);
    try {
      final imported = await ref
          .read(cameraControllerProvider.notifier)
          .importReferenceFromGallery();
      if (imported && mounted) {
        context.push('/capture');
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingReference = false);
      }
    }
  }

  Future<void> _launchSampleInCamera(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample)
          .catchError((_) {}),
    );
    if (mounted) {
      context.push('/capture');
    }
  }

  Future<void> _shootInbox(InboxReference item) async {
    HapticFeedback.selectionClick();
    final loaded = await loadInboxReferenceIntoCamera(
      camera: ref.read(cameraControllerProvider.notifier),
      item: item,
    );
    if (!mounted) return;
    if (loaded) {
      context.push('/capture');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('That photo is no longer available on this device.'),
        ),
      );
    }
  }

  Future<void> _openInboxUrl(InboxReference item) async {
    final url = item.sourceUrl;
    if (url == null) return;
    HapticFeedback.selectionClick();
    final opened = await ref
        .read(shareIntentSourceProvider)
        .openExternalUrl(url);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open link.')));
    }
  }

  void _previewSample(DemoShowcaseItem item) {
    HapticFeedback.selectionClick();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.sample(
        item: item,
        heroTag: 'studio_sample_${item.sample.id}',
        onRecreate: () => _launchSampleInCamera(item.sample),
        onToggleSaved: () {
          HapticFeedback.selectionClick();
          ref.read(savedLookbookProvider.notifier).toggle(item.sample.id);
        },
      ),
    );
  }

  void _previewStarterPair(DemoProfilePair pair) {
    HapticFeedback.selectionClick();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.starterPair(
        pair: pair,
        heroTag: 'studio_starter_${pair.sample.id}',
        onRecreate: () => _launchSampleInCamera(pair.sample),
      ),
    );
  }

  void _previewInboxPhoto(InboxReference item) {
    HapticFeedback.selectionClick();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.inboxPhoto(
        item: item,
        heroTag: 'studio_inbox_${item.id}',
        onRecreate: () => _shootInbox(item),
      ),
    );
  }

  Future<void> _handleReadyItemTap(_ReadyItem entry) async {
    if (_isSelecting) {
      _toggleSelected(entry.selectionKey);
      return;
    }
    if (entry.inboxItem != null) {
      final item = entry.inboxItem!;
      if (entry.isUrl) {
        await _openInboxUrl(item);
      } else {
        _previewInboxPhoto(item);
      }
      return;
    }
    if (entry.sampleItem != null) {
      _previewSample(entry.sampleItem!);
    }
  }

  void _handleReadyItemLongPress(_ReadyItem entry) {
    HapticFeedback.mediumImpact();
    setState(() {
      final key = entry.selectionKey;
      if (!_selectedKeys.add(key)) {
        _selectedKeys.remove(key);
      }
    });
  }

  void _toggleSelected(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selectedKeys.add(key)) {
        _selectedKeys.remove(key);
      }
    });
  }

  void _selectAll(List<_ReadyItem> items) {
    HapticFeedback.selectionClick();
    setState(() {
      for (final item in items) {
        _selectedKeys.add(item.selectionKey);
      }
    });
  }

  void _clearSelection() {
    HapticFeedback.selectionClick();
    setState(() => _selectedKeys.clear());
  }

  Future<void> _deleteSelected(List<_ReadyItem> allItems) async {
    if (_selectedKeys.isEmpty) return;
    HapticFeedback.mediumImpact();
    final keysToDelete = Set<String>.from(_selectedKeys);
    setState(() => _selectedKeys.clear());

    final inboxNotifier = ref.read(referenceInboxProvider.notifier);
    final savedNotifier = ref.read(savedLookbookProvider.notifier);

    for (final entry in allItems) {
      if (!keysToDelete.contains(entry.selectionKey)) continue;
      if (entry.inboxItem != null) {
        await inboxNotifier.delete(entry.inboxItem!.id);
      } else if (entry.sampleItem != null) {
        if (savedNotifier.isSaved(entry.sampleItem!.sample.id)) {
          savedNotifier.toggle(entry.sampleItem!.sample.id);
        }
      }
    }
  }

  void _openVault() {
    HapticFeedback.selectionClick();
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ReadyToShootVaultPage(
          onPreviewInboxPhoto: _previewInboxPhoto,
          onPreviewSample: _previewSample,
          onOpenInboxUrl: _openInboxUrl,
        ),
      ),
    );
  }

  void _toggleStarterPreview(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_showingStarterRefIds.contains(id)) {
        _showingStarterRefIds.remove(id);
      } else {
        _showingStarterRefIds.add(id);
      }
    });
  }

  List<_ReadyItem> _buildReadyItems(
    List<InboxReference> inboxItems,
    List<DemoShowcaseItem> queuedItems,
  ) {
    final photos = inboxItems
        .where((i) => i.kind == InboxItemKind.image)
        .map(_ReadyItem.inbox);
    final samples = queuedItems.map(_ReadyItem.sample);
    final links = inboxItems
        .where((i) => i.kind == InboxItemKind.url)
        .map(_ReadyItem.inbox);
    return [...photos, ...samples, ...links];
  }

  @override
  Widget build(BuildContext context) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final localPairs = recreationsAsync.value ?? const <RecreationPair>[];
    final savedIds = ref.watch(savedLookbookProvider);
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final queuedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final readyItems = _buildReadyItems(inboxItems, queuedItems);
    final starterPacks = DemoShowcaseCatalog.demoProfilePairs;

    // Prune stale selected keys if items were deleted elsewhere.
    final validKeys = readyItems.map((e) => e.selectionKey).toSet();
    _selectedKeys.removeWhere((k) => !validKeys.contains(k));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: ListView(
              padding: const EdgeInsets.only(
                top: AppTheme.space8,
                bottom: AppTheme.floatingNavBottomClearance + 24,
              ),
              children: [
                _buildTopBar(context),
                _ReadyToShootSection(
                  items: readyItems,
                  isSelecting: _isSelecting,
                  selectedKeys: _selectedKeys,
                  isPickingReference: _isPickingReference,
                  onPickReference: _pickReferenceAndShoot,
                  onBrowseReferences: () {
                    HapticFeedback.selectionClick();
                    context.go('/references');
                  },
                  onSeeAll: _openVault,
                  onTapItem: _handleReadyItemTap,
                  onLongPressItem: _handleReadyItemLongPress,
                  onSelectAll: () => _selectAll(readyItems),
                  onCancelSelection: _clearSelection,
                  onDeleteSelected: () => _deleteSelected(readyItems),
                  onTapFanSample: _previewSample,
                ),

                const SizedBox(height: 32),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Divider(height: 1),
                ),
                const SizedBox(height: 24),

                // Archive header: title + tabular count (base-8 rhythm)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your Recreations',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        localPairs.length.toString().padLeft(2, '0'),
                        style: AppTypography.monoTelemetry(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                if (localPairs.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.80,
                          ),
                      itemCount: localPairs.length,
                      itemBuilder: (context, index) {
                        final pair = localPairs[index];
                        return _ContactSheetPairCard(
                          pair: pair,
                          onTap: () =>
                              RecreationDetailSheet.show(context, pair),
                        );
                      },
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                    child: _EmptyRecreationsShowcase(
                      key: const Key('studio_empty_recreate_button'),
                      starterPair: starterPacks.isNotEmpty
                          ? starterPacks.first
                          : null,
                      onTap: () {
                        if (starterPacks.isNotEmpty) {
                          _previewStarterPair(starterPacks.first);
                        } else {
                          HapticFeedback.selectionClick();
                          context.push('/capture');
                        }
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Text(
                      'Starter Reference Pack',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 296,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      scrollDirection: Axis.horizontal,
                      itemCount: starterPacks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 16),
                      itemBuilder: (context, index) {
                        final pair = starterPacks[index];
                        return _StarterCarouselCard(
                          pair: pair,
                          showingRef: _showingStarterRefIds.contains(pair.id),
                          shootButtonKey: index == 0
                              ? const Key('studio_try_sample_button')
                              : null,
                          onToggleReference: () =>
                              _toggleStarterPreview(pair.id),
                          onPreview: () => _previewStarterPair(pair),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final bool isConnected = user != null && !user.isAnonymous;
    final String? avatarUrl = isConnected ? user.avatarUrl : null;
    final String initial = isConnected && user.effectiveName.trim().isNotEmpty
        ? user.effectiveName.trim()[0].toUpperCase()
        : '';

    Widget profileBadge() {
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        return Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.studioBorder, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x142E131B),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _defaultProfileCircle(initial),
            ),
          ),
        );
      }
      return _defaultProfileCircle(initial);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 20, 24),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'shotti',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                color: AppColors.primary,
                height: 1.0,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Open account and settings',
            child: SpringPressable(
              key: const Key('studio_account_button'),
              pressedScale: 0.93,
              onTap: () {
                HapticFeedback.selectionClick();
                StudioAccountSheet.show(context);
              },
              child: SizedBox(
                width: AppTheme.minTouchTarget,
                height: AppTheme.minTouchTarget,
                child: Center(child: profileBadge()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultProfileCircle(String initial) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: initial.isNotEmpty
            ? AppColors.primaryTint
            : const Color(0xFFF7E9EF),
        border: Border.all(color: AppColors.studioBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x102E131B),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: initial.isNotEmpty
          ? Text(
              initial,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            )
          : const Icon(
              Icons.person_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
    );
  }
}

/// Ready to Shoot section with Base-8 spacing, asymmetric visual Bento when
/// populated, `See all` Vault trigger, and inline multi-select delete bar.
class _ReadyToShootSection extends StatelessWidget {
  const _ReadyToShootSection({
    required this.items,
    required this.isSelecting,
    required this.selectedKeys,
    required this.isPickingReference,
    required this.onPickReference,
    required this.onBrowseReferences,
    required this.onSeeAll,
    required this.onTapItem,
    required this.onLongPressItem,
    required this.onSelectAll,
    required this.onCancelSelection,
    required this.onDeleteSelected,
    required this.onTapFanSample,
  });

  final List<_ReadyItem> items;
  final bool isSelecting;
  final Set<String> selectedKeys;
  final bool isPickingReference;
  final VoidCallback onPickReference;
  final VoidCallback onBrowseReferences;
  final VoidCallback onSeeAll;
  final ValueChanged<_ReadyItem> onTapItem;
  final ValueChanged<_ReadyItem> onLongPressItem;
  final VoidCallback onSelectAll;
  final VoidCallback onCancelSelection;
  final VoidCallback onDeleteSelected;
  final ValueChanged<DemoShowcaseItem> onTapFanSample;

  @override
  Widget build(BuildContext context) {
    final isEmpty = items.isEmpty;
    final countLabel = items.length.toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: isSelecting
              ? _SelectionActionBar(
                  selectedCount: selectedKeys.length,
                  allSelected: selectedKeys.length == items.length,
                  onSelectAll: onSelectAll,
                  onCancel: onCancelSelection,
                  onDelete: onDeleteSelected,
                )
              : Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Ready to Shoot',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (!isEmpty) ...[
                      TextButton(
                        key: const Key('studio_see_all_ready_button'),
                        onPressed: onSeeAll,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 40),
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: Text(
                          'See all ($countLabel)',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ] else
                      Text(
                        countLabel,
                        style: AppTypography.monoTelemetry(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
        ),
        if (isEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _FannedPrintStack(onTapSample: onTapFanSample),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: _DominantAddGalleryButton(
                    key: const Key('studio_pick_reference_button'),
                    isLoading: isPickingReference,
                    onTap: onPickReference,
                  ),
                ),
                const SizedBox(width: 16),
                _SecondaryBrowsePill(
                  key: const Key('studio_browse_references_button'),
                  onTap: onBrowseReferences,
                ),
              ],
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _ReadyBentoGrid(
              items: items,
              isSelecting: isSelecting,
              selectedKeys: selectedKeys,
              onTapItem: onTapItem,
              onLongPressItem: onLongPressItem,
              onSeeAll: onSeeAll,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _DominantAddGalleryButton(
              key: const Key('studio_pick_reference_button'),
              isLoading: isPickingReference,
              onTap: onPickReference,
            ),
          ),
        ],
      ],
    );
  }
}

/// Creative asymmetric Bento layout showing up to 3 featured slots on Studio,
/// with an optional `+N more` frosted badge on the final tile when 4+ exist.
class _ReadyBentoGrid extends StatelessWidget {
  const _ReadyBentoGrid({
    required this.items,
    required this.isSelecting,
    required this.selectedKeys,
    required this.onTapItem,
    required this.onLongPressItem,
    required this.onSeeAll,
  });

  final List<_ReadyItem> items;
  final bool isSelecting;
  final Set<String> selectedKeys;
  final ValueChanged<_ReadyItem> onTapItem;
  final ValueChanged<_ReadyItem> onLongPressItem;
  final VoidCallback onSeeAll;

  Widget _tile(_ReadyItem item, {int overflowMoreCount = 0}) {
    final isSelected = selectedKeys.contains(item.selectionKey);
    return _ReadyMediaCard(
      item: item,
      isSelecting: isSelecting,
      isSelected: isSelected,
      overflowMoreCount: overflowMoreCount,
      onTap: () => (!isSelecting && overflowMoreCount > 0)
          ? onSeeAll()
          : onTapItem(item),
      onLongPress: () => onLongPressItem(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (items.length == 1) {
      return SizedBox(height: 184, child: _tile(items[0]));
    }
    if (items.length == 2) {
      return SizedBox(
        height: 176,
        child: Row(
          children: [
            Expanded(child: _tile(items[0])),
            const SizedBox(width: 16),
            Expanded(child: _tile(items[1])),
          ],
        ),
      );
    }

    final extraCount = items.length > 3 ? items.length - 3 : 0;
    return SizedBox(
      height: 248,
      child: Row(
        children: [
          Expanded(flex: 11, child: _tile(items[0])),
          const SizedBox(width: 16),
          Expanded(
            flex: 9,
            child: Column(
              children: [
                Expanded(child: _tile(items[1])),
                const SizedBox(height: 16),
                Expanded(child: _tile(items[2], overflowMoreCount: extraCount)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionActionBar extends StatelessWidget {
  const _SelectionActionBar({
    required this.selectedCount,
    required this.allSelected,
    required this.onSelectAll,
    required this.onCancel,
    required this.onDelete,
  });

  final int selectedCount;
  final bool allSelected;
  final VoidCallback onSelectAll;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$selectedCount selected',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!allSelected)
            TextButton(
              onPressed: onSelectAll,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 40),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text(
                'All',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              minimumSize: const Size(44, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 4),
          FilledButton(
            key: const Key('studio_delete_selected_button'),
            onPressed: onDelete,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(44, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _DominantAddGalleryButton extends StatelessWidget {
  const _DominantAddGalleryButton({
    super.key,
    required this.isLoading,
    required this.onTap,
  });

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add from Gallery',
      child: SpringPressable(
        pressedScale: 0.97,
        onTap: isLoading ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x30C41659),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Add from Gallery',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
                  ),
                ),
        ),
      ),
    );
  }
}

class _SecondaryBrowsePill extends StatelessWidget {
  const _SecondaryBrowsePill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Browse References',
      child: SpringPressable(
        pressedScale: 0.96,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.studioBorder, width: 1.2),
          ),
          alignment: Alignment.center,
          child: const Text(
            'Browse',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating fanned 3-photo stack shown directly on the studio canvas.
class _FannedPrintStack extends StatelessWidget {
  const _FannedPrintStack({required this.onTapSample});

  final ValueChanged<DemoShowcaseItem> onTapSample;

  @override
  Widget build(BuildContext context) {
    final samples = DemoShowcaseCatalog.exploreItems.take(3).toList();
    if (samples.length < 3) return const SizedBox.shrink();

    Widget buildPrint(DemoShowcaseItem item, double angle, double offsetX) {
      return Transform.translate(
        offset: Offset(offsetX, angle == 0 ? -4 : 5),
        child: Transform.rotate(
          angle: angle,
          child: SpringPressable(
            pressedScale: 0.96,
            onTap: () => onTapSample(item),
            child: Container(
              width: 96,
              height: 126,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x262E131B),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13.5),
                child: Image.asset(
                  item.sample.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 280,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 144,
      child: Stack(
        alignment: Alignment.center,
        children: [
          buildPrint(samples[1], -9 * math.pi / 180, -52),
          buildPrint(samples[2], 9 * math.pi / 180, 52),
          buildPrint(samples[0], 0, 0),
        ],
      ),
    );
  }
}

/// Visual-first card for Studio Bento & Vault:
/// - Real photos & queued samples render full-bleed with zero text clutter.
/// - Link bookmarks show the 3-tone platform card + crisp bottom-left
///   diagonal chain-link badge (no dashed borders, no arrows, no 3-dot button).
/// - Long-press selection mode overlays a circular top-right checkbox.
class _ReadyMediaCard extends StatelessWidget {
  const _ReadyMediaCard({
    required this.item,
    required this.isSelecting,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    this.overflowMoreCount = 0,
  });

  final _ReadyItem item;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final int overflowMoreCount;

  Widget _buildMedia() {
    if (item.inboxItem != null) {
      return InboxThumbnail(item: item.inboxItem!, size: 220);
    }
    return Image.asset(
      item.sampleItem!.sample.assetPath,
      fit: BoxFit.cover,
      cacheWidth: 420,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: item.semanticLabel,
      child: GestureDetector(
        key: item.cardKey,
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: isSelected ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 140),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.studioBorder,
                width: isSelected ? 2.5 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x142E131B),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildMedia(),
                if (item.isUrl && overflowMoreCount == 0)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.45),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Transform.rotate(
                        angle: -math.pi / 4,
                        child: const Icon(
                          Icons.link_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                if (overflowMoreCount > 0 && !isSelecting)
                  Container(
                    color: AppColors.obsidian.withValues(alpha: 0.64),
                    alignment: Alignment.center,
                    child: Text(
                      '+$overflowMoreCount more',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (isSelecting)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? AppColors.primary
                            : Colors.black.withValues(alpha: 0.45),
                        border: Border.all(color: Colors.white, width: 1.8),
                      ),
                      alignment: Alignment.center,
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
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

enum _VaultFilter { all, photos, links }

/// Full-screen vault for managing 10-20+ Ready to Shoot items with
/// `All | Photos | Links` filters and long-press multi-select delete.
class _ReadyToShootVaultPage extends ConsumerStatefulWidget {
  const _ReadyToShootVaultPage({
    required this.onPreviewInboxPhoto,
    required this.onPreviewSample,
    required this.onOpenInboxUrl,
  });

  final ValueChanged<InboxReference> onPreviewInboxPhoto;
  final ValueChanged<DemoShowcaseItem> onPreviewSample;
  final Future<void> Function(InboxReference) onOpenInboxUrl;

  @override
  ConsumerState<_ReadyToShootVaultPage> createState() =>
      _ReadyToShootVaultPageState();
}

class _ReadyToShootVaultPageState
    extends ConsumerState<_ReadyToShootVaultPage> {
  _VaultFilter _filter = _VaultFilter.all;
  final Set<String> _selectedKeys = {};

  bool get _isSelecting => _selectedKeys.isNotEmpty;

  void _toggleKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selectedKeys.add(key)) _selectedKeys.remove(key);
    });
  }

  Future<void> _deleteSelected(List<_ReadyItem> allItems) async {
    if (_selectedKeys.isEmpty) return;
    HapticFeedback.mediumImpact();
    final keysToDelete = Set<String>.from(_selectedKeys);
    setState(() => _selectedKeys.clear());

    final inboxNotifier = ref.read(referenceInboxProvider.notifier);
    final savedNotifier = ref.read(savedLookbookProvider.notifier);

    for (final entry in allItems) {
      if (!keysToDelete.contains(entry.selectionKey)) continue;
      if (entry.inboxItem != null) {
        await inboxNotifier.delete(entry.inboxItem!.id);
      } else if (entry.sampleItem != null &&
          savedNotifier.isSaved(entry.sampleItem!.sample.id)) {
        savedNotifier.toggle(entry.sampleItem!.sample.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final queuedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();

    final allItems = <_ReadyItem>[
      ...inboxItems
          .where((i) => i.kind == InboxItemKind.image)
          .map(_ReadyItem.inbox),
      ...queuedItems.map(_ReadyItem.sample),
      ...inboxItems
          .where((i) => i.kind == InboxItemKind.url)
          .map(_ReadyItem.inbox),
    ];

    final filtered = switch (_filter) {
      _VaultFilter.all => allItems,
      _VaultFilter.photos => allItems.where((i) => i.isPhoto).toList(),
      _VaultFilter.links => allItems.where((i) => i.isUrl).toList(),
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Back to Studio',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ready to Shoot',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        filtered.length.toString().padLeft(2, '0'),
                        style: AppTypography.monoTelemetry(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final mode in _VaultFilter.values)
                        ChoiceChip(
                          label: Text(switch (mode) {
                            _VaultFilter.all => 'All',
                            _VaultFilter.photos => 'Photos',
                            _VaultFilter.links => 'Links',
                          }),
                          selected: _filter == mode,
                          onSelected: (_) => setState(() => _filter = mode),
                          selectedColor: AppColors.obsidian,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _filter == mode
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          shape: const StadiumBorder(),
                          showCheckmark: false,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'Nothing here yet',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 0.78,
                              ),
                          itemCount: filtered.length,
                          itemBuilder: (_, index) {
                            final item = filtered[index];
                            return _ReadyMediaCard(
                              item: item,
                              isSelecting: _isSelecting,
                              isSelected: _selectedKeys.contains(
                                item.selectionKey,
                              ),
                              onTap: () {
                                if (_isSelecting) {
                                  _toggleKey(item.selectionKey);
                                } else if (item.inboxItem != null) {
                                  if (item.isUrl) {
                                    widget.onOpenInboxUrl(item.inboxItem!);
                                  } else {
                                    widget.onPreviewInboxPhoto(item.inboxItem!);
                                  }
                                } else if (item.sampleItem != null) {
                                  widget.onPreviewSample(item.sampleItem!);
                                }
                              },
                              onLongPress: () {
                                HapticFeedback.mediumImpact();
                                _toggleKey(item.selectionKey);
                              },
                            );
                          },
                        ),
                ),
                if (_isSelecting)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: _SelectionActionBar(
                      selectedCount: _selectedKeys.length,
                      allSelected: _selectedKeys.length == filtered.length,
                      onSelectAll: () {
                        setState(() {
                          for (final item in filtered) {
                            _selectedKeys.add(item.selectionKey);
                          }
                        });
                      },
                      onCancel: () => setState(() => _selectedKeys.clear()),
                      onDelete: () => _deleteSelected(allItems),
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

/// Contact-sheet recreation tile with floating `REF` corner inset.
class _ContactSheetPairCard extends StatelessWidget {
  const _ContactSheetPairCard({required this.pair, required this.onTap});

  final RecreationPair pair;
  final VoidCallback onTap;

  Widget _buildImage(String path) {
    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 420);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 420,
      errorBuilder: (_, _, _) => Container(
        color: AppColors.surfaceSoft,
        child: const Center(
          child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open ${pair.referenceTitle ?? 'recreation pair'}',
      child: SpringPressable(
        pressedScale: 0.97,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.studioBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x142E131B),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImage(pair.recreationImagePath),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  width: 44,
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x45171216),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildImage(pair.referenceImagePath),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          color: AppColors.obsidian.withValues(alpha: 0.72),
                          padding: const EdgeInsets.symmetric(vertical: 1.5),
                          child: const Text(
                            'REF',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 22, 10, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.obsidian.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                  child: Text(
                    pair.referenceTitle ?? 'Paired Shot',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-bleed horizontal carousel card for Starter Reference Pack.
/// Tapping opens `ReferencePreviewPage` first (with full description + `Recreate`).
class _StarterCarouselCard extends StatelessWidget {
  const _StarterCarouselCard({
    required this.pair,
    required this.showingRef,
    required this.onToggleReference,
    required this.onPreview,
    this.shootButtonKey,
  });

  final DemoProfilePair pair;
  final bool showingRef;
  final VoidCallback onToggleReference;
  final VoidCallback onPreview;
  final Key? shootButtonKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 236,
      child: Semantics(
        button: true,
        label: 'Preview ${pair.title}',
        child: SpringPressable(
          key: shootButtonKey,
          pressedScale: 0.97,
          onTap: onPreview,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.studioBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x162E131B),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: 'studio_starter_${pair.sample.id}',
                  child: RecreationReferenceStage(
                    recreationWidget: Image.asset(
                      pair.recreationAsset,
                      fit: BoxFit.cover,
                      cacheWidth: 640,
                      errorBuilder: (_, _, _) =>
                          Container(color: AppColors.surfaceSoft),
                    ),
                    referenceWidget: Image.asset(
                      pair.referenceAsset,
                      fit: BoxFit.cover,
                      cacheWidth: 640,
                      errorBuilder: (_, _, _) =>
                          Container(color: AppColors.surfaceSoft),
                    ),
                    showingReference: showingRef,
                    onToggleReference: onToggleReference,
                    onTryInCamera: null,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.obsidian.withValues(alpha: 0.86),
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pair.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pair.sample.tips,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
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

/// Tactile stacked-print showcase for the empty Your Recreations state.
class _EmptyRecreationsShowcase extends StatelessWidget {
  const _EmptyRecreationsShowcase({
    super.key,
    required this.starterPair,
    required this.onTap,
  });

  final DemoProfilePair? starterPair;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ctaLabel = starterPair != null ? 'Try first look' : 'Open camera';

    return Semantics(
      button: true,
      label: 'No recreations yet. $ctaLabel.',
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: AppColors.surfaceWarm,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.studioBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 96,
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 10,
                      top: 6,
                      child: Transform.rotate(
                        angle: -0.10,
                        child: _EmptyMiniPrint(
                          assetPath: starterPair?.referenceAsset,
                          fallbackColor: AppColors.primaryTint,
                          tag: 'REF',
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 4,
                      child: Transform.rotate(
                        angle: 0.08,
                        child: _EmptyMiniPrint(
                          assetPath: starterPair?.recreationAsset,
                          fallbackColor: AppColors.obsidian,
                          tag: 'SHOT',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'No recreations yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pair a reference shot with your own capture.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.obsidian,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        ctaLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMiniPrint extends StatelessWidget {
  const _EmptyMiniPrint({
    required this.assetPath,
    required this.fallbackColor,
    required this.tag,
  });

  final String? assetPath;
  final Color fallbackColor;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 58,
      decoration: BoxDecoration(
        color: fallbackColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E2E131B),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: assetPath != null
          ? Image.asset(
              assetPath!,
              fit: BoxFit.cover,
              cacheWidth: 180,
              errorBuilder: (_, _, _) => _fallbackTag(),
            )
          : _fallbackTag(),
    );
  }

  Widget _fallbackTag() {
    return Center(
      child: Text(
        tag,
        style: AppTypography.monoTelemetry(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: fallbackColor == AppColors.obsidian
              ? Colors.white
              : AppColors.primary,
        ),
      ),
    );
  }
}
