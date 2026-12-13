import 'package:shotti_app/features/inbox/data/link_preview_service.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/reference_inbox_repository.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';

/// In-memory [ReferenceInboxRepository] so widget tests never touch SQLite.
class InMemoryReferenceInboxRepository implements ReferenceInboxRepository {
  final List<InboxReference> _items = [];
  int _id = 0;

  @override
  Future<List<InboxReference>> getAll() async => _items.reversed.toList();

  @override
  Future<InboxReference> addImage(String sourcePath) async {
    final entry = InboxReference(
      id: 'm${_id++}',
      kind: InboxItemKind.image,
      platform: SharedPlatform.web,
      previewState: InboxPreviewState.imageReceived,
      createdAt: DateTime.utc(2026, 12, 13),
      imagePath: sourcePath,
    );
    _items.add(entry);
    return entry;
  }

  @override
  Future<InboxReference> addUrl(Uri url) async {
    final entry = InboxReference(
      id: 'm${_id++}',
      kind: InboxItemKind.url,
      platform: SharedUrlParser.detectPlatform(url),
      previewState: InboxPreviewState.urlReceived,
      createdAt: DateTime.utc(2026, 12, 13),
      sourceUrl: url.toString(),
    );
    _items.add(entry);
    return entry;
  }

  @override
  Future<InboxReference> attachImage(String id, String sourcePath) async {
    final index = _items.indexWhere((e) => e.id == id);
    _items[index] = _items[index].copyWith(
      imagePath: sourcePath,
      previewState: InboxPreviewState.screenshotAttached,
    );
    return _items[index];
  }

  @override
  Future<InboxReference> applyPreview(
    String id, {
    required InboxPreviewState previewState,
    String? previewImagePath,
    String? title,
  }) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (index == -1) throw StateError('Missing inbox entry $id');
    if (_items[index].previewState == InboxPreviewState.screenshotAttached) {
      return _items[index];
    }
    _items[index] = _items[index].copyWith(
      previewState: previewState,
      imagePath: previewImagePath,
      title: (title != null && title.trim().isNotEmpty) ? title.trim() : null,
    );
    return _items[index];
  }

  @override
  Future<InboxReference> removeAttachedImage(String id) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (_items[index].kind != InboxItemKind.url) return _items[index];
    _items[index] = _items[index].copyWith(
      clearImage: true,
      previewState: InboxPreviewState.urlReceived,
    );
    return _items[index];
  }

  @override
  Future<void> delete(String id) async => _items.removeWhere((e) => e.id == id);
}

/// No-op preview service for widget tests so no real HTTP requests fire.
class NoopLinkPreviewService implements LinkPreviewService {
  const NoopLinkPreviewService();

  @override
  Future<LinkPreviewResult> fetchPreview(Uri url) async {
    return const LinkPreviewResult.unavailable();
  }
}
