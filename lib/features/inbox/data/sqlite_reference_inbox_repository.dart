import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/reference_inbox_repository.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';
import 'package:shotti_app/features/recreations/data/local_database.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';

/// SQLite-backed [ReferenceInboxRepository]. Images live in the app-owned
/// `inbox` folder; URL entries store only the bookmark.
class SqliteReferenceInboxRepository implements ReferenceInboxRepository {
  SqliteReferenceInboxRepository({
    LocalDatabase? localDatabase,
    BaseLocalMediaStorage? mediaStorage,
    DateTime Function()? clock,
    String ownerUid = kGuestAccountScope,
  }) : _localDatabase = localDatabase ?? LocalDatabase(),
       _mediaStorage =
           mediaStorage ?? const LocalMediaStorage(folderName: 'inbox'),
       _clock = clock ?? DateTime.now,
       _ownerUid = ownerUid.trim().isEmpty
           ? kGuestAccountScope
           : ownerUid.trim();

  static const String _table = LocalDatabase.tableReferenceInbox;

  final LocalDatabase _localDatabase;
  final BaseLocalMediaStorage _mediaStorage;
  final DateTime Function() _clock;
  final String _ownerUid;
  static int _sequence = 0;

  String _newId() => 'inbox_${_clock().microsecondsSinceEpoch}_${_sequence++}';

  Map<String, Object?> _scopedRow(InboxReference entry) {
    return Map<String, Object?>.from(entry.toMap())..['owner_uid'] = _ownerUid;
  }

  @override
  Future<List<InboxReference>> getAll() async {
    final db = await _localDatabase.database;
    final rows = await db.query(
      _table,
      where: 'owner_uid = ?',
      whereArgs: [_ownerUid],
      orderBy: 'created_at DESC',
    );
    return rows.map(InboxReference.fromMap).toList(growable: false);
  }

  Future<InboxReference?> _getById(String id) async {
    final db = await _localDatabase.database;
    final rows = await db.query(
      _table,
      where: 'id = ? AND owner_uid = ?',
      whereArgs: [id, _ownerUid],
      limit: 1,
    );
    return rows.isEmpty ? null : InboxReference.fromMap(rows.first);
  }

  Future<InboxReference> _require(String id) async {
    final entry = await _getById(id);
    if (entry == null) {
      throw StateError('Inbox reference $id no longer exists.');
    }
    return entry;
  }

  Future<void> _update(InboxReference entry) async {
    final db = await _localDatabase.database;
    await db.update(
      _table,
      _scopedRow(entry),
      where: 'id = ? AND owner_uid = ?',
      whereArgs: [entry.id, _ownerUid],
    );
  }

  @override
  Future<InboxReference> addImage(String sourcePath) async {
    final storedPath = await _mediaStorage.persistMediaFile(
      sourcePath,
      prefix: 'inbox',
    );
    final entry = InboxReference(
      id: _newId(),
      kind: InboxItemKind.image,
      platform: SharedPlatform.web,
      previewState: InboxPreviewState.imageReceived,
      createdAt: _clock(),
      imagePath: storedPath,
    );
    final db = await _localDatabase.database;
    await db.insert(_table, _scopedRow(entry));
    return entry;
  }

  @override
  Future<InboxReference> addUrl(Uri url) async {
    final entry = InboxReference(
      id: _newId(),
      kind: InboxItemKind.url,
      platform: SharedUrlParser.detectPlatform(url),
      previewState: InboxPreviewState.urlReceived,
      createdAt: _clock(),
      sourceUrl: url.toString(),
    );
    final db = await _localDatabase.database;
    await db.insert(_table, _scopedRow(entry));
    return entry;
  }

  @override
  Future<InboxReference> attachImage(String id, String sourcePath) async {
    final existing = await _require(id);
    final storedPath = await _mediaStorage.persistMediaFile(
      sourcePath,
      prefix: 'inbox',
    );
    final previous = existing.imagePath;
    final updated = existing.copyWith(
      imagePath: storedPath,
      previewState: existing.kind == InboxItemKind.url
          ? InboxPreviewState.screenshotAttached
          : existing.previewState,
    );
    await _update(updated);
    if (previous != null && previous != storedPath) {
      await _mediaStorage.deleteMediaFile(previous);
    }
    return updated;
  }

  @override
  Future<InboxReference> applyPreview(
    String id, {
    required InboxPreviewState previewState,
    String? previewImagePath,
    String? title,
  }) async {
    final existing = await _getById(id);
    if (existing == null) {
      if (previewImagePath != null) {
        await _mediaStorage.deleteMediaFile(previewImagePath);
      }
      throw StateError('Inbox reference $id no longer exists.');
    }
    // Never overwrite a photo/screenshot that the user explicitly attached.
    if (existing.previewState == InboxPreviewState.screenshotAttached) {
      if (previewImagePath != null && previewImagePath != existing.imagePath) {
        await _mediaStorage.deleteMediaFile(previewImagePath);
      }
      return existing;
    }

    final previous = existing.imagePath;
    final cleanTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : null;
    final updated = existing.copyWith(
      previewState: previewState,
      imagePath: previewImagePath,
      title: cleanTitle,
    );
    await _update(updated);
    if (previous != null &&
        previewImagePath != null &&
        previous != previewImagePath) {
      await _mediaStorage.deleteMediaFile(previous);
    }
    return updated;
  }

  @override
  Future<InboxReference> removeAttachedImage(String id) async {
    final existing = await _require(id);
    // An image-only entry has nothing else to keep; use delete() for those.
    if (existing.kind != InboxItemKind.url || !existing.hasImage) {
      return existing;
    }
    final previous = existing.imagePath!;
    final updated = existing.copyWith(
      clearImage: true,
      previewState: InboxPreviewState.urlReceived,
    );
    await _update(updated);
    await _mediaStorage.deleteMediaFile(previous);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    final existing = await _getById(id);
    final db = await _localDatabase.database;
    await db.delete(
      _table,
      where: 'id = ? AND owner_uid = ?',
      whereArgs: [id, _ownerUid],
    );
    final path = existing?.imagePath;
    if (path != null) {
      await _mediaStorage.deleteMediaFile(path);
    }
    AppLogger.i(
      'Deleted inbox reference $id',
      component: 'SqliteReferenceInboxRepository',
    );
  }
}
