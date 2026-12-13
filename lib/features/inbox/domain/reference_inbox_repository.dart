import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

/// Local-first store for references received via the OS share sheet.
abstract class ReferenceInboxRepository {
  /// Newest first.
  Future<List<InboxReference>> getAll();

  /// Copies [sourcePath] into app-owned storage and records an image entry.
  Future<InboxReference> addImage(String sourcePath);

  /// Records a URL bookmark. Never downloads remote media.
  Future<InboxReference> addUrl(Uri url);

  /// Attaches (or replaces) a local photo/screenshot on an entry.
  Future<InboxReference> attachImage(String id, String sourcePath);

  /// Updates an entry's preview state, optional cached preview image, and
  /// optional title without overriding user-attached screenshots.
  Future<InboxReference> applyPreview(
    String id, {
    required InboxPreviewState previewState,
    String? previewImagePath,
    String? title,
  });

  /// Deletes only the attached local image; keeps the `sourceUrl` bookmark.
  Future<InboxReference> removeAttachedImage(String id);

  /// Deletes the entry and any app-owned image it owns.
  Future<void> delete(String id);
}
