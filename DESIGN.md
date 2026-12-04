---
name: Shotti
description: Warm editorial photography studio paired with a matte-black recreation viewfinder.
colors:
  heartbeat-rose: "#C92450"
  heartbeat-rose-pressed: "#A3193F"
  coral-vibrant: "#FF4D79"
  studio-mint: "#35D6C0"
  deep-emerald: "#0F7A6F"
  sunbeam-amber: "#FFB046"
  sunlit-cream: "#FFFBF7"
  pure-white: "#FFFFFF"
  rose-linen: "#FBF0EA"
  blush-wash: "#FFEAF0"
  studio-paper: "#FAF6F0"
  warm-hairline: "#E9DDD6"
  plum-espresso: "#23181C"
  plum-cocoa: "#615157"
  plum-muted: "#736268"
  matte-charcoal: "#0E0E11"
  camera-slate: "#18171B"
  camera-elevated: "#242228"
  camera-divider: "#343038"
typography:
  display:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "34px"
    fontWeight: 800
    lineHeight: 1.12
    letterSpacing: "-0.8px"
  headline:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "21px"
    fontWeight: 700
    lineHeight: 1.28
    letterSpacing: "-0.35px"
  title:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.35
    letterSpacing: "-0.15px"
  body:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
    letterSpacing: "0.1px"
  label:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "0.1px"
  mono:
    fontFamily: "JetBrains Mono, monospace"
    fontSize: "11.5px"
    fontWeight: 500
    lineHeight: 1.3
    fontFeature: "tabular-nums"
rounded:
  sm: "8px"
  md: "16px"
  lg: "24px"
  full: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  base: "16px"
  lg: "20px"
  xl: "24px"
  "2xl": "32px"
components:
  button-primary:
    backgroundColor: "{colors.heartbeat-rose}"
    textColor: "{colors.pure-white}"
    rounded: "{rounded.md}"
    padding: "14px 20px"
    height: "48px"
  button-primary-hover:
    backgroundColor: "{colors.heartbeat-rose-pressed}"
  button-secondary:
    backgroundColor: "{colors.rose-linen}"
    textColor: "{colors.plum-espresso}"
    rounded: "{rounded.md}"
    padding: "14px 20px"
    height: "48px"
  button-outlined:
    backgroundColor: "{colors.pure-white}"
    textColor: "{colors.plum-espresso}"
    rounded: "{rounded.md}"
    padding: "14px 20px"
    height: "48px"
  search-field:
    backgroundColor: "{colors.rose-linen}"
    textColor: "{colors.plum-espresso}"
    rounded: "{rounded.md}"
    padding: "12px 16px"
    height: "48px"
  card-surface:
    backgroundColor: "{colors.pure-white}"
    textColor: "{colors.plum-espresso}"
    rounded: "{rounded.md}"
    padding: "16px"
  bottom-nav-bar:
    backgroundColor: "{colors.pure-white}"
    textColor: "{colors.plum-espresso}"
    topRadius: "20px"
    height: "74px"
---

# Design System: Shotti

## Overview

**Creative North Star: "The Sunlit Contact Sheet"**

Shotti separates browsing from shooting with deliberate temperature and contrast. Outside the camera, photography lives on a warm, sunlit cream paper canvas framed by quiet espresso ink and crisp hairline borders, letting real reference photography carry the visual weight. Once the user enters the shutter flow, the chrome flips to matte darkroom charcoal so nothing competes with exposure, composition, or translucent ghost edges.

Motion is crisp, bounded, and tactile rather than decorative. Controls respond within 110ms–240ms using decisive exponential deceleration curves (`Cubic(0.16, 1.0, 0.3, 1.0)`), never delaying a capture or repeating idle ambient loops on browsing surfaces. Interactive affordances keep visible labels and generous 48dp touch targets for reliable one-handed outdoor framing.

- **Key Characteristics:**
  - Dual-environment split: daylight warm cream paper for discovery (`sunlit-cream`) and distraction-free matte charcoal (`matte-charcoal`) scoped strictly to camera and review.
  - Photography-first restraint: no decorative bento metric cards, unrequested badges, or ambient looping glows competing with user images.
  - Warm coral-rose brand signature (`heartbeat-rose`) paired with studio mint (`studio-mint`) for normal live-capture clarity.
  - Tabular monospace optical telemetry (`JetBrains Mono`) reserved strictly for opacity percentages, tilt angles, timers, and aspect ratios.

## Colors

Warm neutral light surfaces pair with a high-contrast heartbeat rose accent, mint readiness accents on dark viewfinders, and warm espresso neutrals.

### Primary
- **Heartbeat Rose** (`{colors.heartbeat-rose}`): Primary actions, active bottom dock items, save/shoot CTAs, and active tab underlines on light paper.
- **Heartbeat Rose Pressed** (`{colors.heartbeat-rose-pressed}`): Pressed state fill for primary buttons and high-emphasis controls.
- **Vibrant Coral** (`{colors.coral-vibrant}`): Guide-active shutter ring accents, ghost/outline active sliders, and high-visibility highlights on dark camera surfaces.

### Secondary
- **Studio Mint** (`{colors.studio-mint}`): Live free-shoot shutter accents, horizon-level lock feedback, and ready viewfinder cues on dark surfaces.
- **Deep Emerald** (`{colors.deep-emerald}`): High-contrast success text, cloud backup confirmation, and completion states on light surfaces.
- **Sunbeam Amber** (`{colors.sunbeam-amber}`): Active flash/timer warning glyphs and level-hold indicators on dark viewfinder pills.

### Neutral
- **Sunlit Cream** (`{colors.sunlit-cream}`): Default scaffold paper across Home, Explore, Friends, Challenges, and Profile.
- **Pure White** (`{colors.pure-white}`): Primary elevated card and dialog surfaces over cream paper.
- **Rose Linen** (`{colors.rose-linen}`): Recessed control fills, input fields, and secondary chips without harsh drop shadows.
- **Warm Hairline** (`{colors.warm-hairline}`): Crisp 1px card boundaries separating cards cleanly from background paper.
- **Plum Espresso** (`{colors.plum-espresso}`): High-contrast primary headings and body copy on light paper.
- **Plum Cocoa** (`{colors.plum-cocoa}`): Secondary subtitles and metadata with WCAG AA contrast on both white and sunlit cream.
- **Matte Charcoal** (`{colors.matte-charcoal}`): Scoped camera viewfinder and post-capture review studio backdrop.

### Named Rules
**The Heartbeat Restraint Rule.** Keep vibrant rose accents focused on primary actions, active navigation indicators, and guide-active controls (`<= 10%` of viewport ink) so reference photography stays dominant.
**The Darkroom Switch Rule.** Reserve dark surfaces strictly for active viewfinder (`cameraScreen`) and post-capture `ReviewScreen` routes; never leak violet legacy washes or moody dark cards into daylight tabs.

## Typography

**Display Font:** `Plus Jakarta Sans` (bundled TTF weights 400–800)
**Body Font:** `Plus Jakarta Sans`
**Label/Mono Font:** `JetBrains Mono` (reserved strictly for optical telemetry and tabular numbers)

**Character:** Geometric, friendly humanism with tight display tracking (`-0.8px` on display titles) that sits cleanly beside documentary tabular monospace readouts.

### Hierarchy
- **Display** (`800`, `34px` / `28px`, `1.12`–`1.16` line-height): Welcome hero titles and signature studio headlines.
- **Headline** (`700`, `24px` / `21px` / `18px`, `1.22`–`1.32` line-height): Top screen headers and sheet section titles.
- **Title** (`700` / `600`, `16px` / `15px` / `13px`, `1.35` line-height): Card titles, tab strip labels, and button text.
- **Body** (`400`, `16px` / `14px` / `12.5px`, `1.4`–`1.5` line-height): Body copy, empty-state explanations, and challenge tips.
- **Label** (`600` / `500`, `12px` / `11px`, `0.1px`–`0.15px` tracking): Compact badge labels and metadata captions.
- **Mono Telemetry** (`500`, `11.5px`, `tabular-nums`): Ratio pills, opacity readouts, countdowns, and alignment angles.

### Named Rules
**The Tabular Telemetry Rule.** Every changing numeric readout (`opacity %`, countdowns, streak counts, recreation tallies, tile like counts) uses `fontFeatures: [FontFeature.tabularFigures()]` so digits never jitter horizontally.

## Layout

Spacing adheres to a strict `4px` base grid (`4px`, `8px`, `12px`, `16px`, `20px`, `24px`, `32px`), with `20px` horizontal screen gutters on mobile and `112dp` bottom clearance above the floating navigation dock. Layouts adapt fluidly from compact phones (`< 600px`) into constrained editorial sheets (`maxWidth: 840px`) and left navigation rails (`>= 720px`) with responsive grid column counts rather than stretched phone layouts.

## Elevation & Depth

Daylight screens use crisp `1px` warm hairline borders (`warm-hairline`) and tonal cream-vs-white contrast (`sunlit-cream` canvas vs `pure-white` cards) instead of heavy drop shadows. Only the persistent bottom navigation bar uses a soft upward ambient shadow above its notched white surface so scrolled photographs pass cleanly behind the bar and center FAB cradle.

### Named Rules
**The Bordered Paper Rule.** Light-mode cards sit flush on cream paper with a `1px` `warm-hairline` stroke and zero blur-shadow blurble unless floating above content.

## Shapes

Quiet continuous rounding anchors the editorial feel: `8px` (`sm`) for small chips and tags, `16px` (`md`) for buttons, cards, and inputs, `24px` (`lg`) for modal sheets and comparison frames, and `999px` (`full`) for capsule pills, toggle bars, and circular shutter/action controls.

## Components

Controls combine tactile spring press feedback (`0.97` scale on standard buttons, `0.92` on compact icon controls) with unambiguous labels and >=48dp interactive hit boxes.

### Buttons
- **Shape:** Rounded rectangle (`16px` radius) with minimum height `48px`.
- **Primary:** Heartbeat rose fill (`#C92450`) with crisp white semibold label (`15px`) and dark rose pressed state (`#A3193F`).
- **Press & Focus:** Tactile scale to `0.97` (`110ms`) via non-competing pointer listener without intercepting native InkWell focus rings or screen-reader semantics.
- **Secondary / Outlined:** Rose linen fill (`#FBF0EA`) or pure white outlined button (`1.2px` divider border) for reversible or alternate actions (`Retake`).

### Chips
- **Style:** Pill capsule (`999px` radius) or compact soft rectangle (`10px`–`12px` radius) padded inside >=48dp accessible hit zones.
- **State:** Active selection uses `plush-espresso` or `heartbeat-rose` fill with high-contrast white ink; unselected uses `rose-linen`.

### Cards / Containers
- **Corner Style:** `16px`–`22px` continuous radius (`18px` on masonry photo tiles).
- **Background:** `pure-white` (`#FFFFFF`) over `sunlit-cream` (`#FFFBF7`).
- **Border:** `1px` solid `warm-hairline` (`#E9DDD6`).
- **Internal Padding:** `16px` standard (`14px`–`20px` depending on density).

### Inputs / Fields
- **Style:** `rose-linen` filled (`#FBF0EA`), `1px` divider border, `16px` radius, `16px` horizontal / `12px` vertical padding.
- **Focus:** `1.5px` `heartbeat-rose` outline (`#C92450`).
- **Error:** `1px` deep terracotta error border (`#BA2D25`).

### Navigation
- **Mobile Dock:** Full-width opaque pure-white notched bar (`74px` base height, `20px` top corners, smooth U-shaped center cradle) with a centered Coral-Berry capture FAB (`58x58px`) and labeled destinations (`Home`, `Explore`, `Friends`, `Profile`).
- **Tablet / Landscape Rail (`>= 720px`):** Vertical left studio rail housing logo header, prominent Shoot CTA, and labeled destinations.

### Ghost Viewfinder & Mode Rail
Matte dark studio chrome (`#0E0E11`) framing the rounded live camera card, tactile sliding `Normal` / `Ghost` / `Outline` mode rail accented in `studio-mint` or `coral-vibrant`, vertical opacity scrubber dock (`48dp` eye toggle + slider), and concentric shutter ring.

## Do's and Don'ts

### Do:
- **Do** enforce `48dp` minimum hit targets on every icon button, header pill, tab item, and mode switch (using invisible `ConstrainedBox` hit areas if visuals stay compact).
- **Do** guard every animation curve and duration with `AppMotion.resolveDuration(context, ...)` (`<= 250ms` for interactive state changes) and honor `MediaQuery.disableAnimations`.
- **Do** wrap primary photography grids and studio lists in responsive max-width constraints (`840px`) and adaptive columns on viewports `>= 600px`.

### Don't:
- **Don't** bake ghost reference overlays into `takePicture()` captures or upload frames without explicit user consent.
- **Don't** use `Curves.easeIn` on transitions/exits, hardcode un-tokenized hex colors inside screens, or wrap buttons in a `GestureDetector` that blocks taps.
- **Don't** hardcode fixed heights (`height: 36`, `height: 174`) on text-containing chips or rows that clip under `1.3x+` font scaling.
