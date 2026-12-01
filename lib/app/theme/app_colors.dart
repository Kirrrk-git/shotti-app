import 'package:flutter/material.dart';

/// "Kindred Glow" palette for Shotti — warm, affectionate, lively, and photo-neutral.
///
/// Colour psychology rationale:
/// - Violet / Lavender (#5B3FD9 / #B49BFF): Imagination, gentle magic, and
///   Shotti's ghost-cat identity; serves as the primary brand accent.
/// - Rose (#BE2B57 / #F0578A): Affection, warmth, and human bonding across
///   friends, heart reactions, and shared moments.
/// - Apricot (#FFB25B): Playful energy and liveliness for sparks, streaks, and cues.
/// - Mint Teal (#137A6F / #38D2BD): Calm steadiness, horizon precision, and saved trust.
/// - Warm Blush-White Canvas (#FCF8F6 / #FFFFFF): Inviting, affectionate gallery
///   backdrop that remains neutral enough not to tint user photographs.
/// - Matte Charcoal Obsidian (#0D0E12): Colour-neutral dark camera viewfinder
///   preserving contrast around white controls and live framing guides.
abstract final class AppColors {
  // --- Light Studio Surfaces ---

  /// Main warm blush-white editorial canvas (#FCF8F6).
  static const Color background = Color(0xFFFCF8F6);

  /// Primary elevated paper card and sheet surface (#FFFFFF).
  static const Color surface = Color(0xFFFFFFFF);

  /// Secondary warm blush-lavender surface for chips and inset containers (#F4EEF2).
  static const Color surfaceSoft = Color(0xFFF4EEF2);

  /// Subtle lavender tint for active selections and highlighted callouts (#EFE9FF).
  static const Color primaryTint = Color(0xFFEFE9FF);

  /// Subtle teal tint for verified / ready status pills (#E5F5F2).
  static const Color successTint = Color(0xFFE5F5F2);

  /// Subtle apricot tint for warm tips and streak indicators (#FFF0E3).
  static const Color warningTint = Color(0xFFFFF0E3);

  /// Subtle rose tint for affection, bonding, and friend highlights (#FFE6EF).
  static const Color roseTint = Color(0xFFFFE6EF);

  /// Hairline warm plum-stone boundary (#E8E0E6).
  static const Color divider = Color(0xFFE8E0E6);

  // --- Ink & Text Roles (WCAG AA Verified against #FCF8F6 & #FFFFFF) ---

  /// High-emphasis plum-charcoal ink (#1C1626 — 16.69:1 on #FCF8F6, 17.62:1 on #FFFFFF).
  static const Color textPrimary = Color(0xFF1C1626);

  /// Medium-emphasis warm plum-slate (#5E566B — 6.59:1 on #FCF8F6, 6.96:1 on #FFFFFF).
  static const Color textSecondary = Color(0xFF5E566B);

  /// Muted metadata graphite (#6A6377 — 5.43:1 on #FCF8F6, 5.73:1 on #FFFFFF).
  static const Color textMuted = Color(0xFF6A6377);

  // --- Lively Brand & Bonding Accents ---

  /// Primary Brand Violet (#5B3FD9 — 6.65:1 white text, 6.30:1 on #FCF8F6, 5.63:1 on #EFE9FF).
  static const Color primary = Color(0xFF5B3FD9);

  /// Pressed and focused Brand Violet state (#4A2FC2 — 8.48:1 white text).
  static const Color primaryPressed = Color(0xFF4A2FC2);

  /// Text-safe Affection Rose (#BE2B57 — 5.42:1 on #FCF8F6, 5.72:1 on #FFFFFF, 4.85:1 on #FFE6EF).
  static const Color rose = Color(0xFFBE2B57);

  /// Vibrant Rose for non-text icons, rings, and dark-surface highlights (#F0578A).
  static const Color coralVibrant = Color(0xFFF0578A);

  /// Calm Studio Teal for success, verified saves, and level confirmation (#137A6F — 4.92:1 on #FCF8F6).
  static const Color success = Color(0xFF137A6F);

  /// Bright Seafoam Teal for dark camera HUD indicators (#38D2BD).
  static const Color studioMint = Color(0xFF38D2BD);

  /// Warm Ochre for warning/nudge text on light surfaces (#9A5806 — 5.27:1 on #FCF8F6).
  static const Color warning = Color(0xFF9A5806);

  /// Apricot Spark for dark HUD accents, streaks, and playful sparks (#FFB25B).
  static const Color sunbeam = Color(0xFFFFB25B);

  /// Soft Rose Blush for mascot cheeks and heart highlights (#F39AC0).
  static const Color blush = Color(0xFFF39AC0);

  /// Accessible Crimson Error (#BA2D25 — 5.70:1 on #FCF8F6).
  static const Color error = Color(0xFFBA2D25);

  /// Bright Coral-Red Error for dark camera surfaces (#F26C63).
  static const Color errorOnDark = Color(0xFFF26C63);

  // --- Mascot Lavender Tokens ---

  /// Soft lavender wash for mascot badges and avatar rings (#F6F1FF).
  static const Color lavender50 = Color(0xFFF6F1FF);

  /// Pale lavender border and soft ambient halo (#DCCBFF).
  static const Color lavender200 = Color(0xFFDCCBFF);

  /// Mid lavender body shading accent (#B49BFF).
  static const Color lavender400 = Color(0xFFB49BFF);

  /// Ambient glow color behind Shotti mascot (#A98BFF).
  static const Color mascotGlow = Color(0xFFA98BFF);

  /// Deep plum ink used for Shotti's eyes and expressive outlines (#2A1E4A).
  static const Color mascotInk = Color(0xFF2A1E4A);

  // --- Neutral Matte Obsidian Camera Route Surfaces ---

  /// Color-neutral dark canvas for live camera and photo review (#0D0E12).
  static const Color cameraBackground = Color(0xFF0D0E12);

  /// Dark camera card/sheet surface (#17191F).
  static const Color cameraSurface = Color(0xFF17191F);

  /// Elevated camera control surface (#22252E).
  static const Color cameraSurfaceElevated = Color(0xFF22252E);

  /// Subtle dark boundary for camera sheets (#2F333F).
  static const Color cameraDivider = Color(0xFF2F333F);

  /// Translucent obsidian scrim for HUD pills over live preview.
  static const Color cameraSurfaceOverlay = Color(0xB80D0E12);

  /// Crisp off-white ghost silhouette ink for camera outlines (#F7F4EE).
  static const Color ghostInk = Color(0xFFF7F4EE);

  // --- Compatibility Aliases (Mapped cleanly to the Kindred Glow palette) ---

  static const Color midnight = textPrimary;
  static const Color ghost = ghostInk;
  static const Color wisp = primary;
  static const Color candle = sunbeam;
  static const Color mint = studioMint;
  static const Color accentCoral = coralVibrant;
  static const Color surfaceDark = cameraSurface;
  static const Color surfaceDarkSoft = cameraSurfaceElevated;
}
