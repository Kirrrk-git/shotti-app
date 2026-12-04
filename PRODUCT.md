# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Mobile photographers, casual creators, and friends who want to frame, compose, and recreate reference photographs cleanly using their phone camera.

## Product Purpose

Shotti guides real-time camera recreation by floating a translucent reference guide above the live viewfinder, followed by focused split-wipe comparison review, personal recreation history, friend feeds, and photography challenges.

## Positioning

Local-first, capture-clean recreation camera: translucent ghost/outline overlays help align composition in the viewfinder without ever polluting the saved photograph, and shared collages or cloud backups happen only when explicitly triggered.

## Operating Context

One-handed portrait photography indoors and outdoors in bright light (warm light paper studio screens) transitioning cleanly into low-distraction dark camera sessions (`cameraDarkTheme`), scaling from compact phones (`375px`–`430px`) to tablets and foldables (`>= 600px` / `>= 720px`).

## Capabilities and Constraints

- Capture invariant: `CameraPreview` saves only the raw camera sensor capture; the overlay is strictly a UI layer unless the user triggers an explicit comparison export.
- Privacy invariant: local-first processing; never silently upload live camera frames or references; strip location metadata on shared exports by default.
- Pose guidance constraint: optional on-device alignment coaching shows transparent readiness states based on measurable criteria and never claims alignment is "perfect."
- Architecture: Flutter (`flutter_riverpod`, `go_router`, `camera`, `sensors_plus`, `google_mlkit_pose_detection`, `sqflite`) targeting Android and iOS first.

## Brand Commitments

- **Name & Identity:** `Shotti` (`shotti_app`) following the canonical `"Heartbeat"` palette and rules in `docs/DESIGN_SYSTEM.md` alongside `.taste-skill/direction.json`.
- **Mascot Discipline:** Coral `Shotti Buddy` character (`tool/mascot/build_mascot.py`, `assets/mascot/svg/`) limited to at most one mascot per screen, calm tactile states, and zero ambient infinite loops.
- **Typography:** `Plus Jakarta Sans` UI display/body family paired with `JetBrains Mono` (`tabularFigures`) for photographic telemetry and opacity/aspect readouts.

## Evidence on Hand

- Canonical system tokens and HCI rules: `docs/DESIGN_SYSTEM.md`
- Phased product roadmap: `docs/MASTERPLAN.md`
- Accessibility and camera invariants: `.agents/rules/ux_accessibility.md`, `.agents/rules/camera_media.md`
- Real local showcase reference assets (`assets/`) and 26 SVG mascot states (`assets/mascot/svg/`)
- No fabricated customer reviews, user counts, or testimonials are permitted anywhere in the UI.

## Product Principles

1. Camera and reference-overlay reliability come first.
2. Clear capture, review, and retake workflow with reversible actions.
3. Local-first privacy and transparent data boundaries.
4. Tactile precision over decoration: motion communicates state and spatial continuity without delaying capture.
5. Honest guidance without false perfection claims.

## Accessibility & Inclusion

- Minimum touch targets: `48dp` logical pixels on Android and `44pt` on iOS across all interactive controls, mode bars, tabs, and icon buttons.
- Contrast: WCAG 2.1 AA minimum (`4.5:1` body text, `3:1` large text and non-text UI controls) verified across light paper surfaces and dark camera overlays.
- Motion and scaling: strict respect for `MediaQuery.disableAnimations` (`AppMotion.reduceMotion`) and dynamic `textScalerOf` without clipped labels or fixed-height overflow.
- Semantics: explicit accessible labels, selected states on custom tab bars, tooltips on icon controls, and zero gesture-only required actions.
