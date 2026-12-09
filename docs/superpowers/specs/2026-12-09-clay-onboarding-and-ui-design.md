# Shotti — 3D Clay Design Language & 5-Page Onboarding Rework (Approach A)

**Date:** 2026-12-09  
**Selected Approach:** Approach A — **Phase 1:** Shared 3D coral-clay tokens, reusable clay primitives, and complete 5-page onboarding rework; **Phase 2:** Main app adaptation (`Home`, `Discover`, `Challenges`, `Profile`, `AppShell`, and `Camera HUD`) after Phase 1 verification on device.

---

## 1. Intent & Why

Shotti's brand identity centers on the **#3 3D Clay Left-Wink Berry Logo** (`assets/brand/shotti_app_icon.png`), while `app_colors.dart` still uses earlier crimson tones (`#C92450`), and the current 4-beat onboarding jumps directly into a technical overlay tutorial without an intro page or a clear story covering Shotti's full **camera-first social experience**.

Updating to Approach A achieves two goals without destabilizing the whole app at once:
1. Establish a unified **3D satin-clay visual grammar** (`#FFFBF7` sunlit milk-cream canvas + `#FFE0F1` clay blush + `#FA3C86` / `#F82F7C` / `#E11162` 3D clay surfaces + `#700934` deep berry ink) inspired by the onboarding and UI reference kits.
2. Ship a cohesive **5-page onboarding journey** with a dedicated Intro page, **Reference-to-Recreation** as the hero hook, **Interactive Live Camera Coach**, **Social Camera Studio** (posting, sharing, liking, saving, challenges), and a stacked-sheet **Ready to Shoot** finale.

---

## 2. Goals, Non-Goals & Anti-Goals

### Phase 1 Goals (Current Build Scope)
- Add #3 3D coral-clay color and surface tokens to `lib/app/theme/app_colors.dart` and `lib/app/theme/app_theme.dart` while preserving contrast-safe text inks.
- Extract reusable tactile clay UI primitives under `lib/core/widgets/clay/` so Phase 1 onboarding and Phase 2 screens share the same building blocks.
- Replace the current 4-step flow in `lib/features/onboarding/` with a clean 5-page onboarding flow (`Intro -> Reference-to-Recreation -> Camera Coach -> Social Studio -> Ready to Shoot`).
- Keep existing route (`/onboarding`), `OnboardingPreferences` (`has_completed_onboarding`), and the Profile/Settings **Replay onboarding** entry working smoothly.
- Keep reduced-motion support (`MediaQuery.disableAnimations`), `48x48` logical pixel minimum touch targets, semantic labels, and zero overflow down to `360x640` at `1.3x` text scale.

### Phase 2 Goals (Deferred — Out of Current Build Scope)
- Adapt `HomeScreen`, `DiscoverSwipeScreen` (clay decision buttons, consistent PiP thumbnails + Try Shot CTA on every card, softer corner swipe tints), `ChallengesScreen`, `ProfileGalleryScreen` (`2x2 + 1x1` bento grids & tonal 3-stat row), `AppShell` navigation dock, and live `CameraScreen` HUD to Phase 1's clay primitives.

### Anti-Goals & Hard Constraints
- **No readability regression:** Vibrant coral `#F82F7C` / `#FA3C86` must NOT be used for small text on `#FFFBF7` or `#FFFFFF` (fails 4.5:1 contrast). Small text uses `#23181C` (espresso ink), `#615157` (warm cocoa), `#C92450` / `#A3193F` (AA berry text links), `#700934` (deep berry), or `#FFFFFF` on deep `#E11162` / `#C92450` / `#18171B` fills.
- **No blocking login wall:** Guest / local-first capture stays immediately accessible.
- **No fake ML claims:** Copy and interactive coach previews must describe real alignment guides (ghost/outline overlay, opacity, drag positioning, shutter), never fabricated AI body-tracking accuracy scores.
- **No camera overlay burn-in:** Normal captures stay clean; comparison overlays exist only in explicit preview/export widgets.

---

## 3. Shared 3D Clay Palette & Visual Primitives

### 3.1 Color Tokens (`lib/app/theme/app_colors.dart`)
Preserve existing `AppColors` tokens for backward compatibility and add explicit #3 Clay Logo tokens:
- `clayBlushBg` = `#FFE0F1` (exact #3 icon soft blush backdrop; radial halos & social highlight bays)
- `claySpecular` = `#FFEEF7` (1px top inner specular highlight lip on clay cards/buttons)
- `clayHighlight` = `#FA3C86` (top gradient stop of 3D clay fill)
- `clayBody` = `#F82F7C` (mid satin coral clay body fill)
- `clayShadow` = `#F42775` (lower clay body blend)
- `clayLip` = `#E11162` (solid 3D bottom lip & deep edge stroke on primary clay controls)
- `clayBerryInk` = `#700934` (deep berry accent ink, matched to the #3 logo winking eyes)
- `clayWarmShadow` = `Color(0x1E700934)` (soft warm berry-tinted ambient elevation shadow instead of cold gray)
- Existing neutral anchors kept authoritative: `background` (`#FFFBF7`), `surface` (`#FFFFFF`), `surfaceSoft` (`#FBF0EA`), `textPrimary` (`#23181C`), `textSecondary` (`#615157`), `primary` (`#C92450` for AA-safe white-text controls/links), `cameraBackground` (`#0E0E11`).

### 3.2 Reusable Clay Primitives (`lib/core/widgets/clay/`)
All new components respect `AppMotion.reduceMotion(context)` and `48dp` minimum touch targets:
1. **`ClaySurface`** (`clay_surface.dart`): Rounded card/sheet container (`r = 24` default) with pure `#FFFFFF` or warm clay satin fill, `1px` top specular highlight gradient edge, soft warm ambient shadow, and optional thin clay bottom lip (`lipHeight`).
2. **`ClayPillButton`** (`clay_pill_button.dart`): Full-width or inline satin-clay pill CTA (`minHeight: 54`, `r = 999` or `22`) with subtle top specular sheen, `#E11162` / `#A3193F` depressible bottom lip on press, and optional **nested circular arrow badge (`->`)** pinned on the trailing or leading end (inspired by `happn` and `Explorer` refs). Supports `primary` (rich coral-berry satin gradient, white text, >=4.5:1 AA contrast), `cream` (elevated white face + `#FFE0F1` border/lip, `#23181C` ink), and `charcoal` (`#23181C` / `#18171B` dark anodized pill, white text).
3. **`ClayArrowSquircleButton`** (`clay_arrow_squircle_button.dart`): Centered `54x54` rounded-square action trigger (`r = 18`) for mid-flow onboarding pages (exact pattern from the 8-screen reference sheet): supports `onCoral` (white clay face + `#E11162` lip/arrow) and `onLight` (satin coral clay face + white arrow).
4. **`ClayArchSplit`** (`clay_arch_split.dart`): CustomClipper / CustomPainter convex dome arch separating a `~54%` top hero canvas from a `~46%` lower curved dome (`~42 lp` center apex rise) with a `1.5px` subtle specular rim along the arch curve, hosting a centered **seam-straddling `SeamLogoBadge`** (`64x64`, `r = 20` squircle rendering `assets/brand/shotti_app_icon.png` or `ClayBuddyPainter` with soft ambient drop shadow).
5. **`FannedPhotoStack`** (`fanned_photo_stack.dart`): 3 overlapping rounded Polaroid photo frames tilted `-10 deg`, `0 deg`, and `+8 deg` with `4.5 lp` pure `#FFFFFF` frames, rounded corners (`r = 16`), and warm shadows, using bundled local assets (`OnboardingShowcaseData.pairs`).
6. **`TiltedAvatarCluster`** (`tilted_avatar_cluster.dart`): Compact social-proof pill showing 3 rounded-square avatars (`32x32`, `r = 10`, tilted `-8 deg / 0 deg / +8 deg` with `2px` white borders and pastel clay fills) beside concise social text (e.g., `"Join friends recreating daily prompts"`).
7. **`ClayStepIndicator`** (`clay_step_indicator.dart`): Vertical mini-pill & tick indicator (`4 lp wide x 12 lp tall` active pill + `2.5 lp x 6 lp` ticks) paired with an optional capsule pill (`Step 01`, `Step 02`, `Step 03`) and unobtrusive top-right `Skip` link.

---

## 4. Reworked 5-Page Onboarding Flow (`lib/features/onboarding/`)

**Navigation & Lifecycle Contract:**
- `OnboardingScreen` manages steps `0..4` via an internal `PageView` or smooth `AnimatedSwitcher` + horizontal swipe support (locked during Beat 2 interactive camera drag so dragging the overlay never accidentally swipes pages!).
- Step mapping:
  - `0`: **Intro / Welcome Page** (standalone brand entry — no step header clutter, just `shotti` mark + top-right `Skip`).
  - `1`: **Reference-to-Recreation** (`Step 01` — Story Beat 1).
  - `2`: **Live Camera Coach** (`Step 02` — Story Beat 2, Interactive Try-It).
  - `3`: **Social Camera Studio** (`Step 03` — Story Beat 3, Interactive Feed Preview).
  - `4`: **Ready to Shoot** (Stacked Ghost-Deck Finale — Choice Sheet).
- Hardware/gesture Back inside onboarding steps `1..4` steps backward (`_step - 1`) before allowing route pop when replayed from Settings (`Navigator` / `PopScope` guard).
- Tapping **Skip** on any page calls `onboardingPreferencesProvider.markCompleted()` and goes to `/home`.
- Tapping **Already have an account? Sign in** opens `AuthModalSheet.show(context)`. If the user completes sign-in or guest connection inside that modal, the modal closes cleanly (`AuthModalSheet` handles snackbar + auth state) while leaving them on Onboarding (or on Page 4 with `"Signed in as ..."` status badge) so they can tap `Start Shooting` or `Explore Studio Home` smoothly.

### Page 0 — Proper Intro & Brand Welcome (`onboarding_intro_beat.dart`)
- **Visual layout (inspired by Reference Sheet Top-1 & Top-4):**
  - Sunlit `#FFFBF7` background with a soft radial `#FFE0F1` blush wash behind the upper hero (`~35%` height).
  - Top bar: subtle `shotti` wordmark pill on left + `48dp` `Skip` link button on right.
  - Upper centerpiece: `FannedPhotoStack` of 3 real recreation photos (`Portraits`, `Flat-Lays`, `Street`) bursting behind a centered **`SeamLogoBadge`** displaying the #3 3D Clay logo (`shotti_app_icon.png`, tapping triggers playful spring pop + haptic) with a subtle `ClayBuddyPainter` or clay sparkle sticker on the corner.
  - Lower copy & CTAs: `ClayStepIndicator` dots, crisp headline `"Capture the shot you pictured."`, 2-line subcopy `"Align any reference photo right on your camera, capture clean shots, and share recreations with friends."`, full-width satin clay pill **`Get Started ->`** (advances to Page 1), and centered AA-safe inline link button **`Already have an account? Sign in`**.

### Page 1 — Reference to Recreation (Main Attraction, `onboarding_recreation_beat.dart`)
- **Visual layout (inspired by Reference Sheet Top-3 Coral Arch):**
  - Upper canvas (`#FFFBF7`, `~55%` height):
    - Top header row with back icon circle (`48dp` target) and `Skip`.
    - Compact interactive `SplitComparePreview` comparing `"Reference"` vs `"Recreated"` with horizontal style selector pills (`Portraits`, `Flat-Lays`, `Street`, `Challenges`) directly below the preview.
  - Lower `ClayArchSplit` (`~45%` height, satin `#FA3C86 -> #F82F7C -> #E11162` coral-clay arch dome):
    - Centered `SeamLogoBadge` straddling the arch peak.
    - Translucent white pill `Step 01 · Recreate`, crisp white headline `"Match any angle & pose"`, 2-line white subcopy `"Slide to compare before and after, then pick any vibe as your live camera guide."`.
    - Centered **`ClayArrowSquircleButton`** (`onCoral`: white clay square with `#E11162` arrow) advancing to Page 2, with subtle vertical pill-and-tick progress below.

### Page 2 — Live Camera Guide (Interactive Coach, `onboarding_camera_coach_beat.dart`)
- **Visual layout (refined to match Camera Kit ref `download.jpg` + existing reliable coach):**
  - Retains the proven 4 interactive micro-steps (`Outline` toggle -> `Opacity` slider -> drag guide onto cup -> `Shutter` capture) and sample demo (`sample_flatlay_coffee.jpg`) so users actually try the tool before entering `/capture`.
  - Visual polish updates:
    - Floating **smoked-glass top HUD pill** (`Back`, `Step 02 · Interactive preview`, `Skip`) over `#0E0E11` camera canvas.
    - Clean thin white rounded `L`-corner viewfinder brackets around the framing target.
    - Bottom **arched frosted-glass shutter dock** housing the mode bar, opacity slider, and satin-ringed tactile shutter button.
    - Completion smoothly transitions to Page 3.

### Page 3 — Social Camera Studio (Post, Share, Like, Save & Challenges, `onboarding_social_beat.dart`)
- **Visual layout (inspired by Reference Sheet Bottom-7 Inverted Arch + Social Kits `sajon.co` / `Modern 9-grid`):**
  - Upper hero (`#FFE0F1` soft clay-blush atmospheric gradient fading cleanly, `~55%` height):
    - Interactive mini recreation post card (`recreated_floral_portrait.jpg` + mini picture-in-picture reference corner tag):
      - Right-edge vertical clay reaction stack with **3 interactive pill toggles** users can tap right during onboarding: `♥ Like` (toggles count/pop), `🔖 Save` (toggles saved tint), `↗ Share`.
      - Below card or overlapping bottom-left: a compact tilted **`TiltedAvatarCluster`** streak/challenge strip (`"Daily Challenges · Recreate with friends"`) with a small peeking `ShottiMascot`.
  - Lower `ClayArchSplit` (crisp `#FFFFFF` white convex arch dome, `~45%` height):
    - Centered `SeamLogoBadge` straddling the seam.
    - Blush `#FFEAF0` capsule `Step 03 · Share & Save`, espresso headline `"Post, like, save & spark challenges"`, 2-line warm-cocoa subcopy `"Share side-by-side stories, bookmark inspiration for later, and join weekly friend challenges."`.
    - Centered **`ClayArrowSquircleButton`** (`onLight`: satin coral clay square with white arrow) advancing to Page 4, with vertical pill-and-tick indicator below.

### Page 4 — Ready to Shoot (Stacked Ghost-Deck Finale, `onboarding_finale_beat.dart`)
- **Visual layout (inspired by Reference Sheet Bottom-6 Purple+White Ghost Sheet & `Damini` Finale):**
  - Upper `#FFE0F1` blush halo stage with celebrating `ClayBuddyPainter` (`ShottiPose.actNailedIt`, `animate: true`) + dual-side subtle confetti burst (respecting reduced-motion).
  - Lower **stacked ghost-deck white `ClaySurface` card** (`2` translucent white card edges peeking `7px` and `14px` behind top edge, `r = 28`):
    - Crisp `"Ready for your first shot"` headline + 3 concise trust/feature highlights with tinted clay icon circles (`Private local camera`, `Save & organize inspiration`, `Optional friend sharing`).
    - Primary full-width `ClayPillButton` (`primary` satin clay with nested arrow `->`): **`Start Shooting`**.
    - Secondary `ClayPillButton` (`cream`): **`Explore Studio Home`**.
    - Bottom inline text link: **`Sign in or switch account`** -> `AuthModalSheet.show(context)`.

---

## 5. Technical Architecture & Verification Plan

- **Preserved State & Data Contracts:** Keep `OnboardingPreferences`, `appRouterProvider` (`/onboarding`, `/home`, `/capture`), and `CameraController.selectSampleReference` wiring intact so replay flows and camera handoff keep working with zero backend changes.
- **Responsive Design (`LayoutBuilder` + `SingleChildScrollView`):** Every onboarding beat must flex cleanly inside `360x640` compact viewports at `1.3x` text scale without vertical overflow (`ConstrainedBox(maxWidth: 520)` centered for tablets/foldables).
- **Decisions Left to Builder:** Exact bezier control points for the convex arch, confetti particle count, and widget key naming conventions (preserving existing test keys where useful or updating `onboarding_screen_test.dart` to match all 5 pages).
- **Verification Gate for Phase 1:**
  1. `dart format` + `flutter analyze` zero issues.
  2. Rewritten `test/widget/onboarding_screen_test.dart` covering Pages `0 -> 1 -> 2 -> 3 -> 4`, interactive toggles (`SplitComparePreview`, camera coach lessons, social card taps), `Skip`, `Sign in` modal, compact `360x640` + `1.3x` text scale, reduced motion, and `Replay onboarding`.
  3. Physical device check (Realme 10 / `flutter run`) after Phase 1 implementation before starting Phase 2.
