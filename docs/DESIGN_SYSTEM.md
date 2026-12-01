# Design System and HCI Requirements

## 1. Visual direction

**Direction:** warm editorial photography studio ("Kindred Glow"), blending an inviting blush-white gallery canvas, dark immersive camera viewfinder, imaginative violet primary accent, affectionate rose bonding highlights, and playful apricot sparks. The experience should feel lively, caring, and expressive—not like a generic admin template or an Instagram clone.

Avoid excessive gradients, giant decorative illustrations, glassmorphism everywhere, unnecessary card containers, dense social metrics, and animations that interrupt capturing.

## 2. "Kindred Glow" colour tokens & psychology

**Colour psychology rationale:**
- **Violet / Lavender (`#5B3FD9` / `#B49BFF`)**: Imagination, gentle magic, and Shotti's ghost-cat identity; serves as the primary brand accent.
- **Rose (`#BE2B57` / `#F0578A`)**: Affection, warmth, and human bonding across friends, reactions, and shared moments.
- **Apricot (`#FFB25B`)**: Playful energy and liveliness for sparks, streaks, and helpful nudges.
- **Mint Teal (`#137A6F` / `#38D2BD`)**: Calm steadiness, horizon precision, and saved trust.
- **Warm Blush-White Canvas (`#FCF8F6` / `#FFFFFF`)**: Inviting, affectionate backdrop that stays neutral enough not to tint user photographs.
- **Matte Charcoal Obsidian (`#0D0E12`)**: Colour-neutral dark camera viewfinder preserving contrast around white controls and live framing guides.

| Token | Value | Use |
|---|---|---|
| Background | `#FCF8F6` | Main app canvas, warm blush-white |
| Surface | `#FFFFFF` | Primary sheet/card surface |
| Surface soft | `#F4EEF2` | Secondary panels and chips |
| Primary tint | `#EFE9FF` | Lavender active callouts & badges |
| Rose tint | `#FFE6EF` | Affection & bonding highlights |
| Warning tint | `#FFF0E3` | Warm apricot tips & streak chips |
| Divider | `#E8E0E6` | Subtle plum-stone boundaries |
| Text primary | `#1C1626` | Primary text (16.69:1 on bg) |
| Text secondary | `#5E566B` | Helper text & metadata (6.59:1 on bg) |
| Text muted | `#6A6377` | Tertiary captions (5.43:1 on bg) |
| Primary | `#5B3FD9` | Brand violet actions & selected state (6.65:1 white text) |
| Primary pressed | `#4A2FC2` | Pressed/focused primary state |
| Rose | `#BE2B57` | Text-safe affection & bonding accent (5.42:1 on bg) |
| Vibrant rose (`coralVibrant`) | `#F0578A` | Non-text icons, rings, dark HUD highlights |
| Apricot (`sunbeam`) | `#FFB25B` | Playful sparks, streaks, dark HUD accents |
| Blush | `#F39AC0` | Mascot cheeks & soft heart highlights |
| Success | `#137A6F` | Saved/complete state (4.92:1 on bg) |
| Studio mint | `#38D2BD` | Dark camera HUD level & alignment lock |
| Warning | `#9A5806` | Warning text on light surfaces (5.27:1 on bg) |
| Error | `#BA2D25` | Errors and destructive warnings (5.70:1 on bg) |
| Mascot tokens | `#F6F1FF` / `#DCCBFF` / `#B49BFF` / `#A98BFF` / `#2A1E4A` | `lavender50`, `lavender200`, `lavender400`, `mascotGlow`, `mascotInk` |
| Camera background | `#0D0E12` | Camera route/viewfinder outside preview |

Use a clear light theme for browse/gallery screens. A full-dark camera route should preserve contrast around white camera controls. Provide dark mode support later if it does not delay MVP; do not let theme work delay camera reliability.

### Mascot usage & motion rules

- **One mascot per screen at most** so Shotti feels like a thoughtful companion rather than visual noise.
- **Never cover the middle of the camera preview** — HUD cues live strictly in edge pills outside the framing zone.
- **Calm presence**: enter once with a short spring (≤400 ms), then optionally use a slow gentle float (3.2 s, ≤4 px). No looping bounces.
- **Event-driven expressions**: change Shotti's state only on a real event (step change, alignment threshold, capture/save). Celebrations happen at most once per event.
- **Nothing loops or flashes**; honor `MediaQuery.disableAnimations` with static lockups and instant pose swaps.
- **Accessibility**: mascots are decorative (`ExcludeSemantics`) to screen readers unless they carry an explicit status or story message.

## 3. Typography and icons

- Use Material 3 `TextTheme` with a deliberate type scale; avoid ad hoc per-widget font sizes.
- Suggested font direction: Manrope or Plus Jakarta Sans for a friendly modern product. If selected, bundle a licensed font asset and its license for reliable offline rendering. Do not rely on an internet font fetch for the app's first render.
- Use built-in Material icons initially for dependency stability; keep stroke/filled styles consistent. A dedicated icon package is optional, not a prerequisite.
- Use sentence case. Prefer concise action labels (“Use photo”, “Retake”, “Adjust opacity”) over vague labels (“Done”, “Okay”) when context is not obvious.

## 4. Shape, spacing, motion

- Base spacing unit: 4 logical pixels; main page paddings usually 20–24 px.
- Use 8/12/16/20/24/32 px increments intentionally.
- Buttons and controls: comfortable height, minimum touch target 48 logical px on Android and 44 pt on iOS.
- Use 12–20 px corner radii according to component hierarchy. Avoid making every component a pill.
- Use motion primarily for state transitions (fade in/out guide, selection feedback, success check). Keep most transitions around 150–250 ms and respect reduced-motion preferences.
- Haptics are optional and limited to shutter/capture completion where supported; do not make them mandatory.

## 5. Navigation and information architecture

Home provides the most direct path to “Start recreating”. Capture is the primary task; it should never be buried in a menu. Use a bottom navigation bar with a small number of stable destinations. On very narrow screens, prefer four destinations and a prominent central/primary capture action rather than five equally weighted tabs.

Recommended destinations: Home, Explore, Friends/Challenges, Profile/Gallery. Capture is a prominent central action. Activity notifications can be a top-bar action after Firebase integration.

## 6. Key screens and composition

### Home

- Warm, uncluttered canvas.
- Clear header and a high-emphasis “Start recreating” action.
- Recent pairs or “Continue your last setup”.
- Optional weekly prompt; keep it secondary.
- First-run state should offer “Try with a sample photo” and “Choose from photos”. Do not force signup before the camera works.

### Reference selection

- Use the platform photo picker, not a bespoke gallery permission request unless necessary.
- Show a selected reference preview and its aspect ratio.
- Provide a clear continue action and Cancel/Back.
- Add sample references only if the assets are licensed/created for this app.

### Camera / viewfinder

- Dark, full-bleed preview. Ensure overlays/controls do not obstruct the subject's most important area.
- Default overlay opacity around 30–40%, configurable. Persist user preference across sessions.
- Visible opacity control should remain reachable; label it for assistive technologies and show its current value.
- Grid and horizon-level controls have obvious on/off states.
- Place shutter in the thumb-friendly lower region and make it the most prominent control.
- Reference selection, flip camera, and recent capture use consistent positions.
- Use safe areas, account for camera preview crop, and verify on short/tall aspect ratios.
- Provide a way to hide the overlay temporarily for live preview without discarding the alignment setup.

### Review / compare

- Lead with the result and reference; use side-by-side or swipe reveal.
- Make Retake and Use photo the two clearest decisions.
- Saving/sharing must provide progress and a clear completion result.
- Export comparison must be a separate explicit action to avoid accidentally burning in the overlay.

### Galleries and social posts (later phases)

- A recreation post should clearly indicate which image is the reference and which is the captured result.
- Keep privacy/visibility near the share action, not hidden several screens away.
- Avoid public follower/like counts as the central product hierarchy.
- Provide friendly empty states such as “Your recreations will live here” with a useful next action.

## 7. HCI principles to apply

1. **Visibility of system status:** show camera initialization, import, save, upload, and processing progress.
2. **Match to the real world:** use clear photography language—reference, overlay, opacity, grid, level, retake—not internal model names.
3. **User control and freedom:** undo/reset, retake, cancel, dismiss, and return to editing without losing context.
4. **Consistency and standards:** maintain identical icon meaning, spacing, control order, feedback, and navigation across screens.
5. **Error prevention:** disable duplicate actions, validate unsupported image formats, handle permissions before the critical action, and confirm destructive deletion.
6. **Recognition rather than recall:** keep the current reference visible and preserve the last alignment setup for retakes.
7. **Flexibility and efficiency:** default simple flow, with quick controls for frequent users and advanced settings progressively disclosed.
8. **Aesthetic, minimalist design:** remove decorative UI that competes with the viewfinder or main task.
9. **Accessible recovery:** errors explain the cause and one next step; do not show raw exception strings to users.
10. **Privacy as a visible affordance:** show whether a pair is local, private, friends-only, group-only, or public before sharing.

## 8. Accessibility and responsive requirements

- Aim for WCAG AA contrast: 4.5:1 for normal text and 3:1 for large text; check essential component/focus boundaries where applicable.
- Support dynamic text scaling without clipping or overflow.
- Add semantic labels for icon-only controls, sliders, shutter, camera-switch, overlay lock, grid, and level states.
- Never rely only on color or animation to convey level/alignment state. Use text, icon, or shape as well.
- Support reduced motion and avoid repeated flashing/pulsing guide animations.
- Test compact phones, large text, portrait orientation, camera not available, permission denied, no network, slow network, and app background/resume.

## 9. Sample assets policy

Create or use original illustrative reference photos, user-provided images, or media whose licenses permit the intended use. Do not copy Pinterest/Instagram photos into bundled assets. Store source/license/attribution notes for any externally sourced asset. Keep core app flows functional with no remote image dependency.
