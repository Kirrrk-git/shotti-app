import 'package:flutter/foundation.dart';

/// Immutable domain model representing a selected inspiration reference image.
@immutable
class ReferenceImage {
  const ReferenceImage({
    required this.id,
    this.filePath = '',
    this.assetPath,
    required this.width,
    required this.height,
    required this.importedAt,
    this.title,
  });

  /// Unique reference identifier.
  final String id;

  /// Local file system path to the reference image (if stored on disk).
  final String filePath;

  /// Bundled asset path (if this is a pre-bundled sample reference).
  final String? assetPath;

  /// Image pixel width for calculating aspect ratio.
  final int width;

  /// Image pixel height for calculating aspect ratio.
  final int height;

  /// Timestamp when the image was chosen as a reference.
  final DateTime importedAt;

  /// Optional descriptive title or tag.
  final String? title;

  /// Returns true if this reference is loaded directly from bundled assets.
  bool get isAsset => assetPath != null && assetPath!.isNotEmpty;

  /// Image aspect ratio (width / height).
  double get aspectRatio => height > 0 ? width / height : 1.0;

  ReferenceImage copyWith({
    String? id,
    String? filePath,
    String? assetPath,
    int? width,
    int? height,
    DateTime? importedAt,
    String? title,
  }) {
    return ReferenceImage(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      assetPath: assetPath ?? this.assetPath,
      width: width ?? this.width,
      height: height ?? this.height,
      importedAt: importedAt ?? this.importedAt,
      title: title ?? this.title,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceImage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          filePath == other.filePath &&
          assetPath == other.assetPath &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(id, filePath, assetPath, width, height);
}
