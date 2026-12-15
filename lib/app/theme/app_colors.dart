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

  /// Main neutral alabaster canvas (#F4F4F6) unified across all pages.
  static const Color background = Color(0xFFF4F4F6);

  /// Primary elevated ivory paper card and sheet surface (#FFFFFF).
  static const Color surface = Color(0xFFFFFFFF);

  /// Secondary soft blush surface for chips and inset containers (#FFF0F7).
  static const Color surfaceSoft = Color(0xFFFFF0F7);

  /// Soft rose-blush tint for active selections and highlighted callouts (#FFE0F1).
  static const Color primaryTint = Color(0xFFFFE0F1);

  /// Subtle teal tint for verified / ready status pills (#E5F5F2).
  static const Color successTint = Color(0xFFE5F5F2);

  /// Subtle golden-marigold tint for warm tips and streak indicators (#FFF1DC).
  static const Color warningTint = Color(0xFFFFF1DC);

  /// Soft rose tint for affection, bonding, and studio highlights (#FFF0F7).
  static const Color roseTint = Color(0xFFFFF0F7);

  /// Top icon-matched soft pink blush wash for StudioBackdrop & Onboarding (#FFE0F1).
  static const Color pastelWashTop = Color(0xFFFFE0F1);

  /// Warm sunlit peach-blush wash paired across StudioBackdrop & Onboarding (#FFE8D8).
  static const Color pastelWashWarm = Color(0xFFFFE8D8);

  /// Hairline warm rose-sand boundary (#F2DCE6).
  static const Color divider = Color(0xFFF2DCE6);

  /// Warm studio paper ground (#FAF6F0) for secondary nested shelves.
  static const Color studioPaper = Color(0xFFFAF6F0);

  /// Crisp editorial hairline border (#EED8E2).
  static const Color studioBorder = Color(0xFFEED8E2);

  /// Exact warm studio cream backdrop tones sampled from `assets/media/shotti_splash.mp4`.
  static const Color splashVideoBg = Color(0xFFEEECE2);
  static const Color splashVideoBgTop = Color(0xFFEEE8DF);
  static const Color splashVideoBgMid = Color(0xFFEFECDF);
  static const Color splashVideoBgBottom = Color(0xFFF6F2EA);

  // --- Ink & Text Roles (WCAG AA Verified against #FFFBF7 & #FFFFFF) ---

  /// High-emphasis warm brown-berry ink (#2E131B — matched to Shotti icon eyes, >=15:1 on #FFFBF7).
  static const Color textPrimary = Color(0xFF2E131B);

  /// Deep obsidian ink for high-contrast darkroom surfaces & primary tactile pills (#171216).
  static const Color obsidian = Color(0xFF171216);

  /// Elevated obsidian card/bar surface for darkroom viewers (#231B21).
  static const Color obsidianElevated = Color(0xFF231B21);

  /// Medium-emphasis warm plum-cocoa ink (#6B4C56 — >=7:1 on #FFFBF7).
  static const Color textSecondary = Color(0xFF6B4C56);

  /// Muted warm mauve ink (#7D5F69 — >=5:1 on #FFFBF7).
  static const Color textMuted = Color(0xFF7D5F69);

  // --- Lively Brand & Bonding Accents ---

  /// Primary Icon Satin Pink (#C41659 — >=5.2:1 white text, >=5.0:1 on #FFFBF7).
  static const Color primary = Color(0xFFC41659);

  /// Deep Berry pressed / 3D tactile button lip (#A3193F — 7.59:1 white text).
  static const Color primaryPressed = Color(0xFFA3193F);

  /// Lively Satin-Pink Highlight for gradients, active rings, and non-text highlights (#FA3C86).
  static const Color primaryVibrant = Color(0xFFFA3C86);

  /// Text-safe Satin Berry Rose (#C41659 — >=5.0:1 on #FFFBF7).
  static const Color rose = Color(0xFFC41659);

  /// Vibrant Satin Pink for non-text icons, rings, and dark-surface highlights (#F82F7C).
  static const Color coralVibrant = Color(0xFFF82F7C);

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

  /// Core satin-pink clay body tone (#F82F7C).
  static const Color mascotBody = Color(0xFFF82F7C);

  /// Top satin clay highlight tone (#FA3C86).
  static const Color mascotHighlight = Color(0xFFFA3C86);

  /// Soft lower clay lip shadow tone (#E11162).
  static const Color mascotShadow = Color(0xFFE11162);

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

  /// Warm pink-linen pill fill used in explore/home utility chips (#F9EDF3).
  static const Color surfaceWarm = Color(0xFFF9EDF3);

  /// Warm sand shadow lip under onboarding cards (#E6D4CC).
  static const Color warmLip = Color(0xFFE6D4CC);

  /// High-contrast plum body/search ink over warm fills (#5E5256).
  static const Color inkMutedStrong = Color(0xFF5E5256);

  /// Accessible navigation label & subtle chrome ink (#6B4C56, >6.8:1 on paper).
  static const Color navInactive = Color(0xFF6B4C56);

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

  // --- Shotti Optical Atelier Darkroom Tokens ---

  /// Deep matte obsidian canvas for Camera & Post-Capture Review (#08080A).
  static const Color darkroomCanvas = Color(0xFF08080A);

  /// Elevated matte darkroom sheet / contact mount surface (#131317).
  static const Color darkroomSheet = Color(0xFF131317);

  /// Borderless darkroom control / tile surface (#1D1D22).
  static const Color darkroomSurface = Color(0xFF1D1D22);

  /// Borderless frosted obsidian scrim floating over live viewfinder (#8C0A0A0D).
  static const Color darkroomScrim = Color(0x8C0A0A0D);

  /// Tactile inverted porcelain white for active optical states (#F7F6F2).
  static const Color darkroomPorcelain = Color(0xFFF7F6F2);

  /// Muted optical champagne gold for active flash & focus reticle (#E5C185).
  static const Color darkroomGold = Color(0xFFE5C185);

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
