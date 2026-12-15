import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/studio/presentation/vault_folders_provider.dart';

enum _DarkroomFolderViewMode { cards, stacked }

enum _DarkroomDateFilterKind { allTime, day, month, range }

enum _DarkroomFilterMenuAction { allTime, today, yesterday, month, day, range }

const List<String> _darkroomShortMonths = [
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

const List<String> _darkroomWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class _DarkroomDateFilterSpec {
  const _DarkroomDateFilterSpec.allTime()
    : kind = _DarkroomDateFilterKind.allTime,
      start = null,
      end = null;

  const _DarkroomDateFilterSpec.day(DateTime date)
    : kind = _DarkroomDateFilterKind.day,
      start = date,
      end = null;

  const _DarkroomDateFilterSpec.month(DateTime firstOfMonth)
    : kind = _DarkroomDateFilterKind.month,
      start = firstOfMonth,
      end = null;

  const _DarkroomDateFilterSpec.range(DateTime s, DateTime e)
    : kind = _DarkroomDateFilterKind.range,
      start = s,
      end = e;

  final _DarkroomDateFilterKind kind;
  final DateTime? start;
  final DateTime? end;

  bool get isAllTime => kind == _DarkroomDateFilterKind.allTime;

  bool matches(DateTime dt, {DateTime? now}) {
    final DateTime local = dt.toLocal();
    switch (kind) {
      case _DarkroomDateFilterKind.allTime:
        return true;
      case _DarkroomDateFilterKind.day:
        final s = start!;
        return local.year == s.year &&
            local.month == s.month &&
            local.day == s.day;
      case _DarkroomDateFilterKind.month:
        final s = start!;
        return local.year == s.year && local.month == s.month;
      case _DarkroomDateFilterKind.range:
        final s = DateTime(start!.year, start!.month, start!.day);
        final e = DateTime(end!.year, end!.month, end!.day, 23, 59, 59, 999);
        return !local.isBefore(s) && !local.isAfter(e);
    }
  }

  String label({DateTime? now}) {
    final DateTime refNow = now ?? DateTime.now();
    switch (kind) {
      case _DarkroomDateFilterKind.allTime:
        return 'All Time';
      case _DarkroomDateFilterKind.day:
        final s = start!;
        final DateTime today = DateTime(refNow.year, refNow.month, refNow.day);
        final DateTime d = DateTime(s.year, s.month, s.day);
        final int diff = today.difference(d).inDays;
        if (diff == 0) return 'Today';
        if (diff == 1) return 'Yesterday';
        final String base = '${_darkroomShortMonths[s.month - 1]} ${s.day}';
        return s.year == refNow.year ? base : '$base, ${s.year}';
      case _DarkroomDateFilterKind.month:
        final s = start!;
        return '${_darkroomShortMonths[s.month - 1]} ${s.year}';
      case _DarkroomDateFilterKind.range:
        final s = start!;
        final e = end!;
        final String sStr = '${_darkroomShortMonths[s.month - 1]} ${s.day}';
        final String eStr = s.month == e.month && s.year == e.year
            ? '${e.day}'
            : '${_darkroomShortMonths[e.month - 1]} ${e.day}';
        return e.year == refNow.year
            ? '$sStr – $eStr'
            : '$sStr – $eStr, ${e.year}';
    }
  }
}

class _DarkroomReadyItem {
  const _DarkroomReadyItem.inbox(InboxReference item)
    : inboxItem = item,
      sampleItem = null;

  const _DarkroomReadyItem.sample(DemoShowcaseItem item)
    : inboxItem = null,
      sampleItem = item;

  final InboxReference? inboxItem;
  final DemoShowcaseItem? sampleItem;

  String get selectionKey => inboxItem != null
      ? 'inbox:${inboxItem!.id}'
      : 'sample:${sampleItem!.sample.id}';

  String get displayTitle =>
      inboxItem?.displayTitle ?? sampleItem!.sample.title;

  DateTime get createdAt => inboxItem?.createdAt ?? DateTime.now();
}

class _DarkroomFolderSpec {
  const _DarkroomFolderSpec({
    required this.id,
    required this.name,
    required this.items,
    required this.defaultAccentColor,
    required this.emptyIcon,
    this.customColorValue,
  });

  final String id;
  final String name;
  final List<_DarkroomReadyItem> items;
  final Color defaultAccentColor;
  final IconData emptyIcon;
  final int? customColorValue;
}

class _DarkroomTimelineSection {
  const _DarkroomTimelineSection({required this.label, required this.items});
  final String label;
  final List<_DarkroomReadyItem> items;
}

/// Darkroom-styled Saved references browser for [InCameraReferenceTray],
/// matching `Studio` folder browsing (`Photos`, `Discover`, and custom folders
/// excluding `Links`) with Cards/Stacked views and folder date filtering, while
/// omitting `+` add and `⋮` overflow controls inside camera selection.
class DarkroomSavedReferencesBrowser extends ConsumerStatefulWidget {
  const DarkroomSavedReferencesBrowser({
    super.key,
    required this.inboxPhotos,
    required this.savedItems,
    required this.loadingTileId,
    required this.onSelectInboxItem,
    required this.onSelectSample,
    required this.onExploreDiscover,
    this.onFolderOpenChanged,
  });

  final List<InboxReference> inboxPhotos;
  final List<DemoShowcaseItem> savedItems;
  final String? loadingTileId;
  final ValueChanged<InboxReference> onSelectInboxItem;
  final ValueChanged<SampleReferenceItem> onSelectSample;
  final VoidCallback onExploreDiscover;
  final ValueChanged<bool>? onFolderOpenChanged;

  @override
  ConsumerState<DarkroomSavedReferencesBrowser> createState() =>
      DarkroomSavedReferencesBrowserState();
}

class DarkroomSavedReferencesBrowserState
    extends ConsumerState<DarkroomSavedReferencesBrowser> {
  _DarkroomFolderViewMode _viewMode = _DarkroomFolderViewMode.cards;
  String? _openFolderId;
  _DarkroomDateFilterSpec _dateFilter = const _DarkroomDateFilterSpec.allTime();

  bool get hasOpenFolder => _openFolderId != null;

  bool popOpenFolder() {
    if (_openFolderId == null) return false;
    setState(() {
      _openFolderId = null;
      _dateFilter = const _DarkroomDateFilterSpec.allTime();
    });
    widget.onFolderOpenChanged?.call(false);
    return true;
  }

  void _openFolder(String folderId) {
    HapticFeedback.selectionClick();
    setState(() {
      _openFolderId = folderId;
      _dateFilter = const _DarkroomDateFilterSpec.allTime();
    });
    widget.onFolderOpenChanged?.call(true);
  }

  List<_DarkroomFolderSpec> _buildFolders({
    required List<VaultFolder> customFolders,
    required Map<String, int> defaultColors,
  }) {
    final List<_DarkroomReadyItem> photoEntries =
        widget.inboxPhotos
            .where((i) => i.kind == InboxItemKind.image && i.imagePath != null)
            .map(_DarkroomReadyItem.inbox)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final List<_DarkroomReadyItem> discoverEntries = widget.savedItems
        .map(_DarkroomReadyItem.sample)
        .toList();

    final Map<String, _DarkroomReadyItem> byKey = <String, _DarkroomReadyItem>{
      for (final item in photoEntries) item.selectionKey: item,
      for (final item in discoverEntries) item.selectionKey: item,
    };

    final List<_DarkroomFolderSpec> folders = <_DarkroomFolderSpec>[
      _DarkroomFolderSpec(
        id: kDefaultPhotosFolderId,
        name: 'Photos',
        items: photoEntries,
        defaultAccentColor: const Color(0xFF453643),
        emptyIcon: Icons.photo_library_outlined,
        customColorValue: defaultColors[kDefaultPhotosFolderId],
      ),
      _DarkroomFolderSpec(
        id: kDefaultDiscoverFolderId,
        name: 'Discover',
        items: discoverEntries,
        defaultAccentColor: const Color(0xFF31394F),
        emptyIcon: Icons.auto_awesome_outlined,
        customColorValue: defaultColors[kDefaultDiscoverFolderId],
      ),
    ];

    for (final folder in customFolders) {
      if (folder.id == kDefaultLinksFolderId) continue;
      final List<_DarkroomReadyItem> matched = <_DarkroomReadyItem>[
        for (final key in folder.itemKeys)
          if (byKey.containsKey(key)) byKey[key]!,
      ];
      folders.add(
        _DarkroomFolderSpec(
          id: folder.id,
          name: folder.name,
          items: matched,
          defaultAccentColor: const Color(0xFF332F38),
          emptyIcon: Icons.folder_open_rounded,
          customColorValue: folder.colorValue,
        ),
      );
    }

    return folders;
  }

  @override
  Widget build(BuildContext context) {
    final customFolders = ref.watch(vaultFoldersProvider);
    final defaultColors = ref.watch(defaultFolderColorsProvider);
    final totalSaved = widget.inboxPhotos.length + widget.savedItems.length;

    if (totalSaved == 0 && customFolders.isEmpty) {
      return _buildGlobalEmptyState();
    }

    final folders = _buildFolders(
      customFolders: customFolders,
      defaultColors: defaultColors,
    );

    _DarkroomFolderSpec? openFolder;
    if (_openFolderId != null) {
      for (final f in folders) {
        if (f.id == _openFolderId) {
          openFolder = f;
          break;
        }
      }
      if (openFolder == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) popOpenFolder();
        });
      }
    }

    return AnimatedSwitcher(
      duration: AppMotion.resolveDuration(context, AppMotion.state),
      switchInCurve: AppMotion.easeOutExpo,
      switchOutCurve: Curves.easeOut,
      child: openFolder != null
          ? _buildFolderDetailView(openFolder)
          : _buildFoldersRootView(folders),
    );
  }

  Widget _buildGlobalEmptyState() {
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
              'Bookmark looks in Discover or add photos in Studio to organize them into folders here.',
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
              onPressed: widget.onExploreDiscover,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoldersRootView(List<_DarkroomFolderSpec> folders) {
    return Column(
      key: const ValueKey('darkroom_saved_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                '${folders.length} Folders',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.56),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              _DarkroomViewModeToggle(
                key: const Key('tray_saved_view_toggle'),
                mode: _viewMode,
                onChanged: (next) => setState(() => _viewMode = next),
              ),
            ],
          ),
        ),
        Expanded(
          child: _viewMode == _DarkroomFolderViewMode.cards
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.96,
                  ),
                  itemCount: folders.length,
                  itemBuilder: (_, index) {
                    final folder = folders[index];
                    return _DarkroomFolderCardTile(
                      key: Key('tray_folder_${folder.id}'),
                      folder: folder,
                      onTap: () => _openFolder(folder.id),
                    );
                  },
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  itemCount: folders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final folder = folders[index];
                    return _DarkroomFolderListRow(
                      key: Key('tray_folder_${folder.id}'),
                      folder: folder,
                      onTap: () => _openFolder(folder.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  List<_DarkroomTimelineSection> _groupByTimeline(
    List<_DarkroomReadyItem> items,
  ) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<_DarkroomTimelineSection> sections = [];
    String? activeLabel;
    List<_DarkroomReadyItem> bucket = [];

    for (final item in items) {
      final DateTime local = item.createdAt.toLocal();
      final DateTime day = DateTime(local.year, local.month, local.day);
      final int diff = today.difference(day).inDays;
      final String label;
      if (diff <= 0) {
        label = 'Today';
      } else if (diff == 1) {
        label = 'Yesterday';
      } else if (diff < 7) {
        label = _darkroomWeekdays[day.weekday - 1];
      } else if (day.year == today.year) {
        label = '${_darkroomShortMonths[day.month - 1]} ${day.day}';
      } else {
        label =
            '${_darkroomShortMonths[day.month - 1]} ${day.day}, ${day.year}';
      }

      if (activeLabel != label) {
        if (activeLabel != null) {
          sections.add(
            _DarkroomTimelineSection(label: activeLabel, items: bucket),
          );
        }
        activeLabel = label;
        bucket = [item];
      } else {
        bucket.add(item);
      }
    }
    if (activeLabel != null && bucket.isNotEmpty) {
      sections.add(_DarkroomTimelineSection(label: activeLabel, items: bucket));
    }
    return sections;
  }

  Future<void> _onFilterMenuSelected(
    _DarkroomFilterMenuAction action,
    List<_DarkroomReadyItem> allFolderItems,
  ) async {
    HapticFeedback.selectionClick();
    final DateTime now = DateTime.now();
    switch (action) {
      case _DarkroomFilterMenuAction.allTime:
        setState(() => _dateFilter = const _DarkroomDateFilterSpec.allTime());
      case _DarkroomFilterMenuAction.today:
        setState(() => _dateFilter = _DarkroomDateFilterSpec.day(now));
      case _DarkroomFilterMenuAction.yesterday:
        setState(
          () => _dateFilter = _DarkroomDateFilterSpec.day(
            now.subtract(const Duration(days: 1)),
          ),
        );
      case _DarkroomFilterMenuAction.month:
        final activeKeys = <String>{
          for (final item in allFolderItems)
            '${item.createdAt.toLocal().year}-${item.createdAt.toLocal().month}',
        };
        final result = await showDialog<({int year, int month})>(
          context: context,
          builder: (_) => _DarkroomMonthYearPickerDialog(
            initialYear: _dateFilter.start?.year ?? now.year,
            initialMonth: _dateFilter.start?.month ?? now.month,
            activeMonthKeys: activeKeys,
          ),
        );
        if (result != null && mounted) {
          setState(
            () => _dateFilter = _DarkroomDateFilterSpec.month(
              DateTime(result.year, result.month),
            ),
          );
        }
      case _DarkroomFilterMenuAction.day:
        final picked = await showDatePicker(
          context: context,
          initialDate: _dateFilter.start ?? now,
          firstDate: DateTime(2020),
          lastDate: now.add(const Duration(days: 1)),
          builder: (ctx, child) =>
              Theme(data: AppTheme.cameraDarkTheme, child: child!),
        );
        if (picked != null && mounted) {
          setState(() => _dateFilter = _DarkroomDateFilterSpec.day(picked));
        }
      case _DarkroomFilterMenuAction.range:
        final pickedRange = await showDateRangePicker(
          context: context,
          initialDateRange: _dateFilter.kind == _DarkroomDateFilterKind.range
              ? DateTimeRange(start: _dateFilter.start!, end: _dateFilter.end!)
              : null,
          firstDate: DateTime(2020),
          lastDate: now.add(const Duration(days: 1)),
          builder: (ctx, child) =>
              Theme(data: AppTheme.cameraDarkTheme, child: child!),
        );
        if (pickedRange != null && mounted) {
          setState(
            () => _dateFilter = _DarkroomDateFilterSpec.range(
              pickedRange.start,
              pickedRange.end,
            ),
          );
        }
    }
  }

  Widget _buildFolderDetailView(_DarkroomFolderSpec folder) {
    final List<_DarkroomReadyItem> filteredItems = folder.items
        .where((item) => _dateFilter.matches(item.createdAt))
        .toList();
    final List<_DarkroomTimelineSection> sections = _groupByTimeline(
      filteredItems,
    );

    final String countText = _dateFilter.isAllTime
        ? '${folder.items.length} ${folder.items.length == 1 ? 'item' : 'items'}'
        : '${filteredItems.length} of ${folder.items.length}';

    return Column(
      key: ValueKey('darkroom_folder_detail_${folder.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Folder header — back button + title + count ONLY (no + or ⋮ controls)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Back to Saved folders',
                child: SpringPressable(
                  key: const Key('tray_folder_back_button'),
                  pressedScale: 0.92,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    popOpenFolder();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.darkroomSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: AppColors.darkroomPorcelain,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folder.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkroomPorcelain,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      countText,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.56),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Date/Filter bar: left All Time / date indicator pill + right Filter menu
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              SpringPressable(
                key: const Key('tray_folder_date_pill'),
                pressedScale: 0.96,
                onTap: _dateFilter.isAllTime
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _dateFilter =
                              const _DarkroomDateFilterSpec.allTime(),
                        );
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _dateFilter.isAllTime
                        ? AppColors.darkroomSurface
                        : AppColors.darkroomPorcelain,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _dateFilter.isAllTime
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: _dateFilter.isAllTime
                            ? Colors.white70
                            : AppColors.darkroomCanvas,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _dateFilter.label(),
                        style: TextStyle(
                          color: _dateFilter.isAllTime
                              ? Colors.white.withValues(alpha: 0.88)
                              : AppColors.darkroomCanvas,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (!_dateFilter.isAllTime) ...[
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: AppColors.darkroomCanvas,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Theme(
                data: AppTheme.cameraDarkTheme,
                child: PopupMenuButton<_DarkroomFilterMenuAction>(
                  key: const Key('tray_folder_filter_button'),
                  constraints: const BoxConstraints(
                    minWidth: 210,
                    maxWidth: 268,
                  ),
                  color: AppColors.darkroomSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  onSelected: (action) =>
                      _onFilterMenuSelected(action, folder.items),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.allTime,
                      child: Row(
                        children: [
                          Icon(
                            Icons.all_inclusive_rounded,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('All Time', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.today,
                      child: Row(
                        children: [
                          Icon(
                            Icons.today_rounded,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('Today', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.yesterday,
                      child: Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('Yesterday', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.month,
                      child: Row(
                        children: [
                          Icon(
                            Icons.date_range_outlined,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('Specific Month', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.day,
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_outlined,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('Specific Date', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _DarkroomFilterMenuAction.range,
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_view_month_outlined,
                            size: 17,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text('Date Range', maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.darkroomSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.86),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Filter',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.90),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: filteredItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(folder.emptyIcon, size: 32, color: Colors.white38),
                        const SizedBox(height: 10),
                        Text(
                          _dateFilter.isAllTime
                              ? 'This folder is empty'
                              : 'No references on this date',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.darkroomPorcelain,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _dateFilter.isAllTime
                              ? 'Add photos or bookmarks in Studio to populate this folder.'
                              : 'Try clearing the date filter or choosing another date range.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.56),
                            fontSize: 12.5,
                          ),
                        ),
                        if (!_dateFilter.isAllTime) ...[
                          const SizedBox(height: 14),
                          AppButton(
                            label: 'Show All Time',
                            variant: AppButtonVariant.secondary,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _dateFilter =
                                    const _DarkroomDateFilterSpec.allTime(),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          for (final section in sections) ...[
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: 6,
                                  bottom: 8,
                                ),
                                child: Text(
                                  section.label,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            SliverGrid(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                idx,
                              ) {
                                final item = section.items[idx];
                                final isInbox = item.inboxItem != null;
                                final tileId = isInbox
                                    ? item.inboxItem!.id
                                    : item.sampleItem!.sample.id;
                                final isLoading =
                                    widget.loadingTileId == tileId;
                                return _buildDarkroomReferenceTile(
                                  item: item,
                                  isLoading: isLoading,
                                  onTap: isLoading
                                      ? null
                                      : () {
                                          if (isInbox) {
                                            widget.onSelectInboxItem(
                                              item.inboxItem!,
                                            );
                                          } else {
                                            widget.onSelectSample(
                                              item.sampleItem!.sample,
                                            );
                                          }
                                        },
                                );
                              }, childCount: section.items.length),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                    childAspectRatio: 0.80,
                                  ),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 10),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildDarkroomReferenceTile({
    required _DarkroomReadyItem item,
    required bool isLoading,
    required VoidCallback? onTap,
  }) {
    final isInbox = item.inboxItem != null;
    final key = isInbox
        ? Key('tray_inbox_${item.inboxItem!.id}')
        : Key('tray_saved_${item.sampleItem!.sample.id}');

    final Widget imageWidget;
    if (isInbox) {
      final path = item.inboxItem!.imagePath!;
      imageWidget = path.startsWith('assets/')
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
            );
    } else {
      imageWidget = Image.asset(
        item.sampleItem!.sample.assetPath,
        fit: BoxFit.cover,
        cacheWidth: 320,
      );
    }

    return SpringPressable(
      key: key,
      pressedScale: 0.96,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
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
                item.displayTitle,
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
}

class _DarkroomViewModeToggle extends StatelessWidget {
  const _DarkroomViewModeToggle({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final _DarkroomFolderViewMode mode;
  final ValueChanged<_DarkroomFolderViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool isCards = mode == _DarkroomFolderViewMode.cards;
    final Duration duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 290),
    );
    const Curve glideCurve = Cubic(0.25, 0.85, 0.35, 1.0);

    return Semantics(
      container: true,
      label: 'Saved folders view mode',
      child: Container(
        width: 80,
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.darkroomSheet,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: duration,
              curve: glideCurve,
              alignment: Alignment(isCards ? -1.0 : 1.0, 0.0),
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.darkroomPorcelain,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _toggleSegment(
                  key: const Key('tray_saved_view_cards'),
                  icon: Icons.grid_view_rounded,
                  selected: isCards,
                  label: 'Cards view',
                  onTap: () {
                    if (!isCards) {
                      HapticFeedback.selectionClick();
                      onChanged(_DarkroomFolderViewMode.cards);
                    }
                  },
                ),
                _toggleSegment(
                  key: const Key('tray_saved_view_stacked'),
                  icon: Icons.view_agenda_rounded,
                  selected: !isCards,
                  label: 'Stacked view',
                  onTap: () {
                    if (isCards) {
                      HapticFeedback.selectionClick();
                      onChanged(_DarkroomFolderViewMode.stacked);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleSegment({
    required Key key,
    required IconData icon,
    required bool selected,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Tooltip(
          message: label,
          child: GestureDetector(
            key: key,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Center(
              child: Icon(
                icon,
                size: 16,
                color: selected ? AppColors.darkroomCanvas : Colors.white70,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkroomFolderCardTile extends StatelessWidget {
  const _DarkroomFolderCardTile({
    super.key,
    required this.folder,
    required this.onTap,
  });

  final _DarkroomFolderSpec folder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color baseShell = folder.customColorValue != null
        ? Color.lerp(
            AppColors.darkroomSurface,
            Color(folder.customColorValue!),
            0.30,
          )!
        : folder.defaultAccentColor;
    final Color backTop = Color.lerp(baseShell, Colors.white, 0.08)!;
    final Color backBottom = Color.lerp(baseShell, Colors.black, 0.22)!;

    return Semantics(
      button: true,
      label: '${folder.name} folder, ${folder.items.length} saved items',
      child: SpringPressable(
        pressedScale: 0.96,
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  ClipPath(
                    clipper: const _DarkroomFolderBackClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [backTop, backBottom],
                        ),
                      ),
                    ),
                  ),
                  if (folder.items.isNotEmpty)
                    Positioned(
                      left: 14,
                      right: 14,
                      top: 16,
                      bottom: 26,
                      child: _DarkroomFolderPeekCards(
                        items: folder.items.take(3).toList(),
                      ),
                    )
                  else
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 22,
                      child: Center(
                        child: Icon(
                          folder.emptyIcon,
                          size: 28,
                          color: Colors.white.withValues(alpha: 0.34),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 68,
                    child: ClipPath(
                      clipper: const _DarkroomFolderFrontClipper(),
                      child: ClipRect(
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  const Color(0xFF2D2C35)
                                      .withValues(alpha: 0.88),
                                  const Color(0xFF1D1C22)
                                      .withValues(alpha: 0.94),
                                ],
                              ),
                              border: Border(
                                top: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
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
            const SizedBox(height: 8),
            Text(
              folder.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.darkroomPorcelain,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.15,
              ),
            ),
            Text(
              folder.items.isEmpty
                  ? 'Empty'
                  : '${folder.items.length} ${folder.items.length == 1 ? 'item' : 'items'}',
              maxLines: 1,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.52),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkroomFolderListRow extends StatelessWidget {
  const _DarkroomFolderListRow({
    super.key,
    required this.folder,
    required this.onTap,
  });

  final _DarkroomFolderSpec folder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstItem = folder.items.isNotEmpty ? folder.items.first : null;
    final Color tint = folder.customColorValue != null
        ? Color.lerp(
            AppColors.darkroomSurface,
            Color(folder.customColorValue!),
            0.22,
          )!
        : AppColors.darkroomSurface;

    return Semantics(
      button: true,
      label: '${folder.name} folder, ${folder.items.length} saved items',
      child: SpringPressable(
        pressedScale: 0.985,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: firstItem != null
                      ? _buildTinyThumb(firstItem)
                      : ColoredBox(
                          color: Colors.white.withValues(alpha: 0.06),
                          child: Icon(
                            folder.emptyIcon,
                            size: 22,
                            color: Colors.white54,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folder.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkroomPorcelain,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      folder.items.isEmpty
                          ? 'Empty'
                          : '${folder.items.length} ${folder.items.length == 1 ? 'item' : 'items'}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.56),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.white.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DarkroomFolderPeekCards extends StatelessWidget {
  const _DarkroomFolderPeekCards({required this.items});

  final List<_DarkroomReadyItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final int count = math.min(items.length, 3);
        const List<double> angles = [-0.15, 0.12, -0.03];

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (int i = 0; i < count; i++)
              Positioned(
                left: count == 1
                    ? (w - w * 0.56) / 2
                    : (count == 2
                          ? (i == 0 ? w * 0.08 : w * 0.36)
                          : (i == 0
                                ? 2
                                : i == 1
                                ? w * 0.38
                                : w * 0.20)),
                top: i == 1 ? 4.0 : (i == 2 ? -2.0 : 0.0),
                width: w * 0.54,
                height: h * 0.94,
                child: Transform.rotate(
                  angle: angles[i % angles.length],
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.darkroomSheet,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.26),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _buildTinyThumb(items[i]),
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

Widget _buildTinyThumb(_DarkroomReadyItem item) {
  if (item.inboxItem != null) {
    final path = item.inboxItem!.imagePath!;
    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: BoxFit.cover, cacheWidth: 200);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 200,
      errorBuilder: (_, _, _) =>
          const ColoredBox(color: AppColors.darkroomSurface),
    );
  }
  return Image.asset(
    item.sampleItem!.sample.assetPath,
    fit: BoxFit.cover,
    cacheWidth: 200,
  );
}

class _DarkroomFolderBackClipper extends CustomClipper<Path> {
  const _DarkroomFolderBackClipper();

  @override
  Path getClip(Size size) {
    final double w = size.width;
    final double h = size.height;
    const double r = 16.0;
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

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DarkroomFolderFrontClipper extends CustomClipper<Path> {
  const _DarkroomFolderFrontClipper();

  @override
  Path getClip(Size size) {
    final double w = size.width;
    final double h = size.height;
    const double r = 16.0;
    const double dip = 9.0;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w * 0.28, 0)
      ..cubicTo(w * 0.32, 0, w * 0.335, dip, w * 0.375, dip)
      ..lineTo(w * 0.625, dip)
      ..cubicTo(w * 0.665, dip, w * 0.68, 0, w * 0.72, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DarkroomMonthYearPickerDialog extends StatefulWidget {
  const _DarkroomMonthYearPickerDialog({
    required this.initialYear,
    required this.initialMonth,
    required this.activeMonthKeys,
  });

  final int initialYear;
  final int initialMonth;
  final Set<String> activeMonthKeys;

  @override
  State<_DarkroomMonthYearPickerDialog> createState() =>
      _DarkroomMonthYearPickerDialogState();
}

class _DarkroomMonthYearPickerDialogState
    extends State<_DarkroomMonthYearPickerDialog> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.darkroomSheet,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select month',
              style: TextStyle(
                color: AppColors.darkroomPorcelain,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _year--);
                  },
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppColors.darkroomPorcelain,
                  ),
                ),
                Text(
                  '$_year',
                  style: const TextStyle(
                    color: AppColors.darkroomPorcelain,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _year++);
                  },
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.darkroomPorcelain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                          ? AppColors.darkroomPorcelain
                          : AppColors.darkroomSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _darkroomShortMonths[idx],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.darkroomCanvas
                                : AppColors.darkroomPorcelain,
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
                                  ? AppColors.darkroomCanvas
                                  : AppColors.darkroomGold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
