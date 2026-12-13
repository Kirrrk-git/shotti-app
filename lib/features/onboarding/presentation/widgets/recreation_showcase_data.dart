/// Layout-matched Reference and Recreated photo pairs bundled under `assets/`.
class MatchedPhotoPair {
  const MatchedPhotoPair({
    required this.id,
    required this.label,
    required this.referenceAsset,
    required this.recreatedAsset,
    required this.caption,
  });

  final String id;
  final String label;
  final String referenceAsset;
  final String recreatedAsset;
  final String caption;
}

abstract final class OnboardingShowcaseData {
  static const List<MatchedPhotoPair> pairs = [
    MatchedPhotoPair(
      id: 'portrait',
      label: 'Portraits',
      referenceAsset: 'assets/sample_references/sample_portrait.jpg',
      recreatedAsset: 'assets/recreation_pairs/recreated_portrait.jpg',
      caption: 'Natural window light and side profile alignment',
    ),
    MatchedPhotoPair(
      id: 'flatlay',
      label: 'Flat-Lays',
      referenceAsset: 'assets/sample_references/sample_flatlay_coffee.jpg',
      recreatedAsset: 'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
      caption: 'Tabletop angle and object spacing match',
    ),
    MatchedPhotoPair(
      id: 'architecture',
      label: 'Street',
      referenceAsset: 'assets/sample_references/sample_architecture.jpg',
      recreatedAsset: 'assets/recreation_pairs/recreated_architecture.jpg',
      caption: 'Horizon lines and vanishing point balance',
    ),
    MatchedPhotoPair(
      id: 'challenge',
      label: 'Outdoor Garden',
      referenceAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      recreatedAsset: 'assets/recreation_pairs/recreated_floral_portrait.jpg',
      caption: 'Full-body pose and outdoor scene match',
    ),
  ];
}
