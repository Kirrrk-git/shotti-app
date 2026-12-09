# Shotti 3D Clay Tokens & 5-Page Onboarding (Phase 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the #3 3D coral-clay design token layer, reusable clay primitives under `lib/core/widgets/clay/`, and the reworked 5-page onboarding experience covering Shotti's intro, reference-to-recreation, live camera coach, social sharing/likes/saves/challenges, and stacked ready-to-shoot finale.

**Architecture:** Extend `AppColors` and `AppTheme` additively with #3 Clay Logo tokens while maintaining WCAG AA text contrast invariants, build shared satin-clay layout & button primitives in `lib/core/widgets/clay/` so Phase 2 main screens reuse them cleanly, and refactor `OnboardingScreen` + beat widgets around the 5-step flow without altering `OnboardingPreferences` or `/capture` & `/home` routing contracts.

**Tech Stack:** Flutter SDK (Material 3, `CustomPainter` / `CustomClipper`, `LayoutBuilder`), `flutter_riverpod`, `go_router`, `shared_preferences`, `flutter_test`.

**Spec:** [2026-12-09-clay-onboarding-and-ui-design.md](file:///c:/Users/Jensville/Downloads/FlutterProjects/shotti_app/docs/superpowers/specs/2026-12-09-clay-onboarding-and-ui-design.md)

## Global Constraints

- Exact #3 Clay tokens: `clayBlushBg = #FFE0F1`, `claySpecular = #FFEEF7`, `clayHighlight = #FA3C86`, `clayBody = #F82F7C`, `clayShadow = #F42775`, `clayLip = #E11162`, `clayBerryInk = #700934`, `clayWarmShadow = Color(0x1E700934)`.
- Preserve existing neutral canvas tokens (`background = #FFFBF7`, `surface = #FFFFFF`, `surfaceSoft = #FBF0EA`, `textPrimary = #23181C`, `textSecondary = #615157`, `primary = #C92450`, `cameraBackground = #0E0E11`).
- Never use light `#F82F7C` / `#FA3C86` for small text on `#FFFBF7` or `#FFFFFF`; keep small text inks at >=4.5:1 AA (`#23181C`, `#615157`, `#C92450`, `#A3193F`, `#700934`, or `#FFFFFF` on `#C92450`/`#E11162`).
- Minimum interactive touch target height/width: `48.0` logical pixels (`AppTheme.minTouchTarget`).
- Honor reduced motion (`AppMotion.reduceMotion(context)`) across all springs, arches, confetti, and beat transitions.
- Support compact screens down to `360x640` at `1.3x` text scale with zero `RenderFlex` overflow, plus desktop/tablet centering (`maxWidth: 520`).
- Camera & privacy invariants: never imply automated ML pose scoring; normal captures stay clean; keep guest-first entry unobstructed.

## Review Focus

1. **System Back navigation during multi-page Onboarding / Replay from Settings:** Stepping forward from Page `0` -> `3` and pressing system Back must step back (`3 -> 2 -> 1 -> 0`) rather than silently abandoning progress on Beat 1..4, while Page `0` allows clean pop when pushed from Profile/Settings replay.
2. **Sign-In modal launched mid-onboarding (`Page 0` & `Page 4`):** Tapping `Already have an account? Sign in` opens `AuthModalSheet` and returns cleanly to Onboarding without resetting the active onboarding step or throwing ancestor-context errors on dismiss.
3. **Interactive Camera Coach gesture vs horizontal page swipe (`Page 2`):** Dragging the camera opacity slider or overlay guide on Page 2 must never accidentally swipe to Page 1 or Page 3.
4. **Compact viewport (`360x640`) + `1.3x` text scaling on arch split & stacked sheets (`Page 1`, `Page 3`, `Page 4`):** Convex arch height and stacked ghost lips must flex cleanly inside `SingleChildScrollView` / `LayoutBuilder` without text clipping or overflowing the arch dome.
5. **Social Studio toggles idempotency & semantics (`Page 3`):** Rapidly tapping `Like`, `Save`, or `Share` demo pills inside `OnboardingSocialBeat` must update semantic labels/state locally without throwing or triggering network errors offline.

---

### Task 1: Add #3 Coral-Clay Color Tokens to `AppColors`

**Files:**
- Modify: `lib/app/theme/app_colors.dart`
- Test: `test/unit/app_colors_clay_test.dart`

**Interfaces:**
- Consumes: `dart:ui` `Color`
- Produces: Static `Color` constants on `AppColors`: `clayBlushBg`, `claySpecular`, `clayHighlight`, `clayBody`, `clayShadow`, `clayLip`, `clayBerryInk`, `clayWarmShadow`.

- [ ] **Step 1: Write failing unit test asserting #3 clay token hex values and WCAG contrast floors**

```dart
// test/unit/app_colors_clay_test.dart
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

void main() {
  test('AppColors exposes exact #3 clay palette tokens', () {
    expect(AppColors.clayBlushBg, const Color(0xFFFFE0F1));
    expect(AppColors.claySpecular, const Color(0xFFFFEEF7));
    expect(AppColors.clayHighlight, const Color(0xFFFA3C86));
    expect(AppColors.clayBody, const Color(0xFFF82F7C));
    expect(AppColors.clayShadow, const Color(0xFFF42775));
    expect(AppColors.clayLip, const Color(0xFFE11162));
    expect(AppColors.clayBerryInk, const Color(0xFF700934));
    expect(AppColors.clayWarmShadow, const Color(0x1E700934));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test --no-pub test/unit/app_colors_clay_test.dart`  
Expected: FAIL with getter `clayBlushBg` not defined on `AppColors`.

- [ ] **Step 3: Add #3 clay palette tokens to `lib/app/theme/app_colors.dart`**

Add constants inside `AppColors` right after `mascotInk` (`lib/app/theme/app_colors.dart:155`) without changing any existing constant values.

- [ ] **Step 4: Run test and analyzer to verify pass**

Run: `dart format --output=none --set-exit-if-changed lib/app/theme/app_colors.dart test/unit/app_colors_clay_test.dart` and `flutter test --no-pub test/unit/app_colors_clay_test.dart`  
Expected: PASS (`+1: All tests passed!`).

---

### Task 2: Build Reusable Clay Core Primitives (`ClaySurface`, `ClayPillButton`, `ClayArrowSquircleButton`)

**Files:**
- Create: `lib/core/widgets/clay/clay_surface.dart`
- Create: `lib/core/widgets/clay/clay_pill_button.dart`
- Create: `lib/core/widgets/clay/clay_arrow_squircle_button.dart`
- Test: `test/widget/clay_primitives_test.dart`

**Interfaces:**
- Consumes: `AppColors`, `AppTheme.minTouchTarget`, `AppMotion`, `SpringPressable` (if helpful).
- Produces:
  - `ClaySurface({Key? key, required Widget child, Color? color, Gradient? gradient, double borderRadius = 24.0, double lipHeight = 3.5, Color? lipColor, Color? borderColor, EdgeInsetsGeometry? padding, int stackedGhostLayers = 0})`
  - `enum ClayPillTone { primary, cream, charcoal }`
  - `ClayPillButton({Key? key, required String label, required VoidCallback? onPressed, ClayPillTone tone = ClayPillTone.primary, IconData? leadingIcon, bool showArrowBadge = false, bool fullWidth = true})`
  - `enum ClaySquircleTone { onCoral, onLight }`
  - `ClayArrowSquircleButton({Key? key, required VoidCallback? onPressed, ClaySquircleTone tone = ClaySquircleTone.onLight, String semanticLabel = 'Continue'})`

- [ ] **Step 1: Write failing widget test for `ClaySurface`, `ClayPillButton`, and `ClayArrowSquircleButton`**

Test inside `test/widget/clay_primitives_test.dart`:
- `ClaySurface` renders `stackedGhostLayers: 2` cleanly without overflow and shows child content.
- `ClayPillButton` meets `minTouchTarget` height (`>= 48.0`), renders nested `Icons.arrow_forward_rounded` badge when `showArrowBadge: true`, invokes `onPressed`, and stays non-interactive when `onPressed == null`.
- `ClayArrowSquircleButton` meets `>= 54.0 x 54.0` tap size, exposes `'Continue'` semantics, and invokes `onPressed`.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test --no-pub test/widget/clay_primitives_test.dart`  
Expected: FAIL with missing clay widget imports.

- [ ] **Step 3: Implement `clay_surface.dart`, `clay_pill_button.dart`, and `clay_arrow_squircle_button.dart`**

Include `1px` `claySpecular` top highlight accent, `#E11162` (`clayLip`) or soft rose bottom lip, subtle `clayWarmShadow`, press-down translation honoring `AppMotion.reduceMotion`, and accessible `Semantics` wrappers. For `ClayPillButton.primary`, render white label over a satin gradient starting at `clayBody` -> `primary` -> `primaryPressed` so white text keeps high legibility.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test --no-pub test/widget/clay_primitives_test.dart`  
Expected: PASS (`All tests passed!`).

---

### Task 3: Build Onboarding Shared Visual Primitives (`ClayArchSplit`, `SeamLogoBadge`, `FannedPhotoStack`, `TiltedAvatarCluster`, `ClayStepIndicator`)

**Files:**
- Create: `lib/core/widgets/clay/clay_arch_split.dart`
- Create: `lib/core/widgets/clay/fanned_photo_stack.dart`
- Create: `lib/core/widgets/clay/tilted_avatar_cluster.dart`
- Create: `lib/core/widgets/clay/clay_step_indicator.dart`
- Test: `test/widget/clay_onboarding_primitives_test.dart`

**Interfaces:**
- Consumes: `AppColors`, `AppMotion`, `assets/brand/shotti_app_icon.png`, `DemoShowcaseCatalog` / asset paths.
- Produces:
  - `ClayArchSplit({Key? key, required Widget topChild, required Widget bottomChild, Gradient? archGradient, Color archColor = AppColors.surface, double archRise = 36.0, Widget? seamBadge, double minTopHeight = 200.0})`
  - `SeamLogoBadge({Key? key, double size = 64.0, VoidCallback? onTap})`
  - `FannedPhotoStack({Key? key, required List<String> imageAssets, double cardWidth = 112.0, double cardHeight = 148.0, VoidCallback? onTap})`
  - `TiltedAvatarCluster({Key? key, required List<String> avatarAssets, required String label, Widget? badgeIcon})`
  - `ClayStepIndicator({Key? key, required int currentIndex, required int totalCount, Color activeColor = AppColors.primary, Color? inactiveColor})`

- [ ] **Step 1: Write failing widget test for arch split, seam badge, fanned stack, avatar cluster, and vertical pill-and-tick indicator**

Test inside `test/widget/clay_onboarding_primitives_test.dart`:
- `ClayArchSplit` renders `topChild`, `bottomChild`, and centered `seamBadge` at `390x844` and compact `360x640` with zero overflow.
- `SeamLogoBadge` triggers `onTap` haptic/callback and falls back cleanly if image errors.
- `FannedPhotoStack` renders 3 photo tiles cleanly without clipping/overflow.
- `TiltedAvatarCluster` renders up to 3 tiled avatars + label text cleanly.
- `ClayStepIndicator` renders `totalCount` indicator items cleanly.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test --no-pub test/widget/clay_onboarding_primitives_test.dart`  
Expected: FAIL with missing files.

- [ ] **Step 3: Implement the 4 shared clay layout files**

Use `CustomClipper<Path>` + matching rim `CustomPainter` (`1.5px` specular top rim along quadratic curve apex) inside `ClayArchSplit` so the dome smoothly separates top hero from bottom dome with `SeamLogoBadge` centered over the apex seam. Make `ClayArchSplit` adapt inside `LayoutBuilder` so compact heights never clip bottom CTAs.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test --no-pub test/widget/clay_onboarding_primitives_test.dart`  
Expected: PASS (`All tests passed!`).

---

### Task 4: Rework Page 0 (Intro) & Page 1 (Reference-to-Recreation Arch)

**Files:**
- Create: `lib/features/onboarding/presentation/widgets/onboarding_intro_beat.dart`
- Create: `lib/features/onboarding/presentation/widgets/onboarding_recreation_beat.dart`
- Reference: `lib/features/onboarding/presentation/widgets/split_compare_preview.dart`, `lib/features/onboarding/presentation/widgets/recreation_showcase_data.dart`
- Test: `test/widget/onboarding_intro_recreation_test.dart`

**Interfaces:**
- Consumes: `ClayPillButton`, `ClayArrowSquircleButton`, `ClayArchSplit`, `SeamLogoBadge`, `FannedPhotoStack`, `ClayStepIndicator`, `SplitComparePreview`, `OnboardingShowcaseData.pairs`.
- Produces:
  - `OnboardingIntroBeat({Key? key, required VoidCallback onGetStarted, required VoidCallback onSignIn, required VoidCallback onSkip})`
  - `OnboardingRecreationBeat({Key? key, required VoidCallback onBack, required VoidCallback onSkip, required VoidCallback onNext})`

- [ ] **Step 1: Write failing widget tests for `OnboardingIntroBeat` and `OnboardingRecreationBeat`**

Assert:
- `OnboardingIntroBeat` renders `'shotti'`, `'Skip'` (`>=48dp`), `FannedPhotoStack`, `SeamLogoBadge`, `'Capture the shot you pictured.'`, `'Get Started'` (`Key('onboarding_intro_get_started')`) invoking `onGetStarted`, and `'Already have an account? Sign in'` invoking `onSignIn`.
- `OnboardingRecreationBeat` renders `SplitComparePreview`, style pills (`'Portraits'`, `'Flat-Lays'`, `'Street'`, `'Challenges'`), `'Step 01 · Recreate'`, `'Match any angle & pose'`, `'Skip'`, `Back`, and `ClayArrowSquircleButton` (`Key('onboarding_recreation_next')`) invoking `onNext`.
- Both render with zero overflow on `360x640` at `1.3x` text scale.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test --no-pub test/widget/onboarding_intro_recreation_test.dart`  
Expected: FAIL with missing widgets.

- [ ] **Step 3: Implement `onboarding_intro_beat.dart` and `onboarding_recreation_beat.dart`**

Ensure both wrap content cleanly inside `SafeArea` + responsive scrolling when vertical space is tight on `360x640`. Use `ClayArchSplit` with `coral` satin gradient (`clayHighlight -> clayBody -> clayLip`) on `OnboardingRecreationBeat` with white contrast typography (`>= 4.5:1`) and white `ClayArrowSquircleButton`.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test --no-pub test/widget/onboarding_intro_recreation_test.dart`  
Expected: PASS (`All tests passed!`).

---

### Task 5: Refine Page 2 (Camera Coach HUD) & Create Page 3 (Social Camera Studio)

**Files:**
- Modify: `lib/features/onboarding/presentation/widgets/onboarding_camera_coach_beat.dart`
- Create: `lib/features/onboarding/presentation/widgets/onboarding_social_beat.dart`
- Test: `test/widget/onboarding_camera_social_test.dart`

**Interfaces:**
- Consumes: `CameraModeBar`, `GhostOpacityDock`, `ClayArchSplit`, `SeamLogoBadge`, `ClayArrowSquircleButton`, `TiltedAvatarCluster`, `ClayStepIndicator`, `ShottiMascot`, `OnboardingShowcaseData.pairs`.
- Produces:
  - Updated `OnboardingCameraCoachBeat` (keeps existing constructor & keys `camera_mode_outline`, `camera_opacity_slider`, `coach_draggable_guide`, step label `'Step 02 · Interactive preview'`, updating top pill chrome to smoked frosted glass capsule, viewfinder `L`-corner brackets, and arched dark frosted shutter dock).
  - `OnboardingSocialBeat({Key? key, required VoidCallback onBack, required VoidCallback onSkip, required VoidCallback onNext})`

- [ ] **Step 1: Write failing widget test for `OnboardingSocialBeat` and updated `OnboardingCameraCoachBeat`**

Assert:
- `OnboardingSocialBeat` renders interactive photo post card (`recreated_floral_portrait.jpg`), vertical clay reaction pills (`Key('social_beat_like_button')`, `Key('social_beat_save_button')`, `Key('social_beat_share_button')`) whose states toggle on tap, `TiltedAvatarCluster` challenge strip, white `ClayArchSplit` with `'Step 03 · Share & Save'`, headline `'Post, like, save & spark challenges'`, and coral `ClayArrowSquircleButton` (`Key('onboarding_social_next')`) invoking `onNext`.
- `OnboardingCameraCoachBeat` keeps all interactive lessons (`Outline`, opacity, drag guide, shutter / `'Done'`) working without overflow on `360x640` at `1.3x`.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test --no-pub test/widget/onboarding_camera_social_test.dart`  
Expected: FAIL with missing `OnboardingSocialBeat`.

- [ ] **Step 3: Implement `onboarding_social_beat.dart` and polish `onboarding_camera_coach_beat.dart`**

Preserve all interactive state transitions and keys in `onboarding_camera_coach_beat.dart`; upgrade its header pill into a smoked translucent bar, add crisp thin rounded white `L`-corner framing brackets inside the viewfinder, and shape its lower shutter deck with a subtle upward frosted curve matching the dark camera reference.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test --no-pub test/widget/onboarding_camera_social_test.dart`  
Expected: PASS (`All tests passed!`).

---

### Task 6: Rework Page 4 (Stacked Ghost-Deck Finale) & Wire 5-Page `OnboardingScreen`

**Files:**
- Modify: `lib/features/onboarding/presentation/widgets/onboarding_finale_beat.dart`
- Modify: `lib/features/onboarding/presentation/onboarding_screen.dart`
- Clean up or retain helper: check whether `onboarding_welcome_beat.dart` / `tactile_3d_button.dart` have any other callers via `batch_search` before deprecating/removing dead files.
- Test: `test/widget/onboarding_screen_test.dart`

**Interfaces:**
- Consumes: `OnboardingIntroBeat`, `OnboardingRecreationBeat`, `OnboardingCameraCoachBeat`, `OnboardingSocialBeat`, `ClaySurface` (`stackedGhostLayers: 2`), `ClayPillButton`, `AuthModalSheet.show`, `OnboardingPreferences`.
- Produces: 5-step `OnboardingScreen` (`_totalSteps = 5`, steps `0..4`) with `PopScope` step-back handling (`_step > 0` steps backward before popping route).

- [ ] **Step 1: Update `test/widget/onboarding_screen_test.dart` to specify all 5 reworked onboarding pages + Sign In + Back + Replay + compact 360x640 scale**

Test assertions:
- First launch renders Page 0 (`'Capture the shot you pictured.'`, `'Get Started'`, `'Already have an account? Sign in'`).
- Walking forward: Page 0 -> Page 1 (`'Match any angle & pose'`, `'Flat-Lays'`) -> Page 2 (`'Step 02 · Interactive preview'`, coach lessons -> `'Done'`) -> Page 3 (`'Post, like, save & spark challenges'`, tap `social_beat_like_button` & `social_beat_save_button`) -> Page 4 (`'Ready for your first shot'`, `'Start Shooting'`, `'Explore Studio Home'`).
- Tapping `'Explore Studio Home'` sets `has_completed_onboarding == true` and navigates to `/home`.
- Tapping `'Already have an account? Sign in'` opens `AuthModalSheet`.
- Compact `360x640` at `1.3x` text scale walks all 5 pages with `tester.takeException() == null`.
- Preserves `'Settings modal exposes Replay onboarding link below Continue as Guest'` test (expecting `'Capture the shot you pictured.'` on Page 0).

- [ ] **Step 2: Run test to verify failures against old 4-beat onboarding**

Run: `flutter test --no-pub test/widget/onboarding_screen_test.dart`  
Expected: FAIL on missing `'Capture the shot you pictured.'` / 5-page elements.

- [ ] **Step 3: Rework `onboarding_finale_beat.dart` and `onboarding_screen.dart`**

- `OnboardingFinaleBeat`: upper `#FFE0F1` blush wash with celebrating `ShottiMascot.state(ShottiPose.actNailedIt)` + confetti (respecting reduced motion) above `ClaySurface(stackedGhostLayers: 2)` containing `'Ready for your first shot'`, 3 trust rows, `ClayPillButton(label: 'Start Shooting', showArrowBadge: true)`, `ClayPillButton(label: 'Explore Studio Home', tone: ClayPillTone.cream)`, and inline `'Sign in or switch account'` `TextButton` calling `onSignIn`.
- `OnboardingScreen`: switches cleanly between steps `0..4` (`OnboardingIntroBeat`, `OnboardingRecreationBeat`, `OnboardingCameraCoachBeat`, `OnboardingSocialBeat`, `OnboardingFinaleBeat`), handles `PopScope(canPop: _step == 0)` to step backward on hardware Back, and opens `AuthModalSheet.show(context)` cleanly for Sign-In triggers.

- [ ] **Step 4: Run all tests, formatting, and full analyzer**

Run:
- `dart format lib/app/theme/app_colors.dart lib/core/widgets/clay lib/features/onboarding test/unit/app_colors_clay_test.dart test/widget`
- `flutter analyze --no-pub`
- `flutter test --no-pub`  
Expected: `No issues found!` and `All tests passed!` across the entire suite.
