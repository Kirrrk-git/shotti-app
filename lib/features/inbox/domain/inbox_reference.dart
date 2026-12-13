import 'package:flutter/foundation.dart';

/// What the user shared into Shotti.
enum InboxItemKind { image, url }

/// Source platform detected locally from a shared URL (no network lookup).
enum SharedPlatform {
  tiktok('TikTok'),
  instagram('Instagram'),
  facebook('Facebook'),
  web('Web');

  const SharedPlatform(this.label);
  final String label;
}

/// Explicit lifecycle states for a Reference Inbox entry.
enum InboxPreviewState {
  imageReceived('Image received'),
  urlReceived('URL received'),
  previewAvailable('Preview available'),
  previewUnavailable('Preview unavailable'),
  screenshotAttached('Screenshot attached'),
  postUnavailable('Post unavailable');

  const InboxPreviewState(this.label);
  final String label;

  static InboxPreviewState fromName(String? name) {
    return InboxPreviewState.values.firstWhere(
      (state) => state.name == name,
      orElse: () => InboxPreviewState.urlReceived,
    );
  }
}

/// A reference received from another app, stored privately on this device.
///
/// A `url` entry is only a bookmark (`sourceUrl`); it becomes shootable once
/// the user attaches a photo or screenshot ([hasImage]).
@immutable
class InboxReference {
  const InboxReference({
    required this.id,
    required this.kind,
    required this.platform,
    required this.previewState,
    required this.createdAt,
    this.sourceUrl,
    this.imagePath,
    this.title,
  });

  final String id;
  final InboxItemKind kind;
  final SharedPlatform platform;
  final InboxPreviewState previewState;
  final DateTime createdAt;
  final String? sourceUrl;
  final String? imagePath;
  final String? title;

  bool get hasImage => imagePath != null && imagePath!.isNotEmpty;

  /// Only entries with a local image can be loaded as a camera reference.
  bool get isShootable => hasImage;

  String get displayTitle {
    final explicit = title?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return kind == InboxItemKind.image
        ? 'Shared photo'
        : '${platform.label} link';
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'kind': kind.name,
    'platform': platform.name,
    'source_url': sourceUrl,
    'image_path': imagePath,
    'preview_state': previewState.name,
    'title': title,
    'created_at': createdAt.toIso8601String(),
  };

  factory InboxReference.fromMap(Map<String, Object?> map) {
    return InboxReference(
      id: map['id']! as String,
      kind: InboxItemKind.values.firstWhere(
        (value) => value.name == map['kind'],
        orElse: () => InboxItemKind.url,
      ),
      platform: SharedPlatform.values.firstWhere(
        (value) => value.name == map['platform'],
        orElse: () => SharedPlatform.web,
      ),
      previewState: InboxPreviewState.fromName(map['preview_state'] as String?),
      createdAt: DateTime.parse(map['created_at']! as String),
      sourceUrl: map['source_url'] as String?,
      imagePath: map['image_path'] as String?,
      title: map['title'] as String?,
    );
  }

  InboxReference copyWith({
    InboxPreviewState? previewState,
    String? imagePath,
    bool clearImage = false,
    String? title,
  }) {
    return InboxReference(
      id: id,
      kind: kind,
      platform: platform,
      previewState: previewState ?? this.previewState,
      createdAt: createdAt,
      sourceUrl: sourceUrl,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      title: title ?? this.title,
    );
  }
}

/// Raw content delivered by the OS share sheet before it is stored.
@immutable
class SharedPayload {
  const SharedPayload({this.imagePaths = const [], this.text});

  final List<String> imagePaths;
  final String? text;

  bool get isEmpty =>
      imagePaths.isEmpty && (text == null || text!.trim().isEmpty);

  factory SharedPayload.fromMap(Map<Object?, Object?> map) {
    final rawPaths = map['imagePaths'];
    return SharedPayload(
      imagePaths: rawPaths is List
          ? rawPaths.whereType<String>().toList(growable: false)
          : const [],
      text: map['text'] as String?,
    );
  }
}
