import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/app_error_view.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_dialog.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/studio_page_header.dart';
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
import 'package:shotti_app/features/studio/presentation/vault_folders_provider.dart';
import 'package:shotti_app/features/studio/presentation/widgets/studio_account_sheet.dart';

/// Unified item model for Your References (saved photos, bookmarked looks, and links).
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

  DateTime get createdAt => inboxItem?.createdAt ?? DateTime.now();

  String get displayTitle =>
      inboxItem?.displayTitle ?? sampleItem!.sample.title;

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

enum _RefFolderFilter { all, photos, links }

enum _FolderViewMode { grid, list }

enum _DateFilterMode { allTime, month, day, range }

enum _EmptyEmblemKind { references, links, recreations }

const List<String> _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _monthYearKey(DateTime dt) => '${dt.year}-${dt.month}';

String _monthYearLabel(DateTime dt) =>
    '${_fullMonths[dt.month - 1]}, ${dt.year}';

String _shortDayLabel(DateTime dt) =>
    '${dt.day} ${_shortMonths[dt.month - 1]}, ${dt.year}';

String _shortSpanDay(DateTime dt) => '${dt.day} ${_shortMonths[dt.month - 1]}';

String _formatTimeOfDay(DateTime dt) {
  final int hour24 = dt.hour;
  final int hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
  final String minute = dt.minute.toString().padLeft(2, '0');
  final String suffix = hour24 >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $suffix';
}

String _extractLinkHeadline(InboxReference item) {
  final String? explicit = item.title?.trim();
  if (explicit != null && explicit.isNotEmpty) return explicit;
  final Uri? uri = Uri.tryParse(item.sourceUrl ?? '');
  if (uri != null) {
    for (final seg in uri.pathSegments) {
      final clean = seg.trim();
      if (clean.startsWith('@') && clean.length > 1) {
        return clean;
      }
    }
  }
  return '${item.platform.label} Post';
}

String _extractLinkDomain(InboxReference item) {
  final Uri? uri = Uri.tryParse(item.sourceUrl ?? '');
  final String host = (uri?.host ?? '').trim().toLowerCase();
  if (host.isEmpty) return item.platform.label;
  if (host.startsWith('www.')) return host.substring(4);
  return host;
}

String _timelineGroupLabel(DateTime dt, DateTime now) {
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime day = DateTime(dt.year, dt.month, dt.day);
  final int diffDays = today.difference(day).inDays;
  if (diffDays == 0) return 'Today';
  if (diffDays == 1) return 'Yesterday';
  if (diffDays > 1 && diffDays <= 6) {
    return _weekdays[day.weekday - 1];
  }
  return _shortDayLabel(dt);
}

class _DateFilterSpec {
  const _DateFilterSpec._({
    required this.mode,
    this.monthKey,
    this.monthLabel,
    this.day,
    this.range,
  });

  const _DateFilterSpec.allTime() : this._(mode: _DateFilterMode.allTime);

  const _DateFilterSpec.month({
    required String monthKey,
    required String monthLabel,
  }) : this._(
         mode: _DateFilterMode.month,
         monthKey: monthKey,
         monthLabel: monthLabel,
       );

  _DateFilterSpec.day(DateTime day)
    : this._(
        mode: _DateFilterMode.day,
        day: DateTime(day.year, day.month, day.day),
      );

  _DateFilterSpec.range(DateTimeRange range)
    : this._(
        mode: _DateFilterMode.range,
        range: DateTimeRange(
          start: DateTime(range.start.year, range.start.month, range.start.day),
          end: DateTime(range.end.year, range.end.month, range.end.day),
        ),
      );

  final _DateFilterMode mode;
  final String? monthKey;
  final String? monthLabel;
  final DateTime? day;
  final DateTimeRange? range;

  bool get isFiltered => mode != _DateFilterMode.allTime;

  String get displayLabel => switch (mode) {
    _DateFilterMode.allTime => 'All Time',
    _DateFilterMode.month => monthLabel ?? 'Month',
    _DateFilterMode.day => day != null ? _shortDayLabel(day!) : 'Day',
    _DateFilterMode.range =>
      range != null
          ? '${_shortSpanDay(range!.start)} – ${_shortSpanDay(range!.end)}'
          : 'Range',
  };

  bool matches(DateTime dt) {
    switch (mode) {
      case _DateFilterMode.allTime:
        return true;
      case _DateFilterMode.month:
        return _monthYearKey(dt) == monthKey;
      case _DateFilterMode.day:
        final d = day;
        if (d == null) return true;
        return dt.year == d.year && dt.month == d.month && dt.day == d.day;
      case _DateFilterMode.range:
        final r = range;
        if (r == null) return true;
        final normalized = DateTime(dt.year, dt.month, dt.day);
        return !normalized.isBefore(r.start) && !normalized.isAfter(r.end);
    }
  }
}

class _TimelineGroup<T> {
  const _TimelineGroup({required this.label, required this.items});

  final String label;
  final List<T> items;
}

List<_TimelineGroup<T>> _groupByTimeline<T>(
  List<T> items,
  DateTime Function(T) dateOf,
) {
  final List<T> sorted = List<T>.from(items)
    ..sort((a, b) => dateOf(b).compareTo(dateOf(a)));

  final DateTime now = DateTime.now();
  final Map<String, List<T>> buckets = <String, List<T>>{};
  for (final item in sorted) {
    final String label = _timelineGroupLabel(dateOf(item), now);
    buckets.putIfAbsent(label, () => <T>[]).add(item);
  }
  return buckets.entries
      .map((entry) => _TimelineGroup<T>(label: entry.key, items: entry.value))
      .toList(growable: false);
}

List<MapEntry<String, String>> _distinctMonths<T>(
  List<T> items,
  DateTime Function(T) dateOf,
) {
  final List<T> sorted = List<T>.from(items)
    ..sort((a, b) => dateOf(b).compareTo(dateOf(a)));
  final Map<String, String> seen = <String, String>{};
  for (final item in sorted) {
    final dt = dateOf(item);
    seen.putIfAbsent(_monthYearKey(dt), () => _monthYearLabel(dt));
  }
  return seen.entries.toList(growable: false);
}

/// Personal Vault (`/studio`) keeping `Your References` (with custom folders +
/// dedicated `Links` folder) and `Your Recreations`, zero starter packs.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchOpen = false;
  String _searchQuery = '';
  bool _isPickingReference = false;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_handleSearchFocusChanged);
  }

  void _handleSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchFocusNode
      ..removeListener(_handleSearchFocusChanged)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<InboxReference?> _pickPhotoFromGallery({
    String? assignToFolderId,
  }) async {
    if (_isPickingReference) return null;
    HapticFeedback.selectionClick();
    setState(() => _isPickingReference = true);
    try {
      final List<XFile> picked = await ImagePicker().pickMultiImage();
      if (picked.isEmpty) return null;

      final List<InboxReference> saved = <InboxReference>[];
      var failedCount = 0;
      for (final XFile file in picked) {
        if (file.path.isEmpty) {
          failedCount++;
          continue;
        }
        final InboxReference? reference = await ref
            .read(referenceInboxProvider.notifier)
            .saveImageFile(file.path);
        if (reference == null) {
          failedCount++;
        } else {
          saved.add(reference);
        }
      }

      if (saved.isEmpty) {
        if (mounted) {
          ShottiToast.show(
            context,
            message: 'Could not import photo',
            type: ShottiToastType.error,
          );
        }
        return null;
      }

      if (assignToFolderId != null) {
        try {
          await ref.read(vaultFoldersProvider.notifier).addItemsToFolder(
            assignToFolderId,
            [for (final InboxReference item in saved) 'inbox:${item.id}'],
          );
        } catch (_) {
          if (mounted) {
            ShottiToast.show(
              context,
              message: 'Saved photos, but could not add them to this folder',
              type: ShottiToastType.warning,
            );
          }
        }
      }

      if (mounted) {
        ShottiToast.show(
          context,
          message: saved.length == 1
              ? 'Photo saved to Vault'
              : '${saved.length} photos saved to Vault',
          type: ShottiToastType.success,
        );
        if (failedCount > 0) {
          ShottiToast.show(
            context,
            message: failedCount == 1
                ? '1 photo could not be imported'
                : '$failedCount photos could not be imported',
            type: ShottiToastType.error,
          );
        }
      }
      return saved.first;
    } catch (_) {
      if (mounted) {
        ShottiToast.show(
          context,
          message: 'Could not import photo',
          type: ShottiToastType.error,
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _isPickingReference = false);
      }
    }
  }

  Future<void> _launchSampleInCamera(SampleReferenceItem sample) async {
    HapticFeedback.selectionClick();
    dismissKeyboard();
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
    dismissKeyboard();
    final loaded = await loadInboxReferenceIntoCamera(
      camera: ref.read(cameraControllerProvider.notifier),
      item: item,
    );
    if (!mounted) return;
    if (loaded) {
      context.push('/capture');
    } else {
      ShottiToast.show(
        context,
        message: 'That photo is no longer on this device',
        type: ShottiToastType.warning,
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
      ShottiToast.show(
        context,
        message: 'Could not open link',
        type: ShottiToastType.error,
      );
    }
  }

  void _previewSample(DemoShowcaseItem item, {String? heroTag}) {
    HapticFeedback.selectionClick();
    dismissKeyboard();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.sample(
        item: item,
        heroTag: heroTag ?? 'studio_sample_${item.sample.id}',
        sourceBorderRadius: heroTag != null ? 20.0 : 14.0,
        onRecreate: () => _launchSampleInCamera(item.sample),
        onToggleSaved: () {
          HapticFeedback.selectionClick();
          final notifier = ref.read(savedLookbookProvider.notifier);
          notifier.toggle(item.sample.id);
          final bool nowSaved = notifier.isSaved(item.sample.id);
          if (mounted) {
            ShottiToast.show(
              context,
              message: nowSaved
                  ? 'Saved "${item.sample.title}"'
                  : 'Removed "${item.sample.title}"',
              type: nowSaved ? ShottiToastType.success : ShottiToastType.info,
            );
          }
        },
      ),
    );
  }

  void _previewInboxPhoto(InboxReference item, {String? heroTag}) {
    HapticFeedback.selectionClick();
    dismissKeyboard();
    ReferencePreviewPage.show(
      context,
      ReferencePreviewPage.inboxPhoto(
        item: item,
        heroTag: heroTag ?? 'studio_inbox_${item.id}',
        sourceBorderRadius: heroTag != null ? 20.0 : 14.0,
        onRecreate: () => _shootInbox(item),
      ),
    );
  }

  Future<void> _showCreateFolderDialog({bool openFolderAfter = false}) async {
    HapticFeedback.selectionClick();
    final VaultFolder? created = await _promptFolderNameDialog(
      context: context,
      title: 'New folder',
      confirmLabel: 'Create',
    );
    if (created != null && mounted) {
      ShottiToast.show(
        context,
        message: 'Created "${created.name}"',
        type: ShottiToastType.success,
      );
      if (openFolderAfter) {
        _openReferencesFolders();
      }
    }
  }

  Future<void> _showReferencesQuickActions() async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: 'Add to Your References',
          children: [
            _SheetActionTile(
              icon: Icons.add_photo_alternate_outlined,
              label: 'Add Photos from Gallery',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(_pickPhotoFromGallery());
              },
            ),
            const SizedBox(height: 8),
            _SheetActionTile(
              icon: Icons.create_new_folder_outlined,
              label: 'New Folder',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(_showCreateFolderDialog(openFolderAfter: true));
              },
            ),
          ],
        );
      },
    );
  }

  void _openReferencesFolders() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _YourReferencesFoldersPage(
          onPickPhoto: (folderId) =>
              _pickPhotoFromGallery(assignToFolderId: folderId),
          onPreviewInboxPhoto: _previewInboxPhoto,
          onPreviewSample: _previewSample,
          onOpenInboxUrl: _openInboxUrl,
        ),
      ),
    );
  }

  void _openRecreationsArchive() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const _RecreationsArchivePage()),
    );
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
    final combined = [...photos, ...samples, ...links];
    combined.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return combined;
  }

  String _referencesSubtitle(
    List<_ReadyItem> readyItems,
    List<VaultFolder> customFolders,
  ) {
    final int folderCount = customFolders.length + 3;
    if (readyItems.isEmpty) {
      return '$folderCount Folders, tap + to add';
    }
    return '$folderCount Folders, ${readyItems.length} Saved';
  }

  Widget _buildReadyPreviewMedia(_ReadyItem entry) {
    if (entry.inboxItem != null) {
      return InboxThumbnail(item: entry.inboxItem!, size: 150);
    }
    return Image.asset(
      entry.sampleItem!.sample.assetPath,
      fit: BoxFit.cover,
      cacheWidth: 280,
    );
  }

  Widget _buildPairPreviewMedia(RecreationPair pair) {
    final String path = pair.recreationImagePath;
    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 280);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 280,
      errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.surfaceSoft),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final rawPairs = recreationsAsync.value ?? const <RecreationPair>[];
    final sortedPairs = List<RecreationPair>.from(rawPairs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final savedIds = ref.watch(savedLookbookProvider);
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final queuedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final readyItems = _buildReadyItems(inboxItems, queuedItems);
    final List<_ReadyItem> readyPhotos = readyItems
        .where((i) => i.isPhoto)
        .take(12)
        .toList();
    final customFolders = ref.watch(vaultFoldersProvider);

    final bool isInitialLoading =
        recreationsAsync.isLoading &&
        !recreationsAsync.hasValue &&
        readyItems.isEmpty;
    final bool hasFatalError =
        recreationsAsync.hasError &&
        !recreationsAsync.hasValue &&
        readyItems.isEmpty;

    final String query = _searchQuery.trim().toLowerCase();
    final bool showReferencesPocket =
        query.isEmpty ||
        'your references'.contains(query) ||
        customFolders.any((f) => f.name.toLowerCase().contains(query)) ||
        readyItems.any((r) => r.displayTitle.toLowerCase().contains(query));
    final bool showRecreationsPocket =
        query.isEmpty ||
        'your recreations'.contains(query) ||
        sortedPairs.any(
          (p) =>
              (p.referenceTitle ?? 'Paired Shot').toLowerCase().contains(
                query,
              ) ||
              (p.notes ?? '').toLowerCase().contains(query),
        );

    final List<_ReadyItem> matchedReady = query.isEmpty
        ? const []
        : readyItems
              .where((i) => i.displayTitle.toLowerCase().contains(query))
              .take(8)
              .toList();

    return PopScope(
      canPop: !_isSearchOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSearchOpen) {
          HapticFeedback.selectionClick();
          _searchController.clear();
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() {
            _isSearchOpen = false;
            _searchQuery = '';
          });
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context),
                AnimatedSize(
                  duration: AppMotion.resolveDuration(
                    context,
                    const Duration(milliseconds: 220),
                  ),
                  curve: AppMotion.easeOutExpo,
                  alignment: Alignment.topCenter,
                  child: _isSearchOpen
                      ? _buildSearchField()
                      : const SizedBox.shrink(),
                ),
                if (isInitialLoading)
                  const Expanded(
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.obsidian,
                        ),
                      ),
                    ),
                  )
                else if (hasFatalError)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          24,
                          0,
                          24,
                          AppTheme.floatingNavBottomClearance,
                        ),
                        child: AppErrorView(
                          title: 'Could not load Vault',
                          message: 'Your local gallery did not open cleanly. Tap retry to reload.',
                          retryLabel: 'Retry',
                          onRetry: () =>
                              ref.invalidate(recreationsControllerProvider),
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        24,
                        10,
                        24,
                        AppTheme.floatingNavBottomClearance + 28,
                      ),
                      children: [
                        if (query.isNotEmpty && matchedReady.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text(
                              'Matching references',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 112,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: matchedReady.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (_, idx) {
                                final item = matchedReady[idx];
                                return SizedBox(
                                  width: 84,
                                  child: _ReadyMediaCard(
                                    item: item,
                                    heroTag: item.inboxItem != null
                                        ? 'studio_search_inbox_${item.inboxItem!.id}'
                                        : 'studio_search_sample_${item.sampleItem!.sample.id}',
                                    isSelecting: false,
                                    isSelected: false,
                                    onTap: () {
                                      if (item.inboxItem != null) {
                                        if (item.isUrl) {
                                          unawaited(
                                            _openInboxUrl(item.inboxItem!),
                                          );
                                        } else {
                                          _previewInboxPhoto(
                                            item.inboxItem!,
                                            heroTag:
                                                'studio_search_inbox_${item.inboxItem!.id}',
                                          );
                                        }
                                      } else if (item.sampleItem != null) {
                                        _previewSample(
                                          item.sampleItem!,
                                          heroTag:
                                              'studio_search_sample_${item.sampleItem!.sample.id}',
                                        );
                                      }
                                    },
                                    onLongPress: () {},
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],
                        if (showReferencesPocket) ...[
                          _FrostedVaultPocket(
                            key: const Key('vault_saved_looks_pocket'),
                            title: 'Your References',
                            subtitle: _referencesSubtitle(
                              readyItems,
                              customFolders,
                            ),
                            backShellColors: const [
                              Color(0xFFFFE7EE),
                              Color(0xFFFBD0DB),
                              Color(0xFFF4B8C9),
                            ],
                            glassTopColor: const Color(0x36F46E93),
                            glassBottomColor: const Color(0x6CE86B92),
                            ambientShadowColor: const Color(0x20D94A78),
                            idlePhaseOffset: 0.0,
                            previewWidgets: readyItems
                                .take(4)
                                .map(_buildReadyPreviewMedia)
                                .toList(),
                            actionButtonKey: const Key(
                              'studio_pick_reference_button',
                            ),
                            actionIcon: Icons.add_rounded,
                            actionTooltip: 'Add to Your References',
                            isActionLoading: _isPickingReference,
                            onActionTap: _showReferencesQuickActions,
                            onTap: _openReferencesFolders,
                          ),
                          const SizedBox(height: 28),
                        ],
                        if (showRecreationsPocket)
                          _FrostedVaultPocket(
                            key: const Key('vault_recreations_pocket'),
                            title: 'Your Recreations',
                            subtitle: sortedPairs.isNotEmpty
                                ? '${sortedPairs.length} '
                                      '${sortedPairs.length == 1 ? 'Matched Pair' : 'Matched Pairs'}'
                                : 'Tap + to shoot your first pair',
                            backShellColors: const [
                              Color(0xFFE9EEFF),
                              Color(0xFFD5DDFC),
                              Color(0xFFBAC6FA),
                            ],
                            glassTopColor: const Color(0x366B82F6),
                            glassBottomColor: const Color(0x6C7288F5),
                            ambientShadowColor: const Color(0x20526BE0),
                            idlePhaseOffset: 0.42,
                            previewWidgets: sortedPairs
                                .take(4)
                                .map(_buildPairPreviewMedia)
                                .toList(),
                            actionButtonKey: const Key(
                              'studio_empty_recreate_button',
                            ),
                            actionIcon: Icons.add_rounded,
                            actionTooltip: 'Open camera',
                            onActionTap: () {
                              HapticFeedback.selectionClick();
                              dismissKeyboard();
                              context.push('/capture');
                            },
                            onTap: _openRecreationsArchive,
                          ),
                        if (query.isEmpty) ...[
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              const Text(
                                'Ready to Shoot',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              if (readyPhotos.isNotEmpty)
                                Semantics(
                                  button: true,
                                  label: 'See all references',
                                  child: SpringPressable(
                                    pressedScale: 0.96,
                                    onTap: _openReferencesFolders,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 84,
                                        minHeight: AppTheme.minTouchTarget,
                                      ),
                                      child: Center(
                                        widthFactor: 1.0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x10171216),
                                                blurRadius: 10,
                                                offset: Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'See all',
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              SizedBox(width: 2),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                                color: AppColors.textSecondary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (readyPhotos.isNotEmpty)
                            _ReadyToShootCarousel(
                              items: readyPhotos,
                              mediaBuilder: _buildReadyPreviewMedia,
                              onTapItem: (item, heroTag) {
                                if (item.inboxItem != null) {
                                  _previewInboxPhoto(
                                    item.inboxItem!,
                                    heroTag: heroTag,
                                  );
                                } else if (item.sampleItem != null) {
                                  _previewSample(
                                    item.sampleItem!,
                                    heroTag: heroTag,
                                  );
                                }
                              },
                              onShootItem: (item) {
                                if (item.inboxItem != null) {
                                  unawaited(_shootInbox(item.inboxItem!));
                                } else if (item.sampleItem != null) {
                                  unawaited(
                                    _launchSampleInCamera(
                                      item.sampleItem!.sample,
                                    ),
                                  );
                                }
                              },
                            )
                          else
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0D171216),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF4F4F6),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.camera_enhance_outlined,
                                          size: 20,
                                          color: AppColors.obsidian,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'No references ready yet',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Import a photo or save looks from Discover to frame live.',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                height: 1.35,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SpringPressable(
                                          pressedScale: 0.96,
                                          onTap: () => unawaited(
                                            _pickPhotoFromGallery(),
                                          ),
                                          child: Container(
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: AppColors.obsidian,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            alignment: Alignment.center,
                                            child: const Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.add_rounded,
                                                  size: 17,
                                                  color: Colors.white,
                                                ),
                                                SizedBox(width: 5),
                                                Text(
                                                  'Add Photo',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SpringPressable(
                                          pressedScale: 0.96,
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            context.go('/references');
                                          },
                                          child: Container(
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF4F4F6),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            alignment: Alignment.center,
                                            child: const Text(
                                              'Discover',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                        if (!showReferencesPocket && !showRecreationsPocket)
                          const Padding(
                            padding: EdgeInsets.only(top: 64),
                            child: Center(
                              child: Text(
                                'No results found',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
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

  Widget _buildSearchField() {
    final bool isFocused = _searchFocusNode.hasFocus;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: AnimatedContainer(
        key: const Key('vault_search_container'),
        duration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 180),
        ),
        curve: Curves.easeOutCubic,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isFocused ? AppColors.obsidian : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0E171216),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ShottiSearchIcon(
              size: 20,
              color: AppColors.textSecondary.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextSelectionTheme(
                data: TextSelectionThemeData(
                  cursorColor: AppColors.obsidian,
                  selectionColor: AppColors.obsidian.withValues(alpha: 0.18),
                  selectionHandleColor: AppColors.obsidian,
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search Vault',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary.withValues(alpha: 0.56),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSecondary.withValues(alpha: 0.72),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final bool isConnected = user != null && !user.isAnonymous;
    final String? avatarUrl = isConnected ? user.avatarUrl : null;
    final String rawName = isConnected ? user.effectiveName.trim() : '';
    final String firstName = rawName.isEmpty
        ? ''
        : rawName.split(RegExp(r'\s+')).first;
    final String initial = firstName.isNotEmpty
        ? firstName[0].toUpperCase()
        : '';

    Widget profileBadge() {
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        return Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x162E131B),
                blurRadius: 12,
                offset: Offset(0, 4),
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

    return StudioPageHeader(
      title: 'Vault',
      padding: const EdgeInsets.fromLTRB(24, 10, 20, 12),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            toggled: _isSearchOpen,
            label: _isSearchOpen ? 'Close search' : 'Search Vault',
            child: Tooltip(
              message: _isSearchOpen ? 'Close search' : 'Search Vault',
              child: SpringPressable(
                key: const Key('vault_search_button'),
                pressedScale: 0.92,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isSearchOpen = !_isSearchOpen;
                    if (!_isSearchOpen) {
                      _searchFocusNode.unfocus();
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  });
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _isSearchOpen ? AppColors.obsidian : Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x142E131B),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: _isSearchOpen
                      ? const Icon(
                          Icons.close_rounded,
                          size: 22,
                          color: Colors.white,
                        )
                      : const ShottiSearchIcon(
                          size: 22,
                          color: AppColors.textPrimary,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: 'Open account and settings',
            child: SpringPressable(
              key: const Key('studio_account_button'),
              pressedScale: 0.94,
              onTap: () {
                HapticFeedback.selectionClick();
                StudioAccountSheet.show(context);
              },
              child: profileBadge(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultProfileCircle(String initial) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: initial.isNotEmpty ? const Color(0xFFE9EAEE) : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x142E131B),
            blurRadius: 12,
            offset: Offset(0, 4),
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
                color: AppColors.obsidian,
              ),
            )
          : const ShottiProfileIcon(size: 23, color: AppColors.textPrimary),
    );
  }
}

/// Minimalist fine-line empty emblem used across empty Vault pockets and folders.
class _EmptyPocketEmblem extends StatelessWidget {
  const _EmptyPocketEmblem({required this.kind, this.size = 34});

  final _EmptyEmblemKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmptyEmblemPainter(
          kind: kind,
          color: AppColors.textPrimary.withValues(alpha: 0.30),
        ),
      ),
    );
  }
}

class _EmptyEmblemPainter extends CustomPainter {
  const _EmptyEmblemPainter({required this.kind, required this.color});

  final _EmptyEmblemKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.048).clamp(1.2, 2.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case _EmptyEmblemKind.references:
        final double pad = w * 0.14;
        final double len = w * 0.22;
        final double r = w * 0.10;
        final Path brackets = Path()
          // Top-left
          ..moveTo(pad, pad + len)
          ..lineTo(pad, pad + r)
          ..quadraticBezierTo(pad, pad, pad + r, pad)
          ..lineTo(pad + len, pad)
          // Top-right
          ..moveTo(w - pad - len, pad)
          ..lineTo(w - pad - r, pad)
          ..quadraticBezierTo(w - pad, pad, w - pad, pad + r)
          ..lineTo(w - pad, pad + len)
          // Bottom-left
          ..moveTo(pad, h - pad - len)
          ..lineTo(pad, h - pad - r)
          ..quadraticBezierTo(pad, h - pad, pad + r, h - pad)
          ..lineTo(pad + len, h - pad)
          // Bottom-right
          ..moveTo(w - pad - len, h - pad)
          ..lineTo(w - pad - r, h - pad)
          ..quadraticBezierTo(w - pad, h - pad, w - pad, h - pad - r)
          ..lineTo(w - pad, h - pad - len);
        canvas.drawPath(brackets, stroke);

        // Minimal center + crosshair
        canvas.drawLine(
          Offset(w * 0.50, h * 0.38),
          Offset(w * 0.50, h * 0.62),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.38, h * 0.50),
          Offset(w * 0.62, h * 0.50),
          stroke,
        );
        break;

      case _EmptyEmblemKind.recreations:
        final RRect backCard = RRect.fromLTRBR(
          w * 0.14,
          h * 0.14,
          w * 0.64,
          h * 0.74,
          Radius.circular(w * 0.14),
        );
        final RRect frontCard = RRect.fromLTRBR(
          w * 0.36,
          h * 0.26,
          w * 0.86,
          h * 0.86,
          Radius.circular(w * 0.14),
        );
        canvas.drawRRect(backCard, stroke);
        canvas.drawRRect(frontCard, stroke);
        break;

      case _EmptyEmblemKind.links:
        canvas.save();
        canvas.translate(w * 0.50, h * 0.50);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(-w * 0.14, 0),
              width: w * 0.36,
              height: w * 0.22,
            ),
            Radius.circular(w * 0.11),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * 0.14, 0),
              width: w * 0.36,
              height: w * 0.22,
            ),
            Radius.circular(w * 0.11),
          ),
          stroke,
        );
        canvas.restore();
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyEmblemPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color;
  }
}

/// Builds the sculpted main Vault folder back silhouette with an integrated
/// top-left index tab flowing smoothly into the shoulder.
Path _buildMainFolderBackPath(Size size) {
  final double w = size.width;
  final double h = size.height;
  const double rTopLeft = 22.0;
  const double rShoulder = 20.0;
  const double rBottom = 24.0;
  const double tabDrop = 11.0;

  return Path()
    ..moveTo(0, rTopLeft)
    ..quadraticBezierTo(0, 0, rTopLeft, 0)
    ..lineTo(w * 0.34, 0)
    ..cubicTo(w * 0.40, 0, w * 0.42, tabDrop, w * 0.48, tabDrop)
    ..lineTo(w - rShoulder, tabDrop)
    ..quadraticBezierTo(w, tabDrop, w, tabDrop + rShoulder)
    ..lineTo(w, h - rBottom)
    ..quadraticBezierTo(w, h, w - rBottom, h)
    ..lineTo(rBottom, h)
    ..quadraticBezierTo(0, h, 0, h - rBottom)
    ..close();
}

/// Builds the contoured lower frosted glass pocket with an ergonomic central
/// thumb scoop along the top lip.
Path _buildMainFolderFrontPath(Size size) {
  final double w = size.width;
  final double h = size.height;
  const double rTop = 20.0;
  const double rBottom = 24.0;
  const double scoop = 10.0;

  return Path()
    ..moveTo(0, rTop)
    ..quadraticBezierTo(0, 0, rTop, 0)
    ..lineTo(w * 0.30, 0)
    ..cubicTo(w * 0.37, 0, w * 0.39, scoop, w * 0.45, scoop)
    ..lineTo(w * 0.55, scoop)
    ..cubicTo(w * 0.61, scoop, w * 0.63, 0, w * 0.70, 0)
    ..lineTo(w - rTop, 0)
    ..quadraticBezierTo(w, 0, w, rTop)
    ..lineTo(w, h - rBottom)
    ..quadraticBezierTo(w, h, w - rBottom, h)
    ..lineTo(rBottom, h)
    ..quadraticBezierTo(0, h, 0, h - rBottom)
    ..close();
}

/// Top edge only for the contoured glass pocket sheen highlight.
Path _buildMainFolderFrontTopEdgePath(Size size) {
  final double w = size.width;
  const double rTop = 20.0;
  const double scoop = 10.0;

  return Path()
    ..moveTo(0, rTop)
    ..quadraticBezierTo(0, 0, rTop, 0)
    ..lineTo(w * 0.30, 0)
    ..cubicTo(w * 0.37, 0, w * 0.39, scoop, w * 0.45, scoop)
    ..lineTo(w * 0.55, scoop)
    ..cubicTo(w * 0.61, scoop, w * 0.63, 0, w * 0.70, 0)
    ..lineTo(w - rTop, 0)
    ..quadraticBezierTo(w, 0, w, rTop);
}

class _MainFolderBackClipper extends CustomClipper<Path> {
  const _MainFolderBackClipper();

  @override
  Path getClip(Size size) => _buildMainFolderBackPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _MainFolderFrontClipper extends CustomClipper<Path> {
  const _MainFolderFrontClipper();

  @override
  Path getClip(Size size) => _buildMainFolderFrontPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _MainFolderShadowPainter extends CustomPainter {
  const _MainFolderShadowPainter({required this.shadowColor});

  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildMainFolderBackPath(size).shift(const Offset(0, 8));
    canvas.drawPath(
      path,
      Paint()
        ..color = shadowColor
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(covariant _MainFolderShadowPainter oldDelegate) =>
      oldDelegate.shadowColor != shadowColor;
}

class _MainFolderRimPainter extends CustomPainter {
  const _MainFolderRimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _buildMainFolderBackPath(size),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MainFolderFrontTopEdgePainter extends CustomPainter {
  const _MainFolderFrontTopEdgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frontPath = _buildMainFolderFrontPath(size);
    canvas.drawPath(
      frontPath.shift(const Offset(0, -2.5)),
      Paint()
        ..color = const Color(0x22171216)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      _buildMainFolderFrontTopEdgePath(size),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.66)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FolderIdlePose {
  const _FolderIdlePose({
    required this.lift,
    required this.scalePop,
    required this.fanOut,
    required this.flapOpen,
  });

  static const zero = _FolderIdlePose(
    lift: 0.0,
    scalePop: 0.0,
    fanOut: 0.0,
    flapOpen: 0.0,
  );

  final double lift;
  final double scalePop;
  final double fanOut;
  final double flapOpen;
}

/// Calm, subtle 2-beat ambient folder idle choreography:
/// Beat 1: Gentle simultaneous breath-lift across all cards.
/// Beat 2: Poised peek lift where the pocket opens slightly and cards settle smoothly.
_FolderIdlePose _computeFolderIdlePose(double phase) {
  final double p = phase.clamp(0.0, 1.0);
  if (p < 0.34) return _FolderIdlePose.zero;

  // Beat 1: Gentle simultaneous breath-lift (0.34..0.52)
  if (p < 0.52) {
    final double u = (p - 0.34) / 0.18;
    final double arc = math.sin(u * math.pi);
    return _FolderIdlePose(
      lift: arc * 0.42,
      scalePop: arc * 0.012,
      fanOut: arc * 0.18,
      flapOpen: arc * 0.24,
    );
  }

  if (p < 0.68) return _FolderIdlePose.zero;

  // Beat 2: Soft poised peek (0.68..0.92)
  if (p < 0.92) {
    final double t;
    if (p < 0.77) {
      t = Curves.easeInOutSine.transform(((p - 0.68) / 0.09).clamp(0.0, 1.0));
    } else if (p < 0.83) {
      t = 1.0;
    } else {
      t =
          1.0 -
          Curves.easeInOutSine.transform(((p - 0.83) / 0.09).clamp(0.0, 1.0));
    }
    return _FolderIdlePose(
      lift: t * 0.62,
      scalePop: t * 0.016,
      fanOut: t * 0.45,
      flapOpen: t * 0.38,
    );
  }

  return _FolderIdlePose.zero;
}

/// Sculpted frosted collection pocket with integrated index tab, contoured glass
/// thumb scoop, pastel depth gradient, lively outward breathing lip, and
/// excited simultaneous card hops + extrusion peek.
class _FrostedVaultPocket extends StatefulWidget {
  const _FrostedVaultPocket({
    super.key,
    required this.title,
    required this.subtitle,
    required this.backShellColors,
    required this.glassTopColor,
    required this.glassBottomColor,
    required this.ambientShadowColor,
    required this.previewWidgets,
    required this.actionButtonKey,
    required this.actionIcon,
    required this.actionTooltip,
    required this.onActionTap,
    required this.onTap,
    this.idlePhaseOffset = 0.0,
    this.isActionLoading = false,
  });

  final String title;
  final String subtitle;
  final List<Color> backShellColors;
  final Color glassTopColor;
  final Color glassBottomColor;
  final Color ambientShadowColor;
  final List<Widget> previewWidgets;
  final Key actionButtonKey;
  final IconData actionIcon;
  final String actionTooltip;
  final VoidCallback onActionTap;
  final VoidCallback onTap;
  final double idlePhaseOffset;
  final bool isActionLoading;

  @override
  State<_FrostedVaultPocket> createState() => _FrostedVaultPocketState();
}

class _FrostedVaultPocketState extends State<_FrostedVaultPocket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idleController;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      if (_idleController.isAnimating) _idleController.stop();
    } else if (!_idleController.isAnimating) {
      _idleController.repeat();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: '${widget.title}. ${widget.subtitle}',
          child: SpringPressable(
            pressedScale: 0.98,
            onTap: widget.onTap,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _idleController,
                builder: (context, _) {
                  final double rawPhase =
                      (_idleController.value + widget.idlePhaseOffset) % 1.0;
                  final _FolderIdlePose idle = reduceMotion
                      ? _FolderIdlePose.zero
                      : _computeFolderIdlePose(rawPhase);

                  return SizedBox(
                    height: 164,
                    child: CustomPaint(
                      painter: _MainFolderShadowPainter(
                        shadowColor: widget.ambientShadowColor,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          // 0. Diagonal pastel back shell + soft radial top light sheen + back rim behind cards
                          ClipPath(
                            clipper: const _MainFolderBackClipper(),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: widget.backShellColors,
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          center: const Alignment(0, -0.75),
                                          radius: 1.05,
                                          colors: [
                                            Colors.white.withValues(
                                              alpha: 0.36,
                                            ),
                                            Colors.white.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _MainFolderRimPainter(),
                                    ),
                                  ),
                                ),
                                // Subtle top-left manila tab accent
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  width: 150,
                                  height: 24,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.white.withValues(
                                              alpha: 0.30,
                                            ),
                                            Colors.white.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // 1. Floating cards layered cleanly IN FRONT OF back shell & outline
                          if (widget.previewWidgets.isNotEmpty)
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 18,
                              bottom: 16,
                              child: _PocketPeekStrip(
                                previewWidgets: widget.previewWidgets,
                                idlePose: idle,
                              ),
                            )
                          else
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 20,
                              bottom: 16,
                              child: _EmptyFolderGhostCards(idlePose: idle),
                            ),

                          // 2. Contoured frosted acrylic lower pocket opening outward subtly
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 92,
                            child: Transform(
                              alignment: Alignment.bottomCenter,
                              transform: Matrix4.diagonal3Values(
                                1.0 + idle.flapOpen * 0.009,
                                1.0 - idle.flapOpen * 0.042,
                                1.0,
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipPath(
                                    clipper: const _MainFolderFrontClipper(),
                                    child: BackdropFilter(
                                      filter: ui.ImageFilter.blur(
                                        sigmaX: 2.5,
                                        sigmaY: 2.5,
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: 0.24,
                                              ),
                                              Color.lerp(
                                                widget.glassTopColor,
                                                Colors.white,
                                                0.10,
                                              )!,
                                              widget.glassBottomColor,
                                            ],
                                            stops: const [0.0, 0.24, 1.0],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const IgnorePointer(
                                    child: CustomPaint(
                                      painter: _MainFolderFrontTopEdgePainter(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 4. Embedded white circular quick-action button
                          Positioned(
                            right: 14,
                            bottom: 14,
                            child: Semantics(
                              button: true,
                              label: widget.actionTooltip,
                              child: Tooltip(
                                message: widget.actionTooltip,
                                child: SpringPressable(
                                  key: widget.actionButtonKey,
                                  pressedScale: 0.90,
                                  onTap: widget.isActionLoading
                                      ? null
                                      : widget.onActionTap,
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Color(0x22171216),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: widget.isActionLoading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: AppColors.obsidian,
                                            ),
                                          )
                                        : Icon(
                                            widget.actionIcon,
                                            size: 22,
                                            color: AppColors.textPrimary,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          button: true,
          label: 'Open ${widget.title}',
          child: SpringPressable(
            pressedScale: 0.97,
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(width: 18),
                      Flexible(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.35,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.textSecondary.withValues(alpha: 0.72),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PocketPeekStrip extends StatelessWidget {
  const _PocketPeekStrip({
    required this.previewWidgets,
    this.idlePose = _FolderIdlePose.zero,
  });

  final List<Widget> previewWidgets;
  final _FolderIdlePose idlePose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        final int count = math.min(previewWidgets.length, 4);

        final List<double> angles = switch (count) {
          1 => const [-0.030],
          2 => const [-0.045, 0.045],
          3 => const [-0.035, 0.015, 0.040],
          _ => const [-0.025, -0.045, 0.025, 0.035],
        };
        final List<double> topOffsets = switch (count) {
          1 => const [2.0],
          2 => const [6.0, 2.0],
          3 => const [7.0, 2.0, 5.0],
          _ => const [7.0, 2.0, 4.0, 6.0],
        };

        // Paint non-sequentially so middle cards tuck naturally behind foreground left/right cards.
        final List<int> zOrder = switch (count) {
          1 => const [0],
          2 => const [0, 1],
          3 => const [1, 0, 2],
          _ => const [2, 1, 0, 3],
        };

        final double cardWidth = switch (count) {
          1 => (width * 0.34).clamp(84.0, 114.0),
          2 => (width * 0.32).clamp(80.0, 108.0),
          3 => (width * 0.305).clamp(76.0, 104.0),
          _ => (width * 0.285).clamp(72.0, 98.0),
        };

        final List<double> leftPositions;
        if (count == 1) {
          leftPositions = [(width - cardWidth) / 2];
        } else if (count == 2) {
          final double pairSpan = cardWidth * 1.72;
          final double startX = (width - pairSpan) / 2;
          leftPositions = [startX, startX + pairSpan - cardWidth];
        } else {
          final double step = (width - cardWidth) / (count - 1);
          leftPositions = List<double>.generate(count, (i) => step * i);
        }

        final double jumpY = -9.0 * idlePose.lift;
        final double scale = 1.0 + idlePose.scalePop;

        double fanNorm(int idx) {
          if (count <= 1) return 0.0;
          return (idx / (count - 1)) * 2.0 - 1.0;
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final int i in zOrder)
              Positioned(
                left: leftPositions[i] + fanNorm(i) * 3.0 * idlePose.fanOut,
                top: topOffsets[i] + jumpY,
                width: cardWidth,
                height: (height - topOffsets[i] - 4).clamp(58.0, height),
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.bottomCenter,
                  child: Transform.rotate(
                    angle: angles[i] + fanNorm(i) * 0.026 * idlePose.fanOut,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white,
                        border: Border.all(color: Colors.white, width: 2.0),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1C2E131B),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: previewWidgets[i],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Faint staggered dashed card silhouettes hinting that photos/pairs slide
/// inside the folder pocket when empty.
class _EmptyFolderGhostCards extends StatelessWidget {
  const _EmptyFolderGhostCards({this.idlePose = _FolderIdlePose.zero});

  final _FolderIdlePose idlePose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        final double cardWidth = (width * 0.30).clamp(72.0, 98.0);
        const List<double> angles = [-0.045, 0.0, 0.045];
        const List<double> topOffsets = [8.0, 2.0, 6.0];
        const List<int> zOrder = [1, 0, 2];
        final double span = math.min(width, cardWidth * 2.55);
        final double startX = (width - span) / 2;
        final double step = (span - cardWidth) / 2;
        final List<double> leftPositions = [
          startX,
          startX + step,
          startX + step * 2,
        ];
        final double jumpY = -6.0 * idlePose.lift;
        final double scale = 1.0 + idlePose.scalePop * 0.6;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final int i in zOrder)
              Positioned(
                left: leftPositions[i] + (i - 1) * 2.5 * idlePose.fanOut,
                top: topOffsets[i] + jumpY,
                width: cardWidth,
                height: (height - topOffsets[i] - 4).clamp(58.0, height),
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.bottomCenter,
                  child: Transform.rotate(
                    angle: angles[i] + (i - 1) * 0.02 * idlePose.fanOut,
                    child: CustomPaint(
                      painter: _DashedRoundedRectPainter(
                        borderRadius: 16,
                        strokeColor: Colors.white.withValues(alpha: 0.78),
                        fillColor: Colors.white.withValues(alpha: 0.34),
                      ),
                      child: Align(
                        alignment: const Alignment(0, -0.35),
                        child: Icon(
                          i == 1
                              ? Icons.photo_outlined
                              : Icons.crop_original_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.borderRadius,
    required this.strokeColor,
    required this.fillColor,
  });

  final double borderRadius;
  final Color strokeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(borderRadius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    final Path path = Path()..addRRect(rrect.deflate(0.75));
    final Paint strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    const double dashLength = 5.0;
    const double gapLength = 4.0;
    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double nextDistance = math.min(
          distance + dashLength,
          metric.length,
        );
        canvas.drawPath(
          metric.extractPath(distance, nextDistance),
          strokePaint,
        );
        distance = nextDistance + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.fillColor != fillColor;
}

/// Gliding circle Grid/List view toggle with outline unselected & solid black selected icons.
class _FolderViewModeToggle extends StatelessWidget {
  const _FolderViewModeToggle({required this.mode, required this.onChanged});

  final _FolderViewMode mode;
  final ValueChanged<_FolderViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 290),
    );
    return Container(
      width: 82,
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x122E131B),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: const Cubic(0.25, 0.85, 0.35, 1.0),
            alignment: mode == _FolderViewMode.grid
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x18171216),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  selected: mode == _FolderViewMode.grid,
                  label: 'Grid folder view',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(_FolderViewMode.grid);
                    },
                    child: Center(
                      child: Icon(
                        mode == _FolderViewMode.grid
                            ? Icons.grid_view_rounded
                            : Icons.grid_view_outlined,
                        size: 20,
                        color: mode == _FolderViewMode.grid
                            ? AppColors.obsidian
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: mode == _FolderViewMode.list,
                  label: 'List folder view',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(_FolderViewMode.list);
                    },
                    child: Center(
                      child: Icon(
                        mode == _FolderViewMode.list
                            ? Icons.view_agenda_rounded
                            : Icons.view_agenda_outlined,
                        size: 20,
                        color: mode == _FolderViewMode.list
                            ? AppColors.obsidian
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Neutral cool-gray gliding filter bar (`All`, `Photos`, `Links`) filtering by
/// file type with a single sliding white capsule (zero per-tab shadow linger).
class _MinimalFolderFilterTabs extends StatelessWidget {
  const _MinimalFolderFilterTabs({
    required this.selected,
    required this.onChanged,
  });

  final _RefFolderFilter selected;
  final ValueChanged<_RefFolderFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 290),
    );
    const Curve glideCurve = Cubic(0.25, 0.85, 0.35, 1.0);
    final double alignmentX = -1.0 + selected.index.toDouble();

    Widget buildTab(_RefFolderFilter value, String label) {
      final bool isSelected = selected == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: isSelected,
          label: '$label file filter',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(value);
            },
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: glideCurve,
                style: DefaultTextStyle.of(context).style.copyWith(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: -0.15,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: const Color(0xFFE9EAEE),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: duration,
              curve: glideCurve,
              alignment: Alignment(alignmentX, 0.0),
              child: const FractionallySizedBox(
                widthFactor: 1.0 / 3.0,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                    boxShadow: [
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildTab(_RefFolderFilter.all, 'All'),
                buildTab(_RefFolderFilter.photos, 'Photos'),
                buildTab(_RefFolderFilter.links, 'Links'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderEntryData {
  const _FolderEntryData({
    required this.key,
    required this.folderId,
    required this.name,
    required this.itemCount,
    required this.previews,
    required this.backShellColor,
    required this.emptyEmblemKind,
    required this.onTap,
    this.folderColor,
    this.isLinkFolder = false,
    this.isCustom = false,
    this.onLongPress,
  });

  final Key key;
  final String folderId;
  final String name;
  final int itemCount;
  final List<Widget> previews;
  final Color backShellColor;
  final Color? folderColor;
  final _EmptyEmblemKind emptyEmblemKind;
  final VoidCallback onTap;
  final bool isLinkFolder;
  final bool isCustom;
  final VoidCallback? onLongPress;
}

/// Top-level folder browser inside `Your References` with bottom-right `+` FAB,
/// gliding outline/solid Grid/List toggle, animated colored folders,
/// drag-to-reorder, and persistent Camera orb & bottom dock.
class _YourReferencesFoldersPage extends ConsumerStatefulWidget {
  const _YourReferencesFoldersPage({
    required this.onPickPhoto,
    required this.onPreviewInboxPhoto,
    required this.onPreviewSample,
    required this.onOpenInboxUrl,
  });

  final Future<InboxReference?> Function(String? assignToFolderId) onPickPhoto;
  final ValueChanged<InboxReference> onPreviewInboxPhoto;
  final ValueChanged<DemoShowcaseItem> onPreviewSample;
  final Future<void> Function(InboxReference) onOpenInboxUrl;

  @override
  ConsumerState<_YourReferencesFoldersPage> createState() =>
      _YourReferencesFoldersPageState();
}

class _YourReferencesFoldersPageState
    extends ConsumerState<_YourReferencesFoldersPage> {
  _RefFolderFilter _folderFilter = _RefFolderFilter.all;
  _FolderViewMode _viewMode = _FolderViewMode.grid;
  String? _recentlyCreatedFolderId;

  List<_ReadyItem> _buildAllItems(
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

  Widget _buildThumb(_ReadyItem entry) {
    if (entry.inboxItem != null) {
      return InboxThumbnail(item: entry.inboxItem!, size: 150);
    }
    return Image.asset(
      entry.sampleItem!.sample.assetPath,
      fit: BoxFit.cover,
      cacheWidth: 260,
    );
  }

  Future<void> _createFolder() async {
    HapticFeedback.selectionClick();
    final created = await _promptFolderNameDialog(
      context: context,
      title: 'New folder',
      confirmLabel: 'Create',
    );
    if (created != null && mounted) {
      setState(() => _recentlyCreatedFolderId = created.id);
      ShottiToast.show(
        context,
        message: 'Created "${created.name}"',
        type: ShottiToastType.success,
      );
    }
  }

  Future<void> _showFolderOptions(VaultFolder folder) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: folder.name,
          children: [
            _SheetActionTile(
              icon: Icons.edit_outlined,
              label: 'Rename folder',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _promptRenameFolder(
                    context: context,
                    ref: ref,
                    folder: folder,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _SheetActionTile(
              icon: Icons.palette_outlined,
              label: 'Change color',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _showFolderColorDialog(
                    context: context,
                    ref: ref,
                    folder: folder,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _SheetActionTile(
              icon: Icons.delete_outline_rounded,
              label: 'Delete folder',
              isDestructive: true,
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                final bool confirmed = await _confirmDestructiveAction(
                  context: context,
                  title: 'Delete "${folder.name}"?',
                  subtitle: 'Items inside stay safe in your Vault, but this folder will be removed.',
                  confirmLabel: 'Delete',
                );
                if (!confirmed) return;
                await ref
                    .read(vaultFoldersProvider.notifier)
                    .deleteFolder(folder.id);
                if (mounted) {
                  ShottiToast.show(
                    context,
                    message: 'Deleted "${folder.name}"',
                    type: ShottiToastType.error,
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDefaultFolderOptions({
    required String folderId,
    required String folderName,
    required int? currentColorValue,
  }) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: folderName,
          children: [
            _SheetActionTile(
              icon: Icons.palette_outlined,
              label: 'Change color',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _showDefaultFolderColorDialog(
                    context: context,
                    ref: ref,
                    folderId: folderId,
                    folderName: folderName,
                    currentColorValue: currentColorValue,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _openFolder({
    required String folderId,
    required String folderName,
    required bool isLinksFolder,
    bool isDiscoverFolder = false,
    VaultFolder? customFolder,
  }) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _FolderDetailPage(
          folderId: folderId,
          folderName: folderName,
          isLinksFolder: isLinksFolder,
          isDiscoverFolder: isDiscoverFolder,
          isCustomFolder: customFolder != null,
          fileFilter: _folderFilter,
          onPickPhoto: (id) => widget.onPickPhoto(id),
          onPreviewInboxPhoto: widget.onPreviewInboxPhoto,
          onPreviewSample: widget.onPreviewSample,
          onOpenInboxUrl: widget.onOpenInboxUrl,
        ),
      ),
    );
  }

  List<_ReadyItem> _filterItemsByType(List<_ReadyItem> source) {
    return switch (_folderFilter) {
      _RefFolderFilter.all => source,
      _RefFolderFilter.photos => source.where((i) => i.isPhoto).toList(),
      _RefFolderFilter.links => source.where((i) => i.isUrl).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final queuedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final allItems = _buildAllItems(inboxItems, queuedItems);
    final devicePhotoItems = inboxItems
        .where((i) => i.kind == InboxItemKind.image)
        .map(_ReadyItem.inbox)
        .toList();
    final discoverItems = queuedItems.map(_ReadyItem.sample).toList();
    final linkItems = allItems.where((i) => i.isUrl).toList();
    final customFolders = ref.watch(vaultFoldersProvider);
    final defaultFolderColors = ref.watch(defaultFolderColorsProvider);

    final List<VaultFolder> orderedCustom = customFolders;

    final List<_FolderEntryData> entries = [];

    if (_folderFilter != _RefFolderFilter.links) {
      final int? photosColorVal = defaultFolderColors[kDefaultPhotosFolderId];
      entries.add(
        _FolderEntryData(
          key: const Key('folder_tile_photos'),
          folderId: kDefaultPhotosFolderId,
          name: 'Photos',
          itemCount: devicePhotoItems.length,
          previews: devicePhotoItems.take(3).map(_buildThumb).toList(),
          backShellColor: Colors.white,
          folderColor: photosColorVal != null ? Color(photosColorVal) : null,
          emptyEmblemKind: _EmptyEmblemKind.references,
          onTap: () => _openFolder(
            folderId: kDefaultPhotosFolderId,
            folderName: 'Photos',
            isLinksFolder: false,
          ),
          onLongPress: () => _showDefaultFolderOptions(
            folderId: kDefaultPhotosFolderId,
            folderName: 'Photos',
            currentColorValue: photosColorVal,
          ),
        ),
      );
      final int? discoverColorVal =
          defaultFolderColors[kDefaultDiscoverFolderId];
      entries.add(
        _FolderEntryData(
          key: const Key('folder_tile_discover'),
          folderId: kDefaultDiscoverFolderId,
          name: 'Discover',
          itemCount: discoverItems.length,
          previews: discoverItems.take(3).map(_buildThumb).toList(),
          backShellColor: Colors.white,
          folderColor: discoverColorVal != null
              ? Color(discoverColorVal)
              : null,
          emptyEmblemKind: _EmptyEmblemKind.references,
          onTap: () => _openFolder(
            folderId: kDefaultDiscoverFolderId,
            folderName: 'Discover',
            isLinksFolder: false,
            isDiscoverFolder: true,
          ),
          onLongPress: () => _showDefaultFolderOptions(
            folderId: kDefaultDiscoverFolderId,
            folderName: 'Discover',
            currentColorValue: discoverColorVal,
          ),
        ),
      );
    }

    if (_folderFilter != _RefFolderFilter.photos) {
      final int? linksColorVal = defaultFolderColors[kDefaultLinksFolderId];
      entries.add(
        _FolderEntryData(
          key: const Key('folder_tile_links'),
          folderId: kDefaultLinksFolderId,
          name: 'Links',
          itemCount: linkItems.length,
          isLinkFolder: true,
          previews: linkItems.take(3).map(_buildThumb).toList(),
          backShellColor: Colors.white,
          folderColor: linksColorVal != null ? Color(linksColorVal) : null,
          emptyEmblemKind: _EmptyEmblemKind.links,
          onTap: () => _openFolder(
            folderId: kDefaultLinksFolderId,
            folderName: 'Links',
            isLinksFolder: true,
          ),
          onLongPress: () => _showDefaultFolderOptions(
            folderId: kDefaultLinksFolderId,
            folderName: 'Links',
            currentColorValue: linksColorVal,
          ),
        ),
      );
    }

    for (final folder in orderedCustom) {
      final keySet = folder.itemKeys.toSet();
      final rawFolderItems = allItems
          .where((i) => keySet.contains(i.selectionKey))
          .toList();
      final visibleFolderItems = _filterItemsByType(rawFolderItems);
      final bool includeCustom = switch (_folderFilter) {
        _RefFolderFilter.all => true,
        _RefFolderFilter.photos =>
          visibleFolderItems.isNotEmpty || rawFolderItems.isEmpty,
        _RefFolderFilter.links => visibleFolderItems.isNotEmpty,
      };
      if (!includeCustom) continue;

      entries.add(
        _FolderEntryData(
          key: Key('folder_tile_${folder.id}'),
          folderId: folder.id,
          name: folder.name,
          itemCount: visibleFolderItems.length,
          previews: visibleFolderItems.take(3).map(_buildThumb).toList(),
          backShellColor: Colors.white,
          folderColor: folder.colorValue != null
              ? Color(folder.colorValue!)
              : null,
          isCustom: true,
          emptyEmblemKind: _folderFilter == _RefFolderFilter.links
              ? _EmptyEmblemKind.links
              : _EmptyEmblemKind.references,
          onTap: () => _openFolder(
            folderId: folder.id,
            folderName: folder.name,
            isLinksFolder: false,
            customFolder: folder,
          ),
          onLongPress: () => _showFolderOptions(folder),
        ),
      );
    }

    final double viewPadBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double dockClearanceBottom =
        (viewPadBottom > 0 ? viewPadBottom + 6 : 14) + 56 + 16;
    final bool showNewFolderPlaceholder =
        _folderFilter != _RefFolderFilter.links;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            bottom: false,
            child: StudioContentFrame(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                    child: Row(
                      children: [
                        Semantics(
                          button: true,
                          label: 'Back to Vault',
                          child: SpringPressable(
                            pressedScale: 0.92,
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x142E131B),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 22,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your References',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        _FolderViewModeToggle(
                          mode: _viewMode,
                          onChanged: (next) => setState(() => _viewMode = next),
                        ),
                      ],
                    ),
                  ),
                  _MinimalFolderFilterTabs(
                    selected: _folderFilter,
                    onChanged: (next) => setState(() => _folderFilter = next),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _viewMode == _FolderViewMode.grid
                        ? GridView.builder(
                            padding: EdgeInsets.fromLTRB(
                              24,
                              16,
                              24,
                              dockClearanceBottom + 72,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 18,
                                  mainAxisSpacing: 24,
                                  childAspectRatio: 0.84,
                                ),
                            itemCount:
                                entries.length +
                                (showNewFolderPlaceholder ? 1 : 0),
                            itemBuilder: (_, idx) {
                              if (idx < entries.length) {
                                final data = entries[idx];
                                Widget tile = _TranslucentFolderTile(
                                  key: data.key,
                                  name: data.name,
                                  itemCount: data.itemCount,
                                  previews: data.previews,
                                  backShellColor: data.backShellColor,
                                  folderColor: data.folderColor,
                                  phaseOffset: (idx * 0.23) % 1.0,
                                  onTap: data.onTap,
                                  onOptionsTap: data.onLongPress,
                                );
                                if (data.folderId == _recentlyCreatedFolderId) {
                                  tile = TweenAnimationBuilder<double>(
                                    key: ValueKey('pop_${data.folderId}'),
                                    tween: Tween<double>(begin: 0.72, end: 1.0),
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutBack,
                                    builder: (_, s, child) =>
                                        Transform.scale(scale: s, child: child),
                                    child: tile,
                                  );
                                }
                                if (data.isCustom) {
                                  final Widget baseTile = tile;
                                  tile = DragTarget<String>(
                                    onWillAcceptWithDetails: (details) =>
                                        details.data != data.folderId,
                                    onAcceptWithDetails: (details) {
                                      HapticFeedback.mediumImpact();
                                      ref
                                          .read(vaultFoldersProvider.notifier)
                                          .reorderFolders(
                                            details.data,
                                            data.folderId,
                                          );
                                    },
                                    builder: (context, candidateData, _) {
                                      return AnimatedScale(
                                        scale: candidateData.isNotEmpty
                                            ? 1.05
                                            : 1.0,
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        child: LongPressDraggable<String>(
                                          data: data.folderId,
                                          hapticFeedbackOnStart: true,
                                          feedback: Material(
                                            color: Colors.transparent,
                                            child: SizedBox(
                                              width: 140,
                                              height: 164,
                                              child: Opacity(
                                                opacity: 0.9,
                                                child: baseTile,
                                              ),
                                            ),
                                          ),
                                          childWhenDragging: Opacity(
                                            opacity: 0.3,
                                            child: baseTile,
                                          ),
                                          child: baseTile,
                                        ),
                                      );
                                    },
                                  );
                                }
                                return tile;
                              }
                              return _NewFolderTile(onTap: _createFolder);
                            },
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              20,
                              6,
                              20,
                              dockClearanceBottom + 72,
                            ),
                            itemCount:
                                entries.length +
                                (showNewFolderPlaceholder ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              if (idx < entries.length) {
                                final data = entries[idx];
                                Widget row = _FolderListRow(data: data);
                                if (data.folderId == _recentlyCreatedFolderId) {
                                  row = TweenAnimationBuilder<double>(
                                    key: ValueKey('pop_row_${data.folderId}'),
                                    tween: Tween<double>(begin: 0.86, end: 1.0),
                                    duration: const Duration(milliseconds: 320),
                                    curve: Curves.easeOutBack,
                                    builder: (_, s, child) =>
                                        Transform.scale(scale: s, child: child),
                                    child: row,
                                  );
                                }
                                if (data.isCustom) {
                                  final Widget baseRow = row;
                                  row = DragTarget<String>(
                                    onWillAcceptWithDetails: (details) =>
                                        details.data != data.folderId,
                                    onAcceptWithDetails: (details) {
                                      HapticFeedback.mediumImpact();
                                      ref
                                          .read(vaultFoldersProvider.notifier)
                                          .reorderFolders(
                                            details.data,
                                            data.folderId,
                                          );
                                    },
                                    builder: (context, candidateData, _) {
                                      return AnimatedScale(
                                        scale: candidateData.isNotEmpty
                                            ? 1.02
                                            : 1.0,
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        child: LongPressDraggable<String>(
                                          data: data.folderId,
                                          hapticFeedbackOnStart: true,
                                          feedback: Material(
                                            color: Colors.transparent,
                                            child: SizedBox(
                                              width:
                                                  MediaQuery.sizeOf(context)
                                                      .width -
                                                  40,
                                              child: Opacity(
                                                opacity: 0.92,
                                                child: baseRow,
                                              ),
                                            ),
                                          ),
                                          childWhenDragging: Opacity(
                                            opacity: 0.3,
                                            child: baseRow,
                                          ),
                                          child: baseRow,
                                        ),
                                      );
                                    },
                                  );
                                }
                                return row;
                              }
                              return _NewFolderListRow(onTap: _createFolder);
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Floating `+` New Folder orb vertically aligned directly with the Camera orb
          Positioned(
            right: 25,
            bottom: dockClearanceBottom,
            child: Semantics(
              button: true,
              label: 'Create new folder',
              child: Tooltip(
                message: 'New folder',
                child: SpringPressable(
                  key: const Key('references_new_folder_fab'),
                  pressedScale: 0.92,
                  onTap: _createFolder,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1A171216),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: AppColors.obsidian,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds the symmetric raised-tab back folder silhouette — exact mirror
/// opposite of the contoured notched front flap.
Path _buildMirroredFolderBackPath(Size size) {
  final double w = size.width;
  final double h = size.height;
  const double r = 18.0;
  const double tabRise = 8.0;

  return Path()
    ..moveTo(r, tabRise)
    ..lineTo(w * 0.28, tabRise)
    ..cubicTo(w * 0.32, tabRise, w * 0.335, 0, w * 0.375, 0)
    ..lineTo(w * 0.625, 0)
    ..cubicTo(w * 0.665, 0, w * 0.68, tabRise, w * 0.72, tabRise)
    ..lineTo(w - r, tabRise)
    ..quadraticBezierTo(w, tabRise, w, tabRise + r)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..lineTo(0, tabRise + r)
    ..quadraticBezierTo(0, tabRise, r, tabRise)
    ..close();
}

class _MirroredFolderBackPainter extends CustomPainter {
  const _MirroredFolderBackPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = _buildMirroredFolderBackPath(size);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MirroredFolderBackPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Builds the contoured notched folder flap path matching `media_1797189312881_0a08f85e.png`.
Path _buildNotchedFolderFrontPath(Size size) {
  final double w = size.width;
  final double h = size.height;
  const double r = 18.0;
  const double notchDepth = 7.5;

  return Path()
    ..moveTo(r, 0)
    // Smooth curve down into center thumb notch
    ..lineTo(w * 0.28, 0)
    ..cubicTo(w * 0.32, 0, w * 0.335, notchDepth, w * 0.375, notchDepth)
    ..lineTo(w * 0.625, notchDepth)
    // Smooth curve back up to right top edge
    ..cubicTo(w * 0.665, notchDepth, w * 0.68, 0, w * 0.72, 0)
    ..lineTo(w - r, 0)
    ..quadraticBezierTo(w, 0, w, r)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..lineTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..close();
}

class _NotchedFolderFrontClipper extends CustomClipper<Path> {
  const _NotchedFolderFrontClipper();

  @override
  Path getClip(Size size) => _buildNotchedFolderFrontPath(size);

  @override
  bool shouldReclip(covariant _NotchedFolderFrontClipper oldClipper) => false;
}

class _NotchedFolderShadowPainter extends CustomPainter {
  const _NotchedFolderShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = _buildNotchedFolderFrontPath(size);
    // Upward separation shadow behind the notched front flap showing opened depth.
    canvas.drawPath(
      path.shift(const Offset(0, -3.5)),
      Paint()
        ..color = const Color(0x1A171216)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Soft ambient bottom shadow under the folder tile.
    canvas.drawPath(
      path.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x16171216)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
    );
  }

  @override
  bool shouldRepaint(covariant _NotchedFolderShadowPainter oldDelegate) =>
      false;
}

class _NotchedFolderRimPainter extends CustomPainter {
  const _NotchedFolderRimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = _buildNotchedFolderFrontPath(size);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _NotchedFolderRimPainter oldDelegate) => false;
}

/// Sculpted notched translucent folder icon tile with lively breathing flap,
/// mini card jumps, optional pastel color tinting, and quick options trigger.
class _TranslucentFolderTile extends StatefulWidget {
  const _TranslucentFolderTile({
    super.key,
    required this.name,
    required this.itemCount,
    required this.previews,
    required this.backShellColor,
    required this.onTap,
    this.folderColor,
    this.phaseOffset = 0.0,
    this.onOptionsTap,
  });

  final String name;
  final int itemCount;
  final List<Widget> previews;
  final Color backShellColor;
  final Color? folderColor;
  final double phaseOffset;
  final VoidCallback onTap;
  final VoidCallback? onOptionsTap;

  @override
  State<_TranslucentFolderTile> createState() => _TranslucentFolderTileState();
}

class _TranslucentFolderTileState extends State<_TranslucentFolderTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idleController;
  Timer? _startTimer;
  bool _loopScheduled = false;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _startTimer?.cancel();
      _loopScheduled = false;
      if (_idleController.isAnimating) _idleController.stop();
    } else if (!_idleController.isAnimating && !_loopScheduled) {
      _loopScheduled = true;
      _startTimer = Timer(const Duration(milliseconds: 320), () {
        if (mounted && !_idleController.isAnimating) {
          _idleController.repeat();
        }
      });
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = AppMotion.reduceMotion(context);
    final Color effectiveBack = widget.folderColor ?? widget.backShellColor;
    final Color flapTop = widget.folderColor != null
        ? Color.lerp(
            const Color(0x6EFFFFFF),
            widget.folderColor!.withValues(alpha: 0.44),
            0.66,
          )!
        : const Color(0x6EFFFFFF);
    final Color flapBottom = widget.folderColor != null
        ? Color.lerp(
            const Color(0xA4F5F5F7),
            widget.folderColor!.withValues(alpha: 0.66),
            0.68,
          )!
        : const Color(0xA4F5F5F7);

    return Semantics(
      button: true,
      label:
          '${widget.name} folder, ${widget.itemCount} ${widget.itemCount == 1 ? 'item' : 'items'}',
      child: SpringPressable(
        pressedScale: 0.96,
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: RepaintBoundary(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double h = constraints.maxHeight;
                    return AnimatedBuilder(
                      animation: _idleController,
                      builder: (context, _) {
                        final double rawPhase =
                            (_idleController.value + widget.phaseOffset) % 1.0;
                        final _FolderIdlePose idle = reduceMotion
                            ? _FolderIdlePose.zero
                            : _computeFolderIdlePose(rawPhase);

                        return Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.bottomCenter,
                          children: [
                            // Symmetric mirrored raised-tab back shell
                            Positioned(
                              left: 2,
                              right: 2,
                              top: 2,
                              bottom: 4,
                              child: CustomPaint(
                                painter: _MirroredFolderBackPainter(
                                  color: effectiveBack,
                                ),
                              ),
                            ),

                            // Extruding angled cards with simultaneous hops + extrusion peek
                            if (widget.previews.isNotEmpty)
                              Positioned(
                                left: 8,
                                right: 8,
                                top: -8,
                                bottom: h * 0.22,
                                child: _FolderPeekCards(
                                  previews: widget.previews,
                                  idlePose: idle,
                                ),
                              ),

                            // Contoured notched translucent acrylic front flap opening subtly
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: h * 0.62,
                              child: Transform(
                                alignment: Alignment.bottomCenter,
                                transform: Matrix4.diagonal3Values(
                                  1.0 + idle.flapOpen * 0.009,
                                  1.0 - idle.flapOpen * 0.042,
                                  1.0,
                                ),
                                child: CustomPaint(
                                  painter: const _NotchedFolderShadowPainter(),
                                  child: ClipPath(
                                    clipper: const _NotchedFolderFrontClipper(),
                                    child: BackdropFilter(
                                      filter: ui.ImageFilter.blur(
                                        sigmaX: 2.5,
                                        sigmaY: 2.5,
                                      ),
                                      child: CustomPaint(
                                        foregroundPainter:
                                            const _NotchedFolderRimPainter(),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [flapTop, flapBottom],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.folderColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: widget.folderColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.textPrimary.withValues(alpha: 0.16),
                        width: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    widget.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (widget.onOptionsTap != null) ...[
                  const SizedBox(width: 2),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onOptionsTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 16,
                        color: AppColors.textSecondary.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              widget.itemCount == 0
                  ? 'Empty'
                  : '${widget.itemCount} ${widget.itemCount == 1 ? 'item' : 'items'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderPeekCards extends StatelessWidget {
  const _FolderPeekCards({
    required this.previews,
    this.idlePose = _FolderIdlePose.zero,
  });

  final List<Widget> previews;
  final _FolderIdlePose idlePose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final int count = math.min(previews.length, 3);
        const List<double> angles = [-0.17, 0.13, -0.04];

        final double jumpY = -7.0 * idlePose.lift;
        final double scale = 1.0 + idlePose.scalePop;

        double fanNorm(int idx) {
          if (count <= 1) return 0.0;
          return (idx / (count - 1)) * 2.0 - 1.0;
        }

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (int i = 0; i < count; i++)
              Positioned(
                left:
                    (count == 1
                        ? (w - w * 0.56) / 2
                        : (count == 2
                              ? (i == 0 ? w * 0.08 : w * 0.36)
                              : (i == 0
                                    ? 2
                                    : i == 1
                                    ? w * 0.38
                                    : w * 0.20))) +
                    fanNorm(i) * 2.5 * idlePose.fanOut,
                top: (i == 1 ? 4.0 : (i == 2 ? -2.0 : 0.0)) + jumpY,
                width: w * 0.54,
                height: h * 0.94,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.bottomCenter,
                  child: Transform.rotate(
                    angle:
                        angles[i % angles.length] +
                        fanNorm(i) * 0.026 * idlePose.fanOut,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1E2E131B),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: previews[i],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Plain clean rectangle row card for List View inside `Your References`,
/// displaying the latest saved asset crisply with ZERO faded overlay.
class _FolderListRow extends StatelessWidget {
  const _FolderListRow({required this.data});

  final _FolderEntryData data;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${data.name} folder, ${data.itemCount} ${data.itemCount == 1 ? 'item' : 'items'}',
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: data.onTap,
        onLongPress: data.onLongPress,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D2E131B),
                blurRadius: 12,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: data.previews.isNotEmpty
                    ? data.previews.first
                    : Center(
                        child: _EmptyPocketEmblem(
                          kind: data.emptyEmblemKind,
                          size: 24,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (data.folderColor != null) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: data.folderColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.16,
                                ),
                                width: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            data.itemCount == 0
                                ? 'Empty'
                                : '${data.itemCount} ${data.itemCount == 1 ? 'item' : 'items'}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (data.onLongPress != null)
                Semantics(
                  button: true,
                  label: '${data.name} folder options',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: data.onLongPress,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 20,
                        color: AppColors.textSecondary.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textSecondary.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle neutral borderless `New Folder` placeholder tile for grid mode.
class _NewFolderTile extends StatelessWidget {
  const _NewFolderTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Create New Folder',
      child: SpringPressable(
        pressedScale: 0.96,
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                painter: _MirroredFolderBackPainter(
                  color: AppColors.textPrimary.withValues(alpha: 0.045),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: AppColors.textSecondary.withValues(alpha: 0.52),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'New Folder',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.15,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }
}

/// Subtle neutral borderless `New Folder` row for list mode.
class _NewFolderListRow extends StatelessWidget {
  const _NewFolderListRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Create New Folder',
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: Center(
                  child: Icon(
                    Icons.add_rounded,
                    size: 22,
                    color: AppColors.textSecondary.withValues(alpha: 0.58),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'New Folder',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paired header row inside specific folders: static date indicator pill on the
/// left + dedicated date-range filter menu opposite on the right.
class _FolderDateFilterBar extends StatelessWidget {
  const _FolderDateFilterBar({
    required this.filter,
    required this.availableMonths,
    required this.onFilterChanged,
  });

  final _DateFilterSpec filter;
  final List<MapEntry<String, String>> availableMonths;
  final ValueChanged<_DateFilterSpec> onFilterChanged;

  Future<void> _pickMonth(BuildContext context) async {
    HapticFeedback.selectionClick();
    final Set<String> activeMonthKeys = availableMonths
        .map((m) => m.key)
        .toSet();
    final int initialYear = filter.monthKey != null
        ? int.tryParse(filter.monthKey!.split('-').first) ?? DateTime.now().year
        : DateTime.now().year;
    final int initialMonth = filter.monthKey != null
        ? int.tryParse(filter.monthKey!.split('-').last) ?? DateTime.now().month
        : DateTime.now().month;

    final ({int year, int month})? picked =
        await showShottiDialog<({int year, int month})>(
          context: context,
          builder: (_) => _MonthYearPickerDialog(
            initialYear: initialYear,
            initialMonth: initialMonth,
            activeMonthKeys: activeMonthKeys,
          ),
        );
    if (picked == null) return;
    final DateTime selectedDt = DateTime(picked.year, picked.month);
    final String key = _monthYearKey(selectedDt);
    final String label = _monthYearLabel(selectedDt);
    onFilterChanged(_DateFilterSpec.month(monthKey: key, monthLabel: label));
    if (context.mounted) {
      ShottiToast.show(
        context,
        message: 'Filtered to $label',
        type: ShottiToastType.info,
      );
    }
  }

  Future<void> _pickDay(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime? chosen = await showDatePicker(
      context: context,
      initialDate: filter.day ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (chosen != null) {
      onFilterChanged(_DateFilterSpec.day(chosen));
      if (context.mounted) {
        ShottiToast.show(
          context,
          message: 'Filtered to ${_shortDayLabel(chosen)}',
          type: ShottiToastType.info,
        );
      }
    }
  }

  Future<void> _pickRange(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTimeRange? chosen = await showDateRangePicker(
      context: context,
      initialDateRange: filter.range,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (chosen != null) {
      onFilterChanged(_DateFilterSpec.range(chosen));
      if (context.mounted) {
        ShottiToast.show(
          context,
          message:
              'Filtered to ${_shortSpanDay(chosen.start)} – ${_shortSpanDay(chosen.end)}',
          type: ShottiToastType.info,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: static non-interactive date indicator pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x102E131B),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  filter.displayLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          // Opposite right: dedicated Filter dropdown menu (All time / Month / Day / Range)
          PopupMenuButton<_DateFilterMode>(
            tooltip: 'Filter by date',
            constraints: const BoxConstraints(minWidth: 204, maxWidth: 268),
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onSelected: (mode) {
              HapticFeedback.selectionClick();
              switch (mode) {
                case _DateFilterMode.allTime:
                  onFilterChanged(const _DateFilterSpec.allTime());
                  ShottiToast.show(
                    context,
                    message: 'Showing all dates',
                    type: ShottiToastType.info,
                  );
                case _DateFilterMode.month:
                  unawaited(_pickMonth(context));
                case _DateFilterMode.day:
                  unawaited(_pickDay(context));
                case _DateFilterMode.range:
                  unawaited(_pickRange(context));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _DateFilterMode.allTime,
                child: Row(
                  children: [
                    Icon(
                      Icons.all_inclusive_rounded,
                      size: 18,
                      color: filter.mode == _DateFilterMode.allTime
                          ? AppColors.obsidian
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('All time', maxLines: 1, softWrap: false),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _DateFilterMode.month,
                child: Row(
                  children: [
                    Icon(
                      Icons.date_range_outlined,
                      size: 18,
                      color: filter.mode == _DateFilterMode.month
                          ? AppColors.obsidian
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Specific month', maxLines: 1, softWrap: false),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _DateFilterMode.day,
                child: Row(
                  children: [
                    Icon(
                      Icons.today_outlined,
                      size: 18,
                      color: filter.mode == _DateFilterMode.day
                          ? AppColors.obsidian
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Specific day', maxLines: 1, softWrap: false),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _DateFilterMode.range,
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_view_month_outlined,
                      size: 18,
                      color: filter.mode == _DateFilterMode.range
                          ? AppColors.obsidian
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Date range', maxLines: 1, softWrap: false),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: filter.isFiltered ? AppColors.obsidian : Colors.white,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x122E131B),
                    blurRadius: 12,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 17,
                    color: filter.isFiltered
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Filter',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: filter.isFiltered
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: filter.isFiltered
                        ? Colors.white70
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Specific folder timeline view matching Image 2 (time-grouped grid) with
/// static date indicator + dedicated opposite date-range filter menu.
class _FolderDetailPage extends ConsumerStatefulWidget {
  const _FolderDetailPage({
    required this.folderId,
    required this.folderName,
    required this.isLinksFolder,
    this.isDiscoverFolder = false,
    required this.isCustomFolder,
    this.fileFilter = _RefFolderFilter.all,
    required this.onPickPhoto,
    required this.onPreviewInboxPhoto,
    required this.onPreviewSample,
    required this.onOpenInboxUrl,
  });

  final String folderId;
  final String folderName;
  final bool isLinksFolder;
  final bool isDiscoverFolder;
  final bool isCustomFolder;
  final _RefFolderFilter fileFilter;
  final Future<InboxReference?> Function(String? assignToFolderId) onPickPhoto;
  final ValueChanged<InboxReference> onPreviewInboxPhoto;
  final ValueChanged<DemoShowcaseItem> onPreviewSample;
  final Future<void> Function(InboxReference) onOpenInboxUrl;

  @override
  ConsumerState<_FolderDetailPage> createState() => _FolderDetailPageState();
}

class _FolderDetailPageState extends ConsumerState<_FolderDetailPage> {
  final Set<String> _selectedKeys = {};
  _DateFilterSpec _dateFilter = const _DateFilterSpec.allTime();

  bool get _isSelecting => _selectedKeys.isNotEmpty;

  Future<void> _showCurrentFolderOptions(VaultFolder folder) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: folder.name,
          children: [
            _SheetActionTile(
              icon: Icons.edit_outlined,
              label: 'Rename folder',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _promptRenameFolder(
                    context: context,
                    ref: ref,
                    folder: folder,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _SheetActionTile(
              icon: Icons.palette_outlined,
              label: 'Change color',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _showFolderColorDialog(
                    context: context,
                    ref: ref,
                    folder: folder,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _SheetActionTile(
              icon: Icons.delete_outline_rounded,
              label: 'Delete folder',
              isDestructive: true,
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                final bool confirmed = await _confirmDestructiveAction(
                  context: context,
                  title: 'Delete "${folder.name}"?',
                  subtitle: 'Items inside stay safe in your Vault, but this folder will be removed.',
                  confirmLabel: 'Delete',
                );
                if (!confirmed) return;
                await ref
                    .read(vaultFoldersProvider.notifier)
                    .deleteFolder(folder.id);
                if (mounted) {
                  ShottiToast.show(
                    context,
                    message: 'Deleted "${folder.name}"',
                    type: ShottiToastType.error,
                  );
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDefaultFolderDetailOptions({
    required String folderId,
    required String folderName,
    required int? currentColorValue,
  }) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: folderName,
          children: [
            _SheetActionTile(
              icon: Icons.palette_outlined,
              label: 'Change color',
              onTap: () {
                Navigator.of(sheetCtx).pop();
                unawaited(
                  _showDefaultFolderColorDialog(
                    context: context,
                    ref: ref,
                    folderId: folderId,
                    folderName: folderName,
                    currentColorValue: currentColorValue,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _toggleKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selectedKeys.add(key)) _selectedKeys.remove(key);
    });
  }

  Future<void> _deleteSelected(List<_ReadyItem> allItems) async {
    if (_selectedKeys.isEmpty) return;
    final int count = _selectedKeys.length;
    final bool confirmed = await _confirmDestructiveAction(
      context: context,
      title: widget.isCustomFolder
          ? 'Remove $count ${count == 1 ? 'item' : 'items'}?'
          : 'Delete $count ${count == 1 ? 'item' : 'items'}?',
      subtitle: widget.isCustomFolder
          ? 'Removed from "${widget.folderName}". Original photos stay in your Vault.'
          : 'This removes the selected ${count == 1 ? 'item' : 'items'} from your Vault.',
      confirmLabel: widget.isCustomFolder ? 'Remove' : 'Delete',
    );
    if (!confirmed || !mounted) return;
    HapticFeedback.mediumImpact();
    final keysToDelete = Set<String>.from(_selectedKeys);
    setState(() => _selectedKeys.clear());

    if (widget.isCustomFolder) {
      await ref
          .read(vaultFoldersProvider.notifier)
          .removeItemsFromFolder(widget.folderId, keysToDelete);
      return;
    }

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
    if (mounted) {
      ShottiToast.show(
        context,
        message:
            'Removed ${keysToDelete.length} item${keysToDelete.length == 1 ? '' : 's'}',
        type: ShottiToastType.info,
      );
    }
  }

  Future<void> _moveSelectedToFolder() async {
    if (_selectedKeys.isEmpty) return;
    final customFolders = ref.read(vaultFoldersProvider);
    final selectedKeysCopy = Set<String>.from(_selectedKeys);

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _ActionMenuSheet(
          title: 'Add to folder',
          children: [
            _SheetActionTile(
              icon: Icons.create_new_folder_outlined,
              label: 'Create new folder',
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                final created = await _promptFolderNameDialog(
                  context: context,
                  title: 'New folder',
                  confirmLabel: 'Create',
                );
                if (created != null) {
                  await ref
                      .read(vaultFoldersProvider.notifier)
                      .addItemsToFolder(created.id, selectedKeysCopy);
                  if (mounted) {
                    setState(() => _selectedKeys.clear());
                    ShottiToast.show(
                      context,
                      message: 'Added to "${created.name}"',
                      type: ShottiToastType.success,
                    );
                  }
                }
              },
            ),
            for (final folder in customFolders) ...[
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.folder_outlined,
                label: folder.name,
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  await ref
                      .read(vaultFoldersProvider.notifier)
                      .addItemsToFolder(folder.id, selectedKeysCopy);
                  if (mounted) {
                    setState(() => _selectedKeys.clear());
                    ShottiToast.show(
                      context,
                      message: 'Added to "${folder.name}"',
                      type: ShottiToastType.success,
                    );
                  }
                },
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
    final inboxItems =
        ref.watch(referenceInboxProvider).value ?? const <InboxReference>[];
    final queuedItems = DemoShowcaseCatalog.exploreItems
        .where((item) => savedIds.contains(item.sample.id))
        .toList();
    final customFolders = ref.watch(vaultFoldersProvider);

    final allItems = <_ReadyItem>[
      ...inboxItems
          .where((i) => i.kind == InboxItemKind.image)
          .map(_ReadyItem.inbox),
      ...queuedItems.map(_ReadyItem.sample),
      ...inboxItems
          .where((i) => i.kind == InboxItemKind.url)
          .map(_ReadyItem.inbox),
    ];

    String liveTitle = widget.folderName;
    VaultFolder? activeCustomFolder;
    final List<_ReadyItem> folderItems;
    if (widget.folderId == kDefaultLinksFolderId) {
      folderItems = allItems.where((i) => i.isUrl).toList();
    } else if (widget.folderId == kDefaultDiscoverFolderId) {
      folderItems = allItems.where((i) => i.sampleItem != null).toList();
    } else if (widget.folderId == kDefaultPhotosFolderId) {
      folderItems = allItems
          .where((i) => i.inboxItem != null && i.isPhoto)
          .toList();
    } else {
      final matches = customFolders.where((f) => f.id == widget.folderId);
      if (matches.isNotEmpty) {
        activeCustomFolder = matches.first;
        liveTitle = activeCustomFolder.name;
        final keySet = activeCustomFolder.itemKeys.toSet();
        final rawItems = allItems
            .where((i) => keySet.contains(i.selectionKey))
            .toList();
        folderItems = switch (widget.fileFilter) {
          _RefFolderFilter.all => rawItems,
          _RefFolderFilter.photos => rawItems.where((i) => i.isPhoto).toList(),
          _RefFolderFilter.links => rawItems.where((i) => i.isUrl).toList(),
        };
      } else {
        folderItems = const [];
      }
    }

    final months = _distinctMonths<_ReadyItem>(folderItems, (i) => i.createdAt);
    final visibleItems = folderItems
        .where((i) => _dateFilter.matches(i.createdAt))
        .toList();
    final groups = _groupByTimeline<_ReadyItem>(
      visibleItems,
      (i) => i.createdAt,
    );

    return PopScope(
      canPop: _selectedKeys.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedKeys.isNotEmpty) {
          HapticFeedback.selectionClick();
          setState(() => _selectedKeys.clear());
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back to Your References',
                        child: SpringPressable(
                          pressedScale: 0.92,
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x142E131B),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: activeCustomFolder != null
                            ? Semantics(
                                button: true,
                                label: 'Rename folder $liveTitle',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => unawaited(
                                    _promptRenameFolder(
                                      context: context,
                                      ref: ref,
                                      folder: activeCustomFolder!,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            liveTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.edit_rounded,
                                          size: 16,
                                          color: AppColors.textSecondary
                                              .withValues(alpha: 0.72),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : Text(
                                liveTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                      ),
                      if (!widget.isLinksFolder)
                        Semantics(
                          button: true,
                          label: widget.isDiscoverFolder
                              ? 'Browse Discover'
                              : 'Add photo to $liveTitle',
                          child: Tooltip(
                            message: widget.isDiscoverFolder
                                ? 'Browse Discover'
                                : 'Add photo',
                            child: SpringPressable(
                              pressedScale: 0.94,
                              onTap: () {
                                if (widget.isDiscoverFolder) {
                                  HapticFeedback.selectionClick();
                                  final router = GoRouter.of(context);
                                  Navigator.of(context)
                                      .popUntil((route) => route.isFirst);
                                  router.go('/references');
                                } else {
                                  unawaited(
                                    widget.onPickPhoto(
                                      widget.isCustomFolder
                                          ? widget.folderId
                                          : null,
                                    ),
                                  );
                                }
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x142E131B),
                                      blurRadius: 12,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.add_rounded,
                                  size: 24,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (activeCustomFolder != null ||
                          isDefaultVaultFolderId(widget.folderId)) ...[
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          label: 'Folder options',
                          child: Tooltip(
                            message: 'Folder options',
                            child: SpringPressable(
                              pressedScale: 0.94,
                              onTap: () {
                                if (activeCustomFolder != null) {
                                  unawaited(
                                    _showCurrentFolderOptions(
                                      activeCustomFolder,
                                    ),
                                  );
                                } else {
                                  final int? currentColor = ref.read(
                                    defaultFolderColorsProvider,
                                  )[widget.folderId];
                                  unawaited(
                                    _showDefaultFolderDetailOptions(
                                      folderId: widget.folderId,
                                      folderName: liveTitle,
                                      currentColorValue: currentColor,
                                    ),
                                  );
                                }
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x142E131B),
                                      blurRadius: 12,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.more_horiz_rounded,
                                  size: 22,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _FolderDateFilterBar(
                  filter: _dateFilter,
                  availableMonths: months,
                  onFilterChanged: (next) => setState(() => _dateFilter = next),
                ),
                Expanded(
                  child: groups.isEmpty
                      ? (folderItems.isNotEmpty && _dateFilter.isFiltered
                            ? _FilteredDateEmptyState(
                                onReset: () => setState(
                                  () => _dateFilter =
                                      const _DateFilterSpec.allTime(),
                                ),
                              )
                            : SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  24,
                                  24,
                                  AppTheme.floatingNavBottomClearance + 24,
                                ),
                                child: _SavedLooksEmptySlot(
                                  isPhotosTab: !widget.isLinksFolder,
                                  isDiscoverFolder: widget.isDiscoverFolder,
                                  onTapAddPhoto: () => unawaited(
                                    widget.onPickPhoto(
                                      widget.isCustomFolder
                                          ? widget.folderId
                                          : null,
                                    ),
                                  ),
                                ),
                              ))
                      : ListView.builder(
                          padding: const EdgeInsets.only(
                            bottom: AppTheme.floatingNavBottomClearance + 28,
                          ),
                          itemCount: groups.length,
                          itemBuilder: (_, gIdx) {
                            final group = groups[gIdx];
                            final bool showAsLinkRows =
                                widget.isLinksFolder ||
                                widget.fileFilter == _RefFolderFilter.links ||
                                group.items.every((i) => i.isUrl);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    14,
                                    20,
                                    10,
                                  ),
                                  child: Text(
                                    group.label,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.1,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: showAsLinkRows
                                      ? ListView.separated(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: group.items.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(height: 10),
                                          itemBuilder: (_, idx) {
                                            final item = group.items[idx];
                                            final inbox = item.inboxItem;
                                            if (inbox == null) {
                                              return const SizedBox.shrink();
                                            }
                                            return _LinkBookmarkRow(
                                              item: item,
                                              inbox: inbox,
                                              isSelecting: _isSelecting,
                                              isSelected: _selectedKeys
                                                  .contains(item.selectionKey),
                                              onTap: () {
                                                if (_isSelecting) {
                                                  _toggleKey(item.selectionKey);
                                                } else {
                                                  widget.onOpenInboxUrl(inbox);
                                                }
                                              },
                                              onLongPress: () {
                                                HapticFeedback.mediumImpact();
                                                _toggleKey(item.selectionKey);
                                              },
                                            );
                                          },
                                        )
                                      : GridView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount:
                                                    MediaQuery.sizeOf(context)
                                                            .width >=
                                                        360
                                                    ? 4
                                                    : 3,
                                                crossAxisSpacing: 8,
                                                mainAxisSpacing: 12,
                                                childAspectRatio: 0.62,
                                              ),
                                          itemCount: group.items.length,
                                          itemBuilder: (_, idx) {
                                            final item = group.items[idx];
                                            return Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Expanded(
                                                  child: _ReadyMediaCard(
                                                    item: item,
                                                    heroTag: item.isPhoto
                                                        ? (item.inboxItem !=
                                                                  null
                                                              ? 'studio_inbox_${item.inboxItem!.id}'
                                                              : 'studio_sample_${item.sampleItem!.sample.id}')
                                                        : null,
                                                    borderRadius: 14,
                                                    isSelecting: _isSelecting,
                                                    isSelected: _selectedKeys
                                                        .contains(
                                                          item.selectionKey,
                                                        ),
                                                    onTap: () {
                                                      if (_isSelecting) {
                                                        _toggleKey(
                                                          item.selectionKey,
                                                        );
                                                      } else if (item
                                                              .inboxItem !=
                                                          null) {
                                                        if (item.isUrl) {
                                                          widget.onOpenInboxUrl(
                                                            item.inboxItem!,
                                                          );
                                                        } else {
                                                          widget
                                                              .onPreviewInboxPhoto(
                                                                item.inboxItem!,
                                                              );
                                                        }
                                                      } else if (item
                                                              .sampleItem !=
                                                          null) {
                                                        widget.onPreviewSample(
                                                          item.sampleItem!,
                                                        );
                                                      }
                                                    },
                                                    onLongPress: () {
                                                      HapticFeedback.mediumImpact();
                                                      _toggleKey(
                                                        item.selectionKey,
                                                      );
                                                    },
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  _formatTimeOfDay(
                                                    item.createdAt,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        AppColors.textSecondary,
                                                    height: 1.15,
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                if (_isSelecting)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      AppTheme.floatingNavBottomClearance + 10,
                    ),
                    child: _SelectionActionBar(
                      selectedCount: _selectedKeys.length,
                      allSelected: _selectedKeys.length == visibleItems.length,
                      onMove: widget.isLinksFolder
                          ? null
                          : _moveSelectedToFolder,
                      onSelectAll: () {
                        setState(() {
                          for (final item in visibleItems) {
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

/// Chronological archive page for `Your Recreations` with static date pill,
/// dedicated filter menu, full empty state CTA, and persistent Camera orb.
class _RecreationsArchivePage extends ConsumerStatefulWidget {
  const _RecreationsArchivePage();

  @override
  ConsumerState<_RecreationsArchivePage> createState() =>
      _RecreationsArchivePageState();
}

class _RecreationsArchivePageState
    extends ConsumerState<_RecreationsArchivePage> {
  _DateFilterSpec _dateFilter = const _DateFilterSpec.allTime();
  final Set<String> _selectedPairIds = <String>{};

  bool get _isSelecting => _selectedPairIds.isNotEmpty;

  void _togglePairSelection(String id) {
    setState(() {
      if (!_selectedPairIds.add(id)) {
        _selectedPairIds.remove(id);
      }
    });
  }

  Future<void> _deleteSelectedPairs() async {
    if (_selectedPairIds.isEmpty) return;
    final int count = _selectedPairIds.length;
    final bool confirmed = await _confirmDestructiveAction(
      context: context,
      title: 'Delete $count ${count == 1 ? 'recreation' : 'recreations'}?',
      subtitle:
          'This removes the selected ${count == 1 ? 'recreation' : 'recreations'} from your Vault.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;
    HapticFeedback.mediumImpact();
    final idsToDelete = Set<String>.from(_selectedPairIds);
    setState(() => _selectedPairIds.clear());

    final notifier = ref.read(recreationsControllerProvider.notifier);
    int deletedCount = 0;
    for (final id in idsToDelete) {
      try {
        await notifier.deleteRecreation(id);
        deletedCount++;
      } catch (_) {
        // Keep deleting remaining selected items if one fails.
      }
    }
    if (mounted && deletedCount > 0) {
      ShottiToast.show(
        context,
        message:
            'Removed $deletedCount recreation${deletedCount == 1 ? '' : 's'}',
        type: ShottiToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recreationsAsync = ref.watch(recreationsControllerProvider);
    final localPairs = recreationsAsync.value ?? const <RecreationPair>[];

    final months = _distinctMonths<RecreationPair>(
      localPairs,
      (p) => p.createdAt,
    );
    final visiblePairs = localPairs
        .where((p) => _dateFilter.matches(p.createdAt))
        .toList();
    final groups = _groupByTimeline<RecreationPair>(
      visiblePairs,
      (p) => p.createdAt,
    );

    return PopScope(
      canPop: _selectedPairIds.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedPairIds.isNotEmpty) {
          HapticFeedback.selectionClick();
          setState(() => _selectedPairIds.clear());
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 8),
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
                          'Your Recreations',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Open camera',
                        child: Tooltip(
                          message: 'Open camera',
                          child: SpringPressable(
                            pressedScale: 0.94,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              dismissKeyboard();
                              context.push('/capture');
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x122E131B),
                                    blurRadius: 12,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 21,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _FolderDateFilterBar(
                  filter: _dateFilter,
                  availableMonths: months,
                  onFilterChanged: (next) => setState(() {
                    _dateFilter = next;
                    _selectedPairIds.clear();
                  }),
                ),
                Expanded(
                  child: groups.isEmpty
                      ? (localPairs.isNotEmpty && _dateFilter.isFiltered
                            ? _FilteredDateEmptyState(
                                onReset: () => setState(() {
                                  _dateFilter = const _DateFilterSpec.allTime();
                                  _selectedPairIds.clear();
                                }),
                              )
                            : _EmptyRecreationsState(
                                onOpenCamera: () {
                                  HapticFeedback.selectionClick();
                                  dismissKeyboard();
                                  context.push('/capture');
                                },
                              ))
                      : ListView.builder(
                          padding: EdgeInsets.only(
                            bottom: _isSelecting
                                ? 20
                                : AppTheme.floatingNavBottomClearance + 28,
                          ),
                          itemCount: groups.length,
                          itemBuilder: (_, gIdx) {
                            final group = groups[gIdx];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    14,
                                    20,
                                    10,
                                  ),
                                  child: Text(
                                    group.label,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.1,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount:
                                              MediaQuery.sizeOf(context)
                                                      .width >=
                                                  360
                                              ? 4
                                              : 3,
                                          crossAxisSpacing: 8,
                                          mainAxisSpacing: 8,
                                          childAspectRatio: 0.74,
                                        ),
                                    itemCount: group.items.length,
                                    itemBuilder: (context, index) {
                                      final pair = group.items[index];
                                      return _ContactSheetPairCard(
                                        pair: pair,
                                        isSelecting: _isSelecting,
                                        isSelected: _selectedPairIds.contains(
                                          pair.id,
                                        ),
                                        onTap: () {
                                          if (_isSelecting) {
                                            _togglePairSelection(pair.id);
                                          } else {
                                            RecreationDetailSheet.show(
                                              context,
                                              pair,
                                            );
                                          }
                                        },
                                        onLongPress: () {
                                          HapticFeedback.mediumImpact();
                                          _togglePairSelection(pair.id);
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                if (_isSelecting)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      AppTheme.floatingNavBottomClearance + 10,
                    ),
                    child: _SelectionActionBar(
                      selectedCount: _selectedPairIds.length,
                      allSelected:
                          visiblePairs.isNotEmpty &&
                          visiblePairs.every(
                            (pair) => _selectedPairIds.contains(pair.id),
                          ),
                      onMove: null,
                      onSelectAll: () {
                        setState(() {
                          for (final pair in visiblePairs) {
                            _selectedPairIds.add(pair.id);
                          }
                        });
                      },
                      onCancel: () => setState(() => _selectedPairIds.clear()),
                      onDelete: _deleteSelectedPairs,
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

class _FilteredDateEmptyState extends StatelessWidget {
  const _FilteredDateEmptyState({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        28,
        24,
        28,
        AppTheme.floatingNavBottomClearance + 24,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _EmptyPocketEmblem(
              kind: _EmptyEmblemKind.references,
              size: 46,
            ),
            const SizedBox(height: 16),
            const Text(
              'No items for this date',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            SpringPressable(
              pressedScale: 0.96,
              onTap: onReset,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x102E131B),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Text(
                  'Show all time',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRecreationsState extends StatelessWidget {
  const _EmptyRecreationsState({required this.onOpenCamera});

  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        28,
        16,
        28,
        AppTheme.floatingNavBottomClearance + 24,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _EmptyPocketEmblem(
              kind: _EmptyEmblemKind.recreations,
              size: 56,
            ),
            const SizedBox(height: 18),
            const Text(
              'No recreations yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: const Text(
                'Frame any reference live in camera to save your first matched pair.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Semantics(
              button: true,
              label: 'Open Camera',
              child: SpringPressable(
                pressedScale: 0.97,
                onTap: onOpenCamera,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: AppColors.obsidian,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22171216),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Open Camera',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
    this.onMove,
  });

  final int selectedCount;
  final bool allSelected;
  final VoidCallback onSelectAll;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback? onMove;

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
          if (onMove != null)
            TextButton(
              onPressed: onMove,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(48, AppTheme.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text(
                'Move',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          if (!allSelected)
            TextButton(
              onPressed: onSelectAll,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(48, AppTheme.minTouchTarget),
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
              minimumSize: const Size(48, AppTheme.minTouchTarget),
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
              minimumSize: const Size(48, AppTheme.minTouchTarget),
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

/// Clean empty state inside a specific folder with bespoke emblem and CTA.
class _SavedLooksEmptySlot extends StatelessWidget {
  const _SavedLooksEmptySlot({
    required this.isPhotosTab,
    required this.onTapAddPhoto,
    this.isDiscoverFolder = false,
  });

  final bool isPhotosTab;
  final VoidCallback onTapAddPhoto;
  final bool isDiscoverFolder;

  @override
  Widget build(BuildContext context) {
    final String title = isDiscoverFolder
        ? 'No Discover saves yet'
        : (isPhotosTab ? 'Nothing saved here yet' : 'No saved links yet');
    final String description = isDiscoverFolder
        ? 'Bookmark looks in Discover and they appear here automatically.'
        : (isPhotosTab
              ? 'Add a photo from your gallery to save it to this folder.'
              : 'Share a TikTok or Instagram post to Shotti.');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(24),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _EmptyPocketEmblem(
            kind: isPhotosTab
                ? _EmptyEmblemKind.references
                : _EmptyEmblemKind.links,
            size: 46,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          if (isPhotosTab && !isDiscoverFolder) ...[
            const SizedBox(height: 16),
            SpringPressable(
              pressedScale: 0.96,
              onTap: onTapAddPhoto,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.obsidian,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Add Photos from Gallery',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clean horizontal bookmark row for saved social links: crisp platform badge
/// on the left, title or `@handle` + domain in the middle, timestamp on right.
class _LinkBookmarkRow extends StatelessWidget {
  const _LinkBookmarkRow({
    required this.item,
    required this.inbox,
    required this.isSelecting,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  final _ReadyItem item;
  final InboxReference inbox;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final String headline = _extractLinkHeadline(inbox);
    final String domain = _extractLinkDomain(inbox);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${item.semanticLabel}, $domain',
      child: GestureDetector(
        onLongPress: onLongPress,
        child: SpringPressable(
          key: item.cardKey,
          pressedScale: 0.985,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? AppColors.obsidian : Colors.transparent,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0E171216),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: inbox.hasImage
                        ? InboxThumbnail(item: inbox, size: 48)
                        : PlatformGradientCard(
                            platform: inbox.platform,
                            size: 48,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        domain,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isSelecting)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.obsidian
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.obsidian
                            : AppColors.divider,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          )
                        : null,
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTimeOfDay(item.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.north_east_rounded,
                        size: 15,
                        color: AppColors.textSecondary.withValues(alpha: 0.72),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadyToShootCarousel extends StatefulWidget {
  const _ReadyToShootCarousel({
    required this.items,
    required this.mediaBuilder,
    required this.onTapItem,
    required this.onShootItem,
  });

  final List<_ReadyItem> items;
  final Widget Function(_ReadyItem item) mediaBuilder;
  final void Function(_ReadyItem item, String heroTag) onTapItem;
  final void Function(_ReadyItem item) onShootItem;

  @override
  State<_ReadyToShootCarousel> createState() => _ReadyToShootCarouselState();
}

class _ReadyToShootCarouselState extends State<_ReadyToShootCarousel> {
  final ScrollController _controller = ScrollController();
  double _offset = 0.0;
  double _maxExtent = 0.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMetrics());
  }

  @override
  void didUpdateWidget(covariant _ReadyToShootCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncMetrics());
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_controller.hasClients || !mounted) return;
    final pos = _controller.position;
    if ((_offset - pos.pixels).abs() > 0.5 ||
        (_maxExtent - pos.maxScrollExtent).abs() > 0.5) {
      setState(() {
        _offset = pos.pixels;
        _maxExtent = pos.maxScrollExtent;
      });
    }
  }

  void _syncMetrics() {
    if (!_controller.hasClients || !mounted) return;
    final pos = _controller.position;
    setState(() {
      _offset = pos.pixels;
      _maxExtent = pos.maxScrollExtent;
    });
  }

  void _scrollToOffset(double target) {
    if (!_controller.hasClients) return;
    HapticFeedback.selectionClick();
    final clamped = target.clamp(0.0, _maxExtent);
    unawaited(
      _controller.animateTo(
        clamped,
        duration: AppMotion.resolveDuration(
          context,
          const Duration(milliseconds: 320),
        ),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int pageCount = _maxExtent > 4.0
        ? math.max(2, (widget.items.length / 3).ceil())
        : (widget.items.length / 3).ceil();
    final int activePage = _maxExtent <= 0.0 || pageCount <= 1
        ? 0
        : ((_offset / _maxExtent).clamp(0.0, 1.0) * (pageCount - 1))
              .round()
              .clamp(0, pageCount - 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final double divisor = widget.items.length > 3 ? 3.16 : 3.0;
            final double cardWidth = ((constraints.maxWidth - 20.0) / divisor)
                .clamp(88.0, 124.0);

            return SizedBox(
              height: 126,
              child: ListView.separated(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                physics: widget.items.length > 3
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                clipBehavior: Clip.none,
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final item = widget.items[idx];
                  final String heroTag = item.inboxItem != null
                      ? 'vault_ready_inbox_${item.inboxItem!.id}'
                      : 'vault_ready_sample_${item.sampleItem!.sample.id}';
                  return _ReadyToShootQuickCard(
                    item: item,
                    heroTag: heroTag,
                    width: cardWidth,
                    media: widget.mediaBuilder(item),
                    onTap: () => widget.onTapItem(item, heroTag),
                    onShootTap: () => widget.onShootItem(item),
                  );
                },
              ),
            );
          },
        ),
        if (pageCount > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pageCount, (index) {
              final bool isActive = index == activePage;
              return Semantics(
                button: true,
                selected: isActive,
                label: 'Page ${index + 1} of $pageCount',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _scrollToOffset(
                    pageCount <= 1
                        ? 0.0
                        : (index / (pageCount - 1)) * _maxExtent,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: AnimatedContainer(
                      duration: AppMotion.resolveDuration(
                        context,
                        const Duration(milliseconds: 220),
                      ),
                      curve: Curves.easeOutCubic,
                      width: isActive ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.obsidian
                            : AppColors.textPrimary.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

/// Visual-first tile for folder timeline grids.
class _ReadyToShootQuickCard extends StatelessWidget {
  const _ReadyToShootQuickCard({
    required this.item,
    required this.heroTag,
    required this.media,
    required this.onTap,
    required this.onShootTap,
    this.width = 94,
  });

  final _ReadyItem item;
  final String heroTag;
  final Widget media;
  final VoidCallback onTap;
  final VoidCallback onShootTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: item.semanticLabel,
        child: SpringPressable(
          pressedScale: 0.96,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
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
                Hero(
                  tag: heroTag,
                  createRectTween: (begin, end) =>
                      RectTween(begin: begin, end: end),
                  child: media,
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 44,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.obsidian.withValues(alpha: 0.50),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Semantics(
                    button: true,
                    label: 'Shoot ${item.displayTitle}',
                    child: Tooltip(
                      message: 'Shoot now',
                      child: SpringPressable(
                        pressedScale: 0.90,
                        onTap: onShootTap,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xBD121116),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.7,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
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

class _ReadyMediaCard extends StatelessWidget {
  const _ReadyMediaCard({
    required this.item,
    required this.isSelecting,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    this.heroTag,
    this.borderRadius = 20,
  });

  final _ReadyItem item;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final String? heroTag;
  final double borderRadius;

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
    final bool hasAttachedLinkPreview =
        item.isUrl && (item.inboxItem?.hasImage ?? false);

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.semanticLabel,
      child: GestureDetector(
        key: item.cardKey,
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: isSelected ? 0.94 : 1.0,
          duration: AppMotion.resolveDuration(
            context,
            const Duration(milliseconds: 140),
          ),
          child: Container(
            padding: isSelected ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: isSelected ? Colors.black : Colors.transparent,
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x102E131B),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                isSelected
                    ? (borderRadius - 2.5).clamp(0.0, borderRadius)
                    : borderRadius,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  heroTag != null
                      ? Hero(
                          tag: heroTag!,
                          createRectTween: (begin, end) =>
                              RectTween(begin: begin, end: end),
                          child: _buildMedia(),
                        )
                      : _buildMedia(),
                  if (hasAttachedLinkPreview)
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.48),
                        ),
                        alignment: Alignment.center,
                        child: Transform.rotate(
                          angle: -math.pi / 4,
                          child: const Icon(
                            Icons.link_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (isSelecting)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? Colors.black
                              : Colors.black.withValues(alpha: 0.45),
                          border: Border.all(color: Colors.white, width: 1.6),
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 13,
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
      ),
    );
  }
}

/// Compact rounded tile for `Your Recreations` timeline grid.
class _ContactSheetPairCard extends StatelessWidget {
  const _ContactSheetPairCard({
    required this.pair,
    required this.onTap,
    this.onLongPress,
    this.isSelecting = false,
    this.isSelected = false,
  });

  final RecreationPair pair;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelecting;
  final bool isSelected;

  Widget _buildImage(String path) {
    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 360);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 360,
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
    const double borderRadius = 14.0;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Open ${pair.referenceTitle ?? 'recreation pair'}',
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: isSelected ? 0.94 : 1.0,
          duration: AppMotion.resolveDuration(
            context,
            const Duration(milliseconds: 140),
          ),
          child: Container(
            padding: isSelected ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: isSelected ? Colors.black : Colors.transparent,
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x102E131B),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                isSelected ? borderRadius - 2.5 : borderRadius,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildImage(pair.recreationImagePath),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      width: 28,
                      height: 36,
                      padding: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x45171216),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6.0),
                        child: _buildImage(pair.referenceImagePath),
                      ),
                    ),
                  ),
                  if (isSelecting)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? Colors.black
                              : Colors.black.withValues(alpha: 0.45),
                          border: Border.all(color: Colors.white, width: 1.6),
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 13,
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
      ),
    );
  }
}

class _ActionMenuSheet extends StatelessWidget {
  const _ActionMenuSheet({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24171216),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.studioBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final Color fg = isDestructive ? AppColors.error : AppColors.textPrimary;
    return SpringPressable(
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A2E131B),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Swatch row used inside folder creation and color customization modals.
class _FolderColorSwatches extends StatelessWidget {
  const _FolderColorSwatches({
    required this.selectedColor,
    required this.onSelected,
  });

  final int? selectedColor;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final int? colorVal in kVaultFolderColors)
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(colorVal);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colorVal != null ? Color(colorVal) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selectedColor == colorVal
                      ? AppColors.obsidian
                      : AppColors.textPrimary.withValues(alpha: 0.14),
                  width: selectedColor == colorVal ? 2.2 : 1.0,
                ),
                boxShadow: selectedColor == colorVal
                    ? const [
                        BoxShadow(
                          color: Color(0x18171216),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: selectedColor == colorVal
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.obsidian,
                    )
                  : (colorVal == null
                        ? Icon(
                            Icons.block_rounded,
                            size: 14,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.55,
                            ),
                          )
                        : null),
            ),
          ),
      ],
    );
  }
}

/// Self-owning Shotti-styled dialog for creating or renaming a folder.
class _FolderNameDialog extends StatefulWidget {
  const _FolderNameDialog({
    required this.title,
    required this.confirmLabel,
    this.initialValue = '',
    this.showColorPicker = true,
  });

  final String title;
  final String confirmLabel;
  final String initialValue;
  final bool showColorPicker;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final TextEditingController _controller;
  int? _selectedColor;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context)
        .pop((name: _controller.text, colorValue: _selectedColor));
  }

  @override
  Widget build(BuildContext context) {
    return ShottiDialogCard(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F4F6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Folder name (e.g. Portraits, Cafe)',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          if (widget.showColorPicker) ...[
            const SizedBox(height: 16),
            const Text(
              'Folder color',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            _FolderColorSwatches(
              selectedColor: _selectedColor,
              onSelected: (val) => setState(() => _selectedColor = val),
            ),
          ],
        ],
      ),
      cancelLabel: 'Cancel',
      confirmLabel: widget.confirmLabel,
      onConfirm: _submit,
    );
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  const _MonthYearPickerDialog({
    required this.initialYear,
    required this.initialMonth,
    required this.activeMonthKeys,
  });

  final int initialYear;
  final int initialMonth;
  final Set<String> activeMonthKeys;

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
  }

  @override
  Widget build(BuildContext context) {
    return ShottiDialogCard(
      title: 'Select month',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SpringPressable(
                pressedScale: 0.90,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _year--);
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4F4F6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$_year',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.textPrimary,
                ),
              ),
              SpringPressable(
                pressedScale: 0.90,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _year++);
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4F4F6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.15,
            ),
            itemCount: 12,
            itemBuilder: (_, idx) {
              final int month = idx + 1;
              final bool isSelected =
                  _year == widget.initialYear && month == widget.initialMonth;
              final bool hasItems = widget.activeMonthKeys.contains(
                '$_year-$month',
              );
              return SpringPressable(
                pressedScale: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop((year: _year, month: month));
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.obsidian
                        : const Color(0xFFF4F4F6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _shortMonths[idx],
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (hasItems) ...[
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? Colors.white
                                : AppColors.obsidian,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      cancelLabel: 'Cancel',
    );
  }
}

Future<VaultFolder?> _promptFolderNameDialog({
  required BuildContext context,
  required String title,
  required String confirmLabel,
}) async {
  final container = ProviderScope.containerOf(context);
  final ({String name, int? colorValue})? result =
      await showShottiDialog<({String name, int? colorValue})>(
        context: context,
        builder: (_) => _FolderNameDialog(
          title: title,
          confirmLabel: confirmLabel,
          showColorPicker: true,
        ),
      );
  if (result == null || result.name.trim().isEmpty) return null;
  return container
      .read(vaultFoldersProvider.notifier)
      .createFolder(result.name, colorValue: result.colorValue);
}

Future<void> _promptRenameFolder({
  required BuildContext context,
  required WidgetRef ref,
  required VaultFolder folder,
}) async {
  final ({String name, int? colorValue})? result =
      await showShottiDialog<({String name, int? colorValue})>(
        context: context,
        builder: (_) => _FolderNameDialog(
          title: 'Rename folder',
          confirmLabel: 'Save',
          initialValue: folder.name,
          showColorPicker: false,
        ),
      );
  if (result == null || result.name.trim().isEmpty) return;
  final String trimmed = result.name.trim();
  await ref
      .read(vaultFoldersProvider.notifier)
      .renameFolder(folder.id, trimmed);
  if (context.mounted) {
    ShottiToast.show(
      context,
      message: 'Renamed to "$trimmed"',
      type: ShottiToastType.success,
    );
  }
}

Future<void> _showFolderColorDialog({
  required BuildContext context,
  required WidgetRef ref,
  required VaultFolder folder,
}) async {
  int? pickedColor = folder.colorValue;
  final bool? applied = await showShottiDialog<bool>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (context, setModalState) => ShottiDialogCard(
        title: 'Folder color',
        subtitle: folder.name,
        content: _FolderColorSwatches(
          selectedColor: pickedColor,
          onSelected: (val) => setModalState(() => pickedColor = val),
        ),
        cancelLabel: 'Cancel',
        onCancel: () => Navigator.of(dialogCtx).pop(false),
        confirmLabel: 'Apply',
        onConfirm: () => Navigator.of(dialogCtx).pop(true),
      ),
    ),
  );
  if (applied != true) return;
  await ref
      .read(vaultFoldersProvider.notifier)
      .updateFolderColor(folder.id, pickedColor);
  if (context.mounted) {
    ShottiToast.show(
      context,
      message: 'Folder color updated',
      type: ShottiToastType.success,
    );
  }
}

Future<void> _showDefaultFolderColorDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String folderId,
  required String folderName,
  required int? currentColorValue,
}) async {
  int? pickedColor = currentColorValue;
  final bool? applied = await showShottiDialog<bool>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (context, setModalState) => ShottiDialogCard(
        title: 'Folder color',
        subtitle: folderName,
        content: _FolderColorSwatches(
          selectedColor: pickedColor,
          onSelected: (val) => setModalState(() => pickedColor = val),
        ),
        cancelLabel: 'Cancel',
        onCancel: () => Navigator.of(dialogCtx).pop(false),
        confirmLabel: 'Apply',
        onConfirm: () => Navigator.of(dialogCtx).pop(true),
      ),
    ),
  );
  if (applied != true) return;
  await ref
      .read(defaultFolderColorsProvider.notifier)
      .setColor(folderId, pickedColor);
  if (context.mounted) {
    ShottiToast.show(
      context,
      message: 'Folder color updated',
      type: ShottiToastType.success,
    );
  }
}

Future<bool> _confirmDestructiveAction({
  required BuildContext context,
  required String title,
  required String subtitle,
  String confirmLabel = 'Delete',
}) async {
  final bool? confirmed = await showShottiDialog<bool>(
    context: context,
    builder: (dialogCtx) => ShottiDialogCard(
      title: title,
      subtitle: subtitle,
      cancelLabel: 'Cancel',
      onCancel: () => Navigator.of(dialogCtx).pop(false),
      confirmLabel: confirmLabel,
      isDestructive: true,
      onConfirm: () => Navigator.of(dialogCtx).pop(true),
    ),
  );
  return confirmed == true;
}
