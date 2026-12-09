import 'package:flutter/material.dart';

/// "Heartbeat" palette for Shotti — warm, affectionate, lively, and photo-neutral.
///
/// Colour psychology rationale:
/// - Coral-Berry / Watermelon Rose (#C92450 / #FF4D79): Affection, closeness, and
///   shared emotional memories across couples, friends, and recreation moments.
/// - Golden Marigold (#FFB046): Warm golden-hour joy, playful energy, and streaks.
/// - Mint Teal (#0F7A6F / #35D6C0): Calm steadiness, horizon lock, and verified clean saves.
/// - Sunlit Milk Cream (#FFFBF7 / #FFFFFF): Warm, inviting gallery backdrop that keeps
///   photographs and skin tones crisp without cool or muddy color casts.
/// - Neutral Carbon Charcoal (#0E0E11): Colour-neutral dark camera viewfinder
///   preserving contrast around white controls and live framing guides.
abstract final class AppColors {
  // --- Light Studio Surfaces ---

  /// Main sunlit milk-cream editorial canvas (#FFFBF7).
  static const Color background = Color(0xFFFFFBF7);

  /// Primary elevated ivory paper card and sheet surface (#FFFFFF).
  static const Color surface = Color(0xFFFFFFFF);

  /// Secondary warm peach-cream surface for chips and inset containers (#FBF0EA).
  static const Color surfaceSoft = Color(0xFFFBF0EA);

  /// Soft rose-blush tint for active selections and highlighted callouts (#FFEAF0).
  static const Color primaryTint = Color(0xFFFFEAF0);

  /// Subtle teal tint for verified / ready status pills (#E5F5F2).
  static const Color successTint = Color(0xFFE5F5F2);

  /// Subtle golden-marigold tint for warm tips and streak indicators (#FFF1DC).
  static const Color warningTint = Color(0xFFFFF1DC);

  /// Soft rose tint for affection, bonding, and friend highlights (#FFEAF0).
  static const Color roseTint = Color(0xFFFFEAF0);

  /// Hairline warm rose-sand boundary (#EFE0DA).
  static const Color divider = Color(0xFFEFE0DA);

  /// Warm studio paper ground (#FAF6F0) for secondary nested shelves.
  static const Color studioPaper = Color(0xFFFAF6F0);

  /// Crisp editorial hairline border (#E9DDD6).
  static const Color studioBorder = Color(0xFFE9DDD6);

  /// Exact warm studio cream backdrop tones sampled from `assets/media/shotti_splash.mp4`.
  static const Color splashVideoBg = Color(0xFFEEECE2);
  static const Color splashVideoBgTop = Color(0xFFEEE8DF);
  static const Color splashVideoBgMid = Color(0xFFEFECDF);
  static const Color splashVideoBgBottom = Color(0xFFF6F2EA);

  // --- Ink & Text Roles (WCAG AA Verified against #FFFBF7 & #FFFFFF) ---

  /// High-emphasis espresso-plum ink (#23181C — 16.73:1 on #FFFBF7).
  static const Color textPrimary = Color(0xFF23181C);

  /// Medium-emphasis warm cocoa ink (#615157 — 7.22:1 on #FFFBF7).
  static const Color textSecondary = Color(0xFF615157);

  /// Muted warm taupe ink (#736268 — 5.55:1 on #FFFBF7).
  static const Color textMuted = Color(0xFF736268);

  // --- Lively Brand & Bonding Accents ---

  /// Primary Affection Coral-Berry (#C92450 — 5.45:1 white text, 5.29:1 on #FFFBF7, 4.75:1 on #FFEAF0).
  static const Color primary = Color(0xFFC92450);

  /// Deep Berry pressed / 3D tactile button lip (#A3193F — 7.59:1 white text).
  static const Color primaryPressed = Color(0xFFA3193F);

  /// Lively Watermelon Rose for gradients, active rings, and non-text highlights (#FF4D79).
  static const Color primaryVibrant = Color(0xFFFF4D79);

  /// Text-safe Affection Rose (#C92450 — 5.29:1 on #FFFBF7).
  static const Color rose = Color(0xFFC92450);

  /// Vibrant Rose for non-text icons, rings, and dark-surface highlights (#FF4D79).
  static const Color coralVibrant = Color(0xFFFF4D79);

  /// Calm Studio Teal for success, verified saves, and level confirmation (#0F7A6F — 5.06:1 on #FFFBF7).
  static const Color success = Color(0xFF0F7A6F);

  /// Bright Seafoam Teal for dark camera HUD indicators (#35D6C0).
  static const Color studioMint = Color(0xFF35D6C0);

  /// Warm Honey-Amber for warning/nudge text on light surfaces (#8C4D00 — 5.94:1 on #FFF1DC).
  static const Color warning = Color(0xFF8C4D00);

  /// Golden Marigold for dark HUD accents, streaks, and playful sparks (#FFB046).
  static const Color sunbeam = Color(0xFFFFB046);

  /// Soft Pastel Rose Blush for mascot cheeks & shutter accents (#FFA8C8).
  static const Color blush = Color(0xFFFFA8C8);

  /// Accessible Crimson Error (#BA2D25 — 5.70:1 on #FFFBF7).
  static const Color error = Color(0xFFBA2D25);

  /// Bright Coral-Red Error for dark camera surfaces (#F26C63).
  static const Color errorOnDark = Color(0xFFF26C63);

  // --- Mascot Clay & Blush Tokens ---

  /// Core coral-magenta clay body tone (#E81856).
  static const Color mascotBody = Color(0xFFE81856);

  /// Top clay highlight tone (#FB396D).
  static const Color mascotHighlight = Color(0xFFFB396D);

  /// Soft lower clay shadow tone (#C20F47).
  static const Color mascotShadow = Color(0xFFC20F47);

  /// Pale blush faceplate tone (#FFF3F8).
  static const Color mascotFaceplate = Color(0xFFFFF3F8);

  /// Soft pastel pink shutter keycap (#FFB6D4).
  static const Color mascotShutter = Color(0xFFFFB6D4);

  /// Soft blush wash for mascot badges and avatar rings (#FFF3F8).
  static const Color blushWash = Color(0xFFFFF3F8);

  /// Pale rose border and soft ambient halo (#FFD1E2).
  static const Color blushBorder = Color(0xFFFFD1E2);

  /// Mid rose-coral shading accent (#FF8BB4).
  static const Color coralSoft = Color(0xFFFF8BB4);

  /// Alias tokens preserved for existing camera controls.
  static const Color lavender50 = blushWash;
  static const Color lavender200 = blushBorder;
  static const Color lavender400 = coralSoft;

  /// Warm sand/linen pill fill used in explore/home utility chips (#F3ECE6).
  static const Color surfaceWarm = Color(0xFFF3ECE6);

  /// Warm sand shadow lip under onboarding cards (#E6D4CC).
  static const Color warmLip = Color(0xFFE6D4CC);

  /// High-contrast plum body/search ink over warm fills (#5E5256).
  static const Color inkMutedStrong = Color(0xFF5E5256);

  /// Accessible navigation label & subtle chrome ink (#6B5D62, >5.2:1 on paper).
  static const Color navInactive = Color(0xFF6B5D62);

  /// Accessible warm amber accent for streaks on light surfaces (#9E5800).
  static const Color streakAmber = Color(0xFF9E5800);

  /// Accessible emerald indicator for online status (#15803D).
  static const Color onlineIndicator = Color(0xFF15803D);

  /// Ambient glow color behind Shotti mascot (#FF6B9A).
  static const Color mascotGlow = Color(0xFFFF6B9A);

  /// Deep plum-maroon ink used for Shotti's eyes and smile (#3B0B24).
  static const Color mascotInk = Color(0xFF3B0B24);

  // --- #3 Coral-Clay Design Tokens ---

  /// Warm pastel blush backdrop for coral-clay cards and icons (#FFE0F1).
  static const Color clayBlushBg = Color(0xFFFFE0F1);

  /// Soft specular rim highlight on top edges of coral-clay surfaces (#FFEEF7).
  static const Color claySpecular = Color(0xFFFFEEF7);

  /// Bright upper coral-clay surface highlight (#FA3C86).
  static const Color clayHighlight = Color(0xFFFA3C86);

  /// Primary coral-clay body fill (#F82F7C).
  static const Color clayBody = Color(0xFFF82F7C);

  /// Lower coral-clay body shading (#F42775).
  static const Color clayShadow = Color(0xFFF42775);

  /// Tactile 3D coral-clay bottom lip / pressed edge (#E11162).
  static const Color clayLip = Color(0xFFE11162);

  /// Deep berry ink for high-contrast text and icons on blush clay surfaces (#700934).
  static const Color clayBerryInk = Color(0xFF700934);

  /// Translucent warm berry ambient drop shadow (12% opacity #700934).
  static const Color clayWarmShadow = Color(0x1E700934);

  // --- Neutral Carbon Charcoal Camera Route Surfaces ---

  /// Color-neutral dark canvas for live camera and photo review (#0E0E11).
  static const Color cameraBackground = Color(0xFF0E0E11);

  /// Dark camera card/sheet surface (#18171B).
  static const Color cameraSurface = Color(0xFF18171B);

  /// Elevated camera control surface (#242228).
  static const Color cameraSurfaceElevated = Color(0xFF242228);

  /// Matte camera footer / mode backdrop (#222226).
  static const Color cameraBackdropDark = Color(0xFF222226);

  /// Semi-transparent smoke-grey circular viewfinder button fill (#7828282C).
  static const Color cameraControlSurface = Color(0x7828282C);

  /// Semi-transparent dark pill scrim for drag-remove & camera HUD chips.
  static const Color cameraPillOverlay = Color(0x94222226);

  /// Subtle dark boundary for camera sheets (#343038).
  static const Color cameraDivider = Color(0xFF343038);

  /// Translucent charcoal scrim for HUD pills over live preview.
  static const Color cameraSurfaceOverlay = Color(0xB80E0E11);

  /// Crisp off-white ghost silhouette ink for camera outlines (#FFF9F4).
  static const Color ghostInk = Color(0xFFFFF9F4);

  // --- Compatibility Aliases (Mapped cleanly to the Heartbeat palette) ---

  static const Color midnight = textPrimary;
  static const Color ghost = ghostInk;
  static const Color wisp = primary;
  static const Color candle = sunbeam;
  static const Color mint = studioMint;
  static const Color accentCoral = coralVibrant;
  static const Color surfaceDark = cameraSurface;
  static const Color surfaceDarkSoft = cameraSurfaceElevated;
}
