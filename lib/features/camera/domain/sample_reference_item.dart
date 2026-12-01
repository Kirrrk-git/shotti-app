/// Model representing a pre-bundled sample reference photograph.
class SampleReferenceItem {
  const SampleReferenceItem({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.assetPath,
    required this.tips,
    this.width = 896,
    this.height = 1200,
  });

  /// Unique identifier for the sample.
  final String id;

  /// User-facing title.
  final String title;

  /// Category tag (e.g. Portrait, Flat Lay, Architecture).
  final String category;

  /// Brief description explaining the composition intent.
  final String description;

  /// Path within Flutter bundled assets.
  final String assetPath;

  /// Helpful composition tip for matching alignment.
  final String tips;

  /// Image width in pixels.
  final int width;

  /// Image height in pixels.
  final int height;
}
