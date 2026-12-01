/// Domain model representing a saved inspiration reference and recreation pair.
class RecreationPair {
  const RecreationPair({
    required this.id,
    required this.referenceId,
    required this.referenceImagePath,
    required this.recreationImagePath,
    required this.createdAt,
    this.referenceTitle,
    this.overlayOpacity = 0.5,
    this.overlayScale = 1.0,
    this.overlayDx = 0.0,
    this.overlayDy = 0.0,
    this.isFlippedHorizontally = false,
    this.notes,
    this.cloudRecreationUrl,
    this.cloudReferenceUrl,
  });

  final String id;
  final String referenceId;
  final String referenceImagePath;
  final String recreationImagePath;
  final DateTime createdAt;
  final String? referenceTitle;
  final double overlayOpacity;
  final double overlayScale;
  final double overlayDx;
  final double overlayDy;
  final bool isFlippedHorizontally;
  final String? notes;
  final String? cloudRecreationUrl;
  final String? cloudReferenceUrl;

  bool get isCloudBackedUp =>
      cloudRecreationUrl != null && cloudRecreationUrl!.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reference_id': referenceId,
      'reference_image_path': referenceImagePath,
      'recreation_image_path': recreationImagePath,
      'created_at': createdAt.toIso8601String(),
      'reference_title': referenceTitle,
      'overlay_opacity': overlayOpacity,
      'overlay_scale': overlayScale,
      'overlay_dx': overlayDx,
      'overlay_dy': overlayDy,
      'is_flipped_horizontally': isFlippedHorizontally ? 1 : 0,
      'notes': notes,
      'cloud_recreation_url': cloudRecreationUrl,
      'cloud_reference_url': cloudReferenceUrl,
    };
  }

  factory RecreationPair.fromMap(Map<String, dynamic> map) {
    return RecreationPair(
      id: map['id'] as String,
      referenceId: map['reference_id'] as String,
      referenceImagePath: map['reference_image_path'] as String,
      recreationImagePath: map['recreation_image_path'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      referenceTitle: map['reference_title'] as String?,
      overlayOpacity: (map['overlay_opacity'] as num?)?.toDouble() ?? 0.5,
      overlayScale: (map['overlay_scale'] as num?)?.toDouble() ?? 1.0,
      overlayDx: (map['overlay_dx'] as num?)?.toDouble() ?? 0.0,
      overlayDy: (map['overlay_dy'] as num?)?.toDouble() ?? 0.0,
      isFlippedHorizontally: (map['is_flipped_horizontally'] as int?) == 1,
      notes: map['notes'] as String?,
      cloudRecreationUrl: map['cloud_recreation_url'] as String?,
      cloudReferenceUrl: map['cloud_reference_url'] as String?,
    );
  }

  RecreationPair copyWith({
    String? id,
    String? referenceId,
    String? referenceImagePath,
    String? recreationImagePath,
    DateTime? createdAt,
    String? referenceTitle,
    double? overlayOpacity,
    double? overlayScale,
    double? overlayDx,
    double? overlayDy,
    bool? isFlippedHorizontally,
    String? notes,
    String? cloudRecreationUrl,
    String? cloudReferenceUrl,
  }) {
    return RecreationPair(
      id: id ?? this.id,
      referenceId: referenceId ?? this.referenceId,
      referenceImagePath: referenceImagePath ?? this.referenceImagePath,
      recreationImagePath: recreationImagePath ?? this.recreationImagePath,
      createdAt: createdAt ?? this.createdAt,
      referenceTitle: referenceTitle ?? this.referenceTitle,
      overlayOpacity: overlayOpacity ?? this.overlayOpacity,
      overlayScale: overlayScale ?? this.overlayScale,
      overlayDx: overlayDx ?? this.overlayDx,
      overlayDy: overlayDy ?? this.overlayDy,
      isFlippedHorizontally:
          isFlippedHorizontally ?? this.isFlippedHorizontally,
      notes: notes ?? this.notes,
      cloudRecreationUrl: cloudRecreationUrl ?? this.cloudRecreationUrl,
      cloudReferenceUrl: cloudReferenceUrl ?? this.cloudReferenceUrl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecreationPair &&
        other.id == id &&
        other.referenceId == referenceId &&
        other.referenceImagePath == referenceImagePath &&
        other.recreationImagePath == recreationImagePath &&
        other.createdAt == createdAt &&
        other.referenceTitle == referenceTitle &&
        other.overlayOpacity == overlayOpacity &&
        other.overlayScale == overlayScale &&
        other.overlayDx == overlayDx &&
        other.overlayDy == overlayDy &&
        other.isFlippedHorizontally == isFlippedHorizontally &&
        other.notes == notes &&
        other.cloudRecreationUrl == cloudRecreationUrl &&
        other.cloudReferenceUrl == cloudReferenceUrl;
  }

  @override
  int get hashCode => Object.hash(
    id,
    referenceId,
    referenceImagePath,
    recreationImagePath,
    createdAt,
    referenceTitle,
    overlayOpacity,
    overlayScale,
    overlayDx,
    overlayDy,
    isFlippedHorizontally,
    notes,
    cloudRecreationUrl,
    cloudReferenceUrl,
  );
}
