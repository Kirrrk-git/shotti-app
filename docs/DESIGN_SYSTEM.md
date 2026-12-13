# Design System and HCI Requirements

## 1. Visual direction

**Direction:** **"Shotti Blush Studio"** — an icon-matched pastel editorial photography studio grounded directly in `assets/brand/shotti_app_icon.png`. It blends the icon's **rich satin pink `S`** (`#FA3C86` / `#F82F7C` / `#E11162`), **soft light-pink blush** (`#FFE0F1` / `#FFF0F7`), and **warm brown-berry winking-eyes ink** (`#3B0B24` / `#2E131B`) over a sunlit porcelain-cream canvas (`#FFFBF7`) with **subtle, calm rich-pastel gradient washes** (blush-rose, warm peach-cream, petal-mist). Camera and Review routes switch strictly to neutral carbon charcoal (`#0E0E11`) so live photographs and skin tones stay color-accurate.

The experience should feel easy on the eye, playful yet calm, tactile, and unmistakably built for `Reference → Recreation` — not like a generic admin template, dating swipe deck, or Instagram/TikTok clone.

**Strict visual bans:**
- No stray off-brand purple (`#6B3EC7`), Tinder scarlet/yellow/magenta, or cold pure-black/gray UI chrome.
- No continuous idle GPU-draining background gradient animation loops on browse screens; keep pastel washes static or transition-only.
- No excessive glassmorphism everywhere, unnecessary card nesting, dense vanity metrics (`Followers`, `2.2K` views, `12.3k` likes), or animations that interrupt capturing.

## 2. Icon-Matched "Shotti Blush Studio" colour tokens & psychology

**Colour psychology rationale:**
- **Rich Satin Pink (`#FA3C86` / `#F82F7C` / `#E11162`, AA text-safe `#C41659` / `#A3193F`)**: Directly sampled from the 3D `S` mark in `assets/brand/shotti_app_icon.png` — playful, affectionate, tactile brand energy for primary controls, active rings, and brand accents.
- **Soft Light-Pink Blush & Pastel Washes (`#FFE0F1` / `#FFF0F7` / `#FFE4D1`)**: Directly sampled from the icon backdrop and onboarding atmosphere — gentle, airy warmth that makes browse screens approachable and easy on the eyes without competing with photographs.
- **Warm Brown-Berry Eyes Ink (`#3B0B24` / `#2E131B` / `#6B4C56`)**: Directly sampled from the icon's winking eyes — rich warm espresso-berry ink for display headlines, body text, and mascot contrast instead of harsh cold black or generic gray.
- **Golden Marigold (`#FFB046`)**: Playful golden-hour sparks, lighting tips, and optional opt-in weekly rhythm highlights.
- **Mint Teal (`#0F7A6F` / `#35D6C0`)**: Calm steadiness, horizon-level lock, and verified local/cloud saves.
- **Sunlit Porcelain Cream (`#FFFBF7` / `#FFFFFF`)**: Neutral warm gallery backdrop that keeps user photographs clean and un-tinted.
- **Neutral Carbon Charcoal (`#0E0E11`)**: Colour-neutral dark camera viewfinder preserving contrast around white controls and live framing guides.

| Token | Value | Use |
|---|---|---|
| Background | `#FFFBF7` | Main app canvas, sunlit porcelain-cream (every browse screen) |
| Surface | `#FFFFFF` | Primary sheet/card surface |
| Surface soft | `#FFF0F7` / `#FBF0EA` | Soft light-pink blush and warm peach-cream panels and chips |
| Pastel wash top | `#FFE0F1` | Subtle static radial pastel wash behind headers/hero zones |
| Pastel wash warm | `#FFE8D8` | Soft warm peach secondary ambient wash (static, easy on the eyes) |
| Primary tint | `#FFE0F1` | Soft blush active callouts, icon halos & badges |
| Rose tint | `#FFEAF0` | Affection & bonding highlights |
| Warning tint | `#FFF1DC` | Warm marigold tips & opt-in prompt chips |
| Divider | `#EFE0DA` | Subtle warm rose-sand boundaries |
| Text primary (Eyes Ink) | `#2E131B` / `#3B0B24` | Primary brown-berry espresso ink (WCAG AAA on `#FFFBF7` & `#FFFFFF`) |
| Text secondary | `#6B4C56` | Helper warm cocoa-berry text (WCAG AA on `#FFFBF7`) |
| Text muted | `#7D5F69` | Tertiary warm taupe-rose captions (WCAG AA >= 4.5:1 on `#FFFBF7`) |
| Primary (AA text/button) | `#C41659` / `#C92450` | AA-safe satin pink for white-text buttons & small text links (>= 4.5:1) |
| Primary pressed / lip | `#A3193F` / `#E11162` | Pressed/focused state & tactile 3D lip |
| Satin Pink (`clayHighlight` / `clayBody`) | `#FA3C86` / `#F82F7C` | Rich icon-matched satin pink for non-text icons, rings, gradients, and dark HUD accents (never use for small text on light backgrounds) |
| Marigold (`sunbeam`) | `#FFB046` | Playful golden-hour sparks, lighting cues, dark HUD accents |
| Blush | `#FFA8C8` | Mascot cheeks & soft shutter accents |
| Success | `#0F7A6F` | Saved/complete state (5.06:1 on bg) |
| Studio mint | `#35D6C0` | Dark camera HUD level & alignment lock |
| Warning | `#8C4D00` | Warning text on marigold-tinted surfaces (5.94:1 on `#FFF1DC`) |
| Error | `#BA2D25` | Errors and destructive warnings (5.70:1 on bg) |
| Mascot tokens | `#FA3C86` / `#F82F7C` / `#E11162` / `#FFF3F8` / `#FFB6D4` / `#3B0B24` | `mascotHighlight`, `mascotBody`, `mascotShadow`, `mascotFaceplate`, `mascotShutter`, `mascotInk` |
| Camera background | `#0E0E11` | Neutral dark camera route/viewfinder outside preview |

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
- Primary typeface: bundled `PlusJakartaSans` for clean human warmth and geometric clarity; pair with bundled `JetBrainsMono` (`tabularFigures`) exclusively for optical/camera telemetry (`35%`, `3:4`, `0.0°`, `3s`). Do not rely on internet font fetches or keep unused font families (e.g., unused `Nunito` assets should be removed).
- Use a single consistent button and card grammar (`AppButton` / unified satin-pink pills) across browse screens rather than mixing conflicting button systems.
- Use sentence case. Prefer concise action labels (“Shoot Reference”, “Use photo”, “Retake”, “Adjust opacity”) over vague labels (“Done”, “Okay”) when context is not obvious.

## 4. Shape, spacing, motion

- Base spacing unit: 4 logical pixels; main page paddings usually 20–24 px.
- Use 8/12/16/20/24/32 px increments intentionally.
- Buttons and controls: comfortable height, minimum touch target 48 logical px on Android and 44 pt on iOS.
- Use 12–20 px corner radii according to component hierarchy. Avoid making every component a pill.
- Use motion primarily for state transitions (fade in/out guide, selection feedback, success check). Keep most transitions around 150–250 ms and respect reduced-motion preferences.
- Haptics are optional and limited to shutter/capture completion where supported; do not make them mandatory.

## 5. Navigation and information architecture

Use **Option A (`3 + Camera` + Account Sheet)**:
- **Studio (`/studio`)**: Default workbench with `Pick Reference & Shoot`, `Resume Last Setup` (or `Try a Sample`), `Ready to Shoot` queue, and `Your Recreations` pair archive.
- **References (`/references`)**: Unified Reference Book with search, context categories, `+ Import`, and `Save to To-Shoot Queue`.
- **Camera (`/capture`)**: Elevated central primary action opening the Reference Viewfinder.
- **Together (`/together`)**: Consolidated `Prompts` (weekly & group challenges created from real photos) and private `Friends` recreation circle.
- **Account & Settings (Top-Right Avatar Pill on Studio)**: Local privacy status, sign-in/cloud sync, preferences (including opt-in *"Launch directly to Camera"*), and *"Replay guide"*.

Do not use horizontal tab-swipe paging on the main shell (prevents gesture conflicts with comparison curtains and horizontal strips).

## 6. Key screens and composition

### Studio (Home Workbench)

- Calm `#FFFBF7` canvas with subtle static light-pink pastel atmospheric wash.
- Clean `shotti` header + top-right Account/Sync pill (no fake greetings or unread notification dots).
- High-emphasis **`Pick Reference & Shoot`** action + **`Resume Last Setup`** or **`Try a Sample`**.
- **`Ready to Shoot`** horizontal filmstrip (To-Shoot Queue & shared reference bookmarks).
- **`Your Recreations`** 2-column grid of real user `Reference → Take` pairs with explicit `REF`/`SHOT` affordance — never padded with demo posts or fake view/follower counts.

### References (Unified Reference Book)

- Header `"References"` + **`+ Import`** pill.
- Search bar + single-row context chips (`All`, `Portraits`, `Couples`, `Cafés`, `Travel`, `Angles`, `Saved`).
- Clean photography masonry showing framing tags (`3:4 · Backlight`), without Tinder swipe physics or fake like counts.
- Tapping any reference opens a Recipe Sheet with 1–2 framing cues, **`Shoot in Camera`**, and **`Save to To-Shoot Queue`**.

### Camera / viewfinder

- Dark (`#0E0E11`), full-bleed preview that can auto-match the active reference's aspect ratio (`Match Ref`).
- Top instrument bar: close, frame ratio, timer, grid/level, flash, flip lens — no hamburger menu hiding core guide controls.
- Default overlay opacity around 35%, configurable (`10%–100%`) with visible `%` readout and **hold-to-peek-live** eye toggle.
- Explicit `Lock/Unlock` separation: unlocked drags/scales the guide; locked lets touches pass cleanly to focus, exposure, and camera zoom. No accidental drag-to-delete drop target.
- Guide mode rail above shutter (`Ghost · Outline · Split · Off`).
- Bottom shutter deck: **left** `Reference Slot` (opens **In-Camera Reference Tray**: `Photos`, `Saved Queue`, `Samples`), **center** prominent `Shutter`, **right** `Session Last Take`. Never place a color-filter carousel around the shutter.

### Review / compare

- Default to **Split Wipe** (draggable before/after curtain) with quick mode toggle (`Split | Side by Side | Photo`).
- Make **`Retake`** and **`Save Pair`** the two clearest decisions, transitioning cleanly post-save to **`Done (Studio)`**, **`Shoot Another`**, and **`Share / Export Diptych`**.
- Keep optional `Tone` filters collapsed as a secondary drawer.
- `Export comparison` remains an explicit action so normal captures never burn in the overlay.

### Together (Prompts & Private Circle)

- A recreation post always indicates clearly which image is `REF` and which is `SHOT` (preserving `RecreationReferenceStage` with crisp `REF`/`SHOT` micro-tag) plus 1-tap **`Recreate this ref`**.
- Keep privacy/visibility near the share action, not hidden several screens away.
- Zero public follower counts, view counts, or algorithmic clout metrics.
- Friendly, honest empty states with a direct next action (`"Invite a close friend to shoot together"`, `"Pick a prompt to shoot"`).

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
