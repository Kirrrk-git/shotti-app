import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';

/// Curated reference showcase entry for Reference browsing and starter packs.
class DemoShowcaseItem {
  const DemoShowcaseItem({
    required this.sample,
    required this.displayCategory,
    required this.masonryAspectRatio,
  });

  final SampleReferenceItem sample;

  /// Filter category matching Explore chips ('Portrait', 'Aesthetic', 'Looks').
  final String displayCategory;

  /// Staggered height ratio (`width / height`) for masonry layout.
  final double masonryAspectRatio;
}

/// Curated starter prompt entry for Challenges.
class DemoChallengeItem {
  const DemoChallengeItem({
    required this.id,
    required this.title,
    required this.tip,
    required this.imageAsset,
  });

  final String id;
  final String title;
  final String tip;
  final String imageAsset;
}

/// Curated starter collection pack for Reference browsing.
class DemoCollectionPack {
  const DemoCollectionPack({
    required this.id,
    required this.title,
    required this.countLabel,
    required this.coverAsset,
    required this.sample,
    required this.aspectRatio,
  });

  final String id;
  final String title;
  final String countLabel;
  final String coverAsset;
  final SampleReferenceItem sample;
  final double aspectRatio;
}

/// Matched before/after starter photo pair showcasing Shotti recreations.
class DemoProfilePair {
  const DemoProfilePair({
    required this.id,
    required this.title,
    required this.ratioLabel,
    required this.referenceAsset,
    required this.recreationAsset,
    required this.sample,
  });

  final String id;
  final String title;
  final String ratioLabel;
  final String referenceAsset;
  final String recreationAsset;
  final SampleReferenceItem sample;
}

/// Curated local-asset starter inspiration data for offline browsing and prompts.
abstract final class DemoShowcaseCatalog {
  static final List<DemoShowcaseItem> exploreItems = [
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_floral_portrait',
        title: 'Rose Garden Sunlight',
        category: 'Portrait',
        description: 'Warm golden-hour outdoor portrait framed softly among garden roses.',
        assetPath: 'assets/demo_gallery/demo_floral_portrait.jpg',
        tips: 'Keep subject slightly off-center and let foreground blooms soften the edges.',
        width: 896,
        height: 1200,
      ),
      displayCategory: 'Portrait',
      masonryAspectRatio: 0.64,
    ),
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_twilight_silhouette',
        title: 'Twilight Skyline Gaze',
        category: 'Looks',
        description: 'Side-profile silhouette against a pastel pink and periwinkle dusk sky.',
        assetPath: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
        tips: 'Expose for the sky highlights so the subject silhouette stays crisp.',
        width: 896,
        height: 1200,
      ),
      displayCategory: 'Looks',
      masonryAspectRatio: 0.80,
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[1], // Coffee & Journal Flat-Lay
      displayCategory: 'Aesthetic',
      masonryAspectRatio: 0.78,
    ),
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_headphones_portrait',
        title: 'Window Light Headphones',
        category: 'Portrait',
        description:
            'Cozy indoor portrait bathed in soft diffused window light.',
        assetPath: 'assets/demo_gallery/demo_headphones_portrait.jpg',
        tips: 'Angle face 30° toward the window and keep shoulders relaxed.',
        width: 896,
        height: 1200,
      ),
      displayCategory: 'Portrait',
      masonryAspectRatio: 0.66,
    ),
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_neon_street',
        title: 'Blue-Hour Neon Alley',
        category: 'Looks',
        description: 'Symmetrical street corridor glowing with warm amber and violet signs.',
        assetPath: 'assets/demo_gallery/demo_neon_street.jpg',
        tips: 'Enable the horizon leveler and center the vanishing point on the grid.',
        width: 896,
        height: 1200,
      ),
      displayCategory: 'Looks',
      masonryAspectRatio: 0.68,
    ),
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_pastel_clouds',
        title: 'Peach & Lavender Clouds',
        category: 'Aesthetic',
        description: 'Dreamy evening cumulus clouds lit by warm golden-pink sunset tones.',
        assetPath: 'assets/demo_gallery/demo_pastel_clouds.jpg',
        tips: 'Place the cloud peak along the lower horizontal third for open sky.',
        width: 1200,
        height: 896,
      ),
      displayCategory: 'Aesthetic',
      masonryAspectRatio: 1.05,
    ),
    const DemoShowcaseItem(
      sample: SampleReferenceItem(
        id: 'demo_botanical_shadow',
        title: 'Botanical Wall Shadows',
        category: 'Aesthetic',
        description:
            'Delicate leaf and stem shadows cast across warm sunlit plaster.',
        assetPath: 'assets/demo_gallery/demo_botanical_shadow.jpg',
        tips: 'Shoot slightly perpendicular to the wall and boost contrast subtly.',
        width: 896,
        height: 1200,
      ),
      displayCategory: 'Aesthetic',
      masonryAspectRatio: 0.72,
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[2], // Urban Perspective
      displayCategory: 'Looks',
      masonryAspectRatio: 0.86,
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[0], // Golden Hour Portrait
      displayCategory: 'Portrait',
      masonryAspectRatio: 0.70,
    ),
  ];

  static const List<DemoChallengeItem> demoChallenges = [
    DemoChallengeItem(
      id: 'chal_golden_shadow',
      title: 'Golden Hour Shadow Study',
      tip: 'Line up leaf or window shadows along the upper-right third.',
      imageAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
    ),
    DemoChallengeItem(
      id: 'chal_blue_hour',
      title: 'Blue-Hour Leading Lines',
      tip: 'Turn on the 3x3 grid and horizon leveler before shooting.',
      imageAsset: 'assets/demo_gallery/demo_neon_street.jpg',
    ),
  ];

  static List<DemoCollectionPack> get demoCollections => [
    DemoCollectionPack(
      id: 'col_portraits',
      title: 'Portraits',
      countLabel: 'Starter pack',
      coverAsset: exploreItems[0].sample.assetPath,
      sample: exploreItems[0].sample,
      aspectRatio: 0.68,
    ),
    DemoCollectionPack(
      id: 'col_aesthetic',
      title: 'Aesthetic',
      countLabel: 'Starter pack',
      coverAsset: exploreItems[6].sample.assetPath,
      sample: exploreItems[6].sample,
      aspectRatio: 0.76,
    ),
    DemoCollectionPack(
      id: 'col_city',
      title: 'Street & Dusk',
      countLabel: 'Starter pack',
      coverAsset: exploreItems[4].sample.assetPath,
      sample: exploreItems[4].sample,
      aspectRatio: 0.70,
    ),
    DemoCollectionPack(
      id: 'col_flatlay',
      title: 'Tabletop',
      countLabel: 'Starter pack',
      coverAsset: exploreItems[2].sample.assetPath,
      sample: exploreItems[2].sample,
      aspectRatio: 0.85,
    ),
  ];

  static List<DemoProfilePair> get demoProfilePairs => [
    DemoProfilePair(
      id: 'pair_cafe_flatlay',
      title: 'Café Table',
      ratioLabel: '4:5',
      referenceAsset: 'assets/sample_references/sample_flatlay_coffee.jpg',
      recreationAsset: 'assets/recreation_pairs/recreated_flatlay_coffee.jpg',
      sample: SampleReferenceService.samples[1],
    ),
    DemoProfilePair(
      id: 'pair_sunset_alley',
      title: 'Alley Warmth',
      ratioLabel: '4:5',
      referenceAsset: 'assets/sample_references/sample_portrait.jpg',
      recreationAsset: 'assets/recreation_pairs/recreated_portrait.jpg',
      sample: SampleReferenceService.samples[0],
    ),
    DemoProfilePair(
      id: 'pair_sunlit_florals',
      title: 'Sunlit Florals',
      ratioLabel: '4:5',
      referenceAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      recreationAsset: 'assets/recreation_pairs/recreated_floral_portrait.jpg',
      sample: exploreItems[0].sample,
    ),
    DemoProfilePair(
      id: 'pair_atrium_walk',
      title: 'Atrium Walk',
      ratioLabel: '3:4',
      referenceAsset: 'assets/sample_references/sample_architecture.jpg',
      recreationAsset: 'assets/recreation_pairs/recreated_architecture.jpg',
      sample: SampleReferenceService.samples[2],
    ),
  ];
}
