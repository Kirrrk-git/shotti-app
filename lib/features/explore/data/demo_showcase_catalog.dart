import 'package:shotti_app/features/camera/data/sample_reference_service.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';

/// Rich showcase entry for Explore, Home, and Profile demo galleries.
class DemoShowcaseItem {
  const DemoShowcaseItem({
    required this.sample,
    required this.displayCategory,
    required this.likeCount,
    required this.masonryAspectRatio,
    this.popularBadgeText,
  });

  final SampleReferenceItem sample;

  /// Filter category matching Explore chips ('Portrait', 'Aesthetic', 'Looks').
  final String displayCategory;

  /// Base heart count displayed in the Pinterest-style pill.
  final int likeCount;

  /// Staggered height ratio (`width / height`) for authentic Pinterest layout.
  final double masonryAspectRatio;

  /// Optional count badge for Home's "Explore Popular" strip.
  final String? popularBadgeText;

  String get formattedLikes {
    if (likeCount >= 1000) {
      return '${(likeCount / 1000).toStringAsFixed(1)}K';
    }
    return '$likeCount';
  }
}

/// Demo friend profile for the Stories strip, Active list, and Suggestions.
class DemoFriendProfile {
  const DemoFriendProfile({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarAsset,
    required this.isOnline,
    required this.statusText,
    required this.mutualShots,
  });

  final String id;
  final String name;
  final String handle;
  final String avatarAsset;
  final bool isOnline;
  final String statusText;
  final int mutualShots;
}

/// Demo friend feed post with local asset paths for rich offline showcase.
class DemoFriendPost {
  const DemoFriendPost({
    required this.id,
    required this.authorName,
    required this.authorAvatarAsset,
    required this.timeAgo,
    required this.caption,
    required this.recreationAsset,
    required this.referenceAsset,
    required this.initialLikes,
    required this.initialComments,
    this.initialShares = 0,
    this.initialSends = 0,
    this.initialBookmarks = 0,
  });

  final String id;
  final String authorName;
  final String authorAvatarAsset;
  final String timeAgo;
  final String caption;
  final String recreationAsset;
  final String referenceAsset;
  final int initialLikes;
  final List<({String author, String text})> initialComments;
  final int initialShares;
  final int initialSends;
  final int initialBookmarks;
}

/// Demo weekly challenge entry for the Friends -> Active view.
class DemoChallengeItem {
  const DemoChallengeItem({
    required this.id,
    required this.title,
    required this.creatorName,
    required this.creatorAvatarAsset,
    required this.tip,
    required this.imageAsset,
    required this.participantsCount,
  });

  final String id;
  final String title;
  final String creatorName;
  final String creatorAvatarAsset;
  final String tip;
  final String imageAsset;
  final int participantsCount;
}

/// Demo collection pack for Profile -> Collections.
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

/// Matched before/after photo pair showcasing Shotti recreations.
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

/// Curated local-asset showcase data powering Home, Explore, Friends, and Profile
/// for rich demo presentation without requiring live backend connectivity.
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
      likeCount: 12400,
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
      likeCount: 8700,
      masonryAspectRatio: 0.80,
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[1], // Coffee & Journal Flat-Lay
      displayCategory: 'Aesthetic',
      likeCount: 21100,
      masonryAspectRatio: 0.78,
      popularBadgeText: '189K',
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
      likeCount: 15300,
      masonryAspectRatio: 0.66,
      popularBadgeText: '142K',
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
      likeCount: 19200,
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
      likeCount: 9400,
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
      likeCount: 14500,
      masonryAspectRatio: 0.72,
      popularBadgeText: '189K',
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[2], // Urban Perspective
      displayCategory: 'Looks',
      likeCount: 11200,
      masonryAspectRatio: 0.86,
      popularBadgeText: '246K',
    ),
    DemoShowcaseItem(
      sample: SampleReferenceService.samples[0], // Golden Hour Portrait
      displayCategory: 'Portrait',
      likeCount: 16800,
      masonryAspectRatio: 0.70,
    ),
  ];

  /// Ordered items for Home's "Explore Popular" horizontal strip.
  static List<DemoShowcaseItem> get popularHomeItems => [
    exploreItems[7], // Urban Perspective (246K)
    exploreItems[6], // Botanical Wall Shadows (189K)
    exploreItems[3], // Window Light Headphones (142K)
    exploreItems[0], // Rose Garden Sunlight (12.4K)
    exploreItems[2], // Coffee & Journal Flat-Lay (21.1K)
  ];

  static const List<DemoFriendProfile> demoFriends = [
    DemoFriendProfile(
      id: 'friend_mika',
      name: 'Mika',
      handle: '@mika.frames',
      avatarAsset: 'assets/demo_gallery/demo_headphones_portrait.jpg',
      isOnline: true,
      statusText: 'Shooting twilight clouds • 2h ago',
      mutualShots: 18,
    ),
    DemoFriendProfile(
      id: 'friend_kenji',
      name: 'Kenji',
      handle: '@kenji.raw',
      avatarAsset: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
      isOnline: true,
      statusText: 'Active in Blue-Hour Alley • Now',
      mutualShots: 12,
    ),
    DemoFriendProfile(
      id: 'friend_aira',
      name: 'Aira',
      handle: '@aira.light',
      avatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      isOnline: true,
      statusText: 'Saved Rose Garden Sunlight • 1h ago',
      mutualShots: 24,
    ),
    DemoFriendProfile(
      id: 'friend_drew',
      name: 'Drew',
      handle: '@drew.optics',
      avatarAsset: 'assets/sample_references/sample_portrait.jpg',
      isOnline: false,
      statusText: 'Completed 5-day streak • Yesterday',
      mutualShots: 9,
    ),
    DemoFriendProfile(
      id: 'friend_sora',
      name: 'Sora',
      handle: '@sora.film',
      avatarAsset: 'assets/demo_gallery/demo_neon_street.jpg',
      isOnline: true,
      statusText: 'Testing Outline guide • 35m ago',
      mutualShots: 15,
    ),
  ];

  static const List<DemoFriendProfile> demoSuggestions = [
    DemoFriendProfile(
      id: 'sug_hana',
      name: 'Hana Sato',
      handle: '@hana.softlight',
      avatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      isOnline: true,
      statusText: 'Loves golden-hour portraits & soft shadows',
      mutualShots: 4,
    ),
    DemoFriendProfile(
      id: 'sug_leo',
      name: 'Leo Rivera',
      handle: '@leo.vanishing',
      avatarAsset: 'assets/demo_gallery/demo_neon_street.jpg',
      isOnline: false,
      statusText: 'Street geometry & dusk reflections',
      mutualShots: 3,
    ),
    DemoFriendProfile(
      id: 'sug_chloe',
      name: 'Chloe Tan',
      handle: '@chloe.flatlay',
      avatarAsset: 'assets/sample_references/sample_flatlay_coffee.jpg',
      isOnline: true,
      statusText: 'Morning table-top & minimal still life',
      mutualShots: 6,
    ),
  ];

  static const List<DemoFriendPost> demoPosts = [
    DemoFriendPost(
      id: 'demo_post_mika',
      authorName: 'Mika',
      authorAvatarAsset: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
      timeAgo: '2h ago',
      caption: 'Caught the dusk ridge glow using the 35% ghost overlay!',
      recreationAsset: 'assets/demo_gallery/demo_pastel_clouds.jpg',
      referenceAsset: 'assets/sample_references/sample_architecture.jpg',
      initialLikes: 148,
      initialShares: 12,
      initialSends: 7,
      initialBookmarks: 23,
      initialComments: [
        (
          author: 'Aira',
          text: 'The pastel gradient at the horizon looks spot on!',
        ),
        (
          author: 'Kenji',
          text: 'Did you use the leveler for that skyline tilt?',
        ),
      ],
    ),
    DemoFriendPost(
      id: 'demo_post_kenji',
      authorName: 'Kenji',
      authorAvatarAsset: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
      timeAgo: '5h ago',
      caption: 'Blue-hour reflections matched to the street vanishing lines.',
      recreationAsset: 'assets/demo_gallery/demo_neon_street.jpg',
      referenceAsset: 'assets/sample_references/sample_architecture.jpg',
      initialLikes: 214,
      initialShares: 18,
      initialSends: 11,
      initialBookmarks: 34,
      initialComments: [
        (author: 'Drew', text: 'Crisp symmetry down the middle!'),
      ],
    ),
    DemoFriendPost(
      id: 'demo_post_aira',
      authorName: 'Aira',
      authorAvatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      timeAgo: '1d ago',
      caption: '4 PM window shadows hitting the plaster wall just right.',
      recreationAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
      referenceAsset: 'assets/sample_references/sample_flatlay_coffee.jpg',
      initialLikes: 309,
      initialShares: 27,
      initialSends: 15,
      initialBookmarks: 49,
      initialComments: [
        (author: 'Mika', text: 'Love how gentle the warm tones turned out.'),
      ],
    ),
  ];

  static const List<DemoChallengeItem> demoChallenges = [
    DemoChallengeItem(
      id: 'chal_golden_shadow',
      title: 'Golden Hour Shadow Study',
      creatorName: 'Aira',
      creatorAvatarAsset: 'assets/demo_gallery/demo_floral_portrait.jpg',
      tip: 'Line up leaf or window shadows along the upper-right third.',
      imageAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
      participantsCount: 14,
    ),
    DemoChallengeItem(
      id: 'chal_blue_hour',
      title: 'Blue-Hour Leading Lines',
      creatorName: 'Kenji',
      creatorAvatarAsset: 'assets/demo_gallery/demo_twilight_silhouette.jpg',
      tip: 'Turn on the 3x3 grid and horizon leveler before shooting.',
      imageAsset: 'assets/demo_gallery/demo_neon_street.jpg',
      participantsCount: 9,
    ),
  ];

  /// Demo creations displayed in Profile -> Creations alongside real local pairs.
  static List<DemoShowcaseItem> get demoProfileCreations => [
    exploreItems[7], // Urban street sky
    exploreItems[4], // Neon street
    exploreItems[6], // Botanical shadow
    exploreItems[5], // Pastel clouds
    exploreItems[1], // Twilight silhouette
    exploreItems[2], // Coffee flat-lay
  ];

  /// Demo saved references displayed when user hasn't customized or alongside saved.
  static List<DemoShowcaseItem> get demoProfileSaved => [
    exploreItems[0], // Rose garden portrait
    exploreItems[3], // Headphones portrait
    exploreItems[6], // Botanical shadow
    exploreItems[5], // Pastel clouds
    exploreItems[2], // Coffee flat-lay
  ];

  static List<DemoCollectionPack> get demoCollections => [
    DemoCollectionPack(
      id: 'col_portraits',
      title: 'Portraits',
      countLabel: '12 shots',
      coverAsset: exploreItems[0].sample.assetPath,
      sample: exploreItems[0].sample,
      aspectRatio: 0.68,
    ),
    DemoCollectionPack(
      id: 'col_aesthetic',
      title: 'Aesthetic',
      countLabel: '9 shots',
      coverAsset: exploreItems[6].sample.assetPath,
      sample: exploreItems[6].sample,
      aspectRatio: 0.76,
    ),
    DemoCollectionPack(
      id: 'col_city',
      title: 'Street & Dusk',
      countLabel: '7 shots',
      coverAsset: exploreItems[4].sample.assetPath,
      sample: exploreItems[4].sample,
      aspectRatio: 0.70,
    ),
    DemoCollectionPack(
      id: 'col_flatlay',
      title: 'Tabletop',
      countLabel: '5 shots',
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
