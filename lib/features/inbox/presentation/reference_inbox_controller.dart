import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/inbox/data/link_preview_service.dart';
import 'package:shotti_app/features/inbox/data/share_intent_source.dart';
import 'package:shotti_app/features/inbox/data/sqlite_reference_inbox_repository.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/reference_inbox_repository.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';

final referenceInboxRepositoryProvider = Provider<ReferenceInboxRepository>(
  (ref) => SqliteReferenceInboxRepository(
    ownerUid: ref.watch(activeAccountScopeProvider),
  ),
);

final shareIntentSourceProvider = Provider<ShareIntentSource>(
  (ref) => MethodChannelShareIntentSource(),
);

final linkPreviewServiceProvider = Provider<LinkPreviewService>(
  (ref) => HttpLinkPreviewService(),
);

/// Entries just received from an external app, awaiting the lightweight
/// `Added to SHOTTI` confirmation sheet. Cleared once the sheet is shown.
class PendingIntakeNotifier extends Notifier<List<InboxReference>> {
  @override
  List<InboxReference> build() => const [];

  void announce(List<InboxReference> items) {
    if (items.isNotEmpty) state = items;
  }

  void clear() => state = const [];
}

final pendingIntakeProvider =
    NotifierProvider<PendingIntakeNotifier, List<InboxReference>>(
      PendingIntakeNotifier.new,
    );

/// Inbound URL share staged for user choice (`Save as Photo` vs `Save as Link`)
/// before writing anything to SQLite.
class PendingUrlShareNotifier extends Notifier<Uri?> {
  @override
  Uri? build() => null;

  void stage(Uri url) => state = url;

  void clear() => state = null;
}

final pendingUrlShareProvider = NotifierProvider<PendingUrlShareNotifier, Uri?>(
  PendingUrlShareNotifier.new,
);

/// Local Reference Inbox: shared images and URL bookmarks awaiting a shoot.
class ReferenceInboxNotifier extends AsyncNotifier<List<InboxReference>> {
  ReferenceInboxRepository get _repository =>
      ref.read(referenceInboxRepositoryProvider);

  @override
  Future<List<InboxReference>> build() {
    ref.watch(activeAccountScopeProvider);
    ref.watch(referenceInboxRepositoryProvider);
    return _loadSafely();
  }

  Future<List<InboxReference>> _loadSafely() async {
    try {
      return await _repository.getAll();
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to load reference inbox: $error',
        component: 'ReferenceInbox',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  Future<void> _refresh() async {
    state = AsyncValue.data(await _loadSafely());
  }

  /// Re-reads the inbox. Needed when another Shotti activity instance (for
  /// example a share handled while the app was in the background) wrote to the
  /// same database.
  Future<void> reload() => _refresh();

  /// Stores everything in [payload] and returns the new entries (newest
  /// first). One image plus a URL in the same share becomes a single bookmark
  /// with the image attached as its screenshot.
  Future<List<InboxReference>> ingest(SharedPayload payload) async {
    final added = <InboxReference>[];
    final url = SharedUrlParser.extractFirstUrl(payload.text);
    final images = payload.imagePaths;

    try {
      if (url != null && images.length == 1) {
        final bookmark = await _repository.addUrl(url);
        added.add(await _repository.attachImage(bookmark.id, images.first));
      } else {
        for (final path in images) {
          added.add(await _repository.addImage(path));
        }
        if (url != null) {
          final entry = await _repository.addUrl(url);
          added.add(entry);
          unawaited(_populatePreview(entry));
        }
      }
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to store shared content: $error',
        component: 'ReferenceInbox',
        error: error,
        stackTrace: stackTrace,
      );
    }

    await _refresh();
    return added.reversed.toList(growable: false);
  }

  Future<void> _populatePreview(InboxReference entry) async {
    final sourceUrl = entry.sourceUrl;
    if (sourceUrl == null || entry.hasImage) return;
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null) return;

    try {
      final result = await ref
          .read(linkPreviewServiceProvider)
          .fetchPreview(uri);
      await _repository.applyPreview(
        entry.id,
        previewState: result.state,
        previewImagePath: result.localImagePath,
        title: result.title,
      );
      await _refresh();
    } catch (error) {
      AppLogger.w(
        'Skipped preview apply for ${entry.id}: $error',
        component: 'ReferenceInbox',
      );
    }
  }

  /// Ingests and queues the confirmation sheet.
  Future<void> ingestAndAnnounce(SharedPayload payload) async {
    final added = await ingest(payload);
    ref.read(pendingIntakeProvider.notifier).announce(added);
  }

  /// Saves a local image file directly as a shootable photo entry.
  Future<InboxReference?> saveImageFile(String sourcePath) async {
    try {
      final entry = await _repository.addImage(sourcePath);
      await _refresh();
      return entry;
    } catch (error) {
      AppLogger.w(
        'Failed to save inbox photo: $error',
        component: 'ReferenceInbox',
      );
      return null;
    }
  }

  /// Saves a URL bookmark with optional preview metadata.
  Future<InboxReference?> saveUrlBookmark(
    Uri url, {
    InboxPreviewState? previewState,
    String? previewImagePath,
    String? title,
  }) async {
    try {
      var entry = await _repository.addUrl(url);
      if (previewState != null ||
          previewImagePath != null ||
          (title != null && title.trim().isNotEmpty)) {
        entry = await _repository.applyPreview(
          entry.id,
          previewState: previewState ?? InboxPreviewState.urlReceived,
          previewImagePath: previewImagePath,
          title: title,
        );
      }
      await _refresh();
      return entry;
    } catch (error) {
      AppLogger.w(
        'Failed to save URL bookmark: $error',
        component: 'ReferenceInbox',
      );
      return null;
    }
  }

  Future<InboxReference?> attachImage(String id, String sourcePath) async {
    try {
      final updated = await _repository.attachImage(id, sourcePath);
      await _refresh();
      return updated;
    } catch (error) {
      AppLogger.w(
        'Failed to attach image: $error',
        component: 'ReferenceInbox',
      );
      return null;
    }
  }

  Future<void> removeAttachedImage(String id) async {
    await _repository.removeAttachedImage(id);
    await _refresh();
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    await _refresh();
  }
}

final referenceInboxProvider =
    AsyncNotifierProvider<ReferenceInboxNotifier, List<InboxReference>>(
      ReferenceInboxNotifier.new,
    );
