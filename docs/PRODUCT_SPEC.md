# Product Specification

## 1. Product summary

**Working codename:** Shotti (not a final brand or trademark check).

**One-line product:** A camera that helps people recreate the photos they love, then lets them save and share the results with people they care about.

**Core problem:** People have a visual reference but struggle to translate it into a camera position, framing, camera angle, or subject pose. Repeated trial-and-error leads to frustration and unnecessary retakes.

**Product promise:** Make it easier to go from “I want a photo like this” to a usable recreation, without needing photography expertise.

## 2. Initial target users

Primary: couples, friends, and solo creators who use saved inspiration photos for poses, travel photos, or social content.

Secondary, after validation: families recreating old photos; fitness progress photography; beginner photographers learning framing; small businesses and homeowners matching product/room angles.

Do not design the first release for every possible photography workflow. Human pose matching, architecture matching, document scanning, and product photography need different assumptions.

## 3. Product principles

1. **Camera first:** the overlay must be helpful before social or AI features exist.
2. **Fast to first success:** allow a user to try the core camera without creating an account.
3. **Local-first privacy:** no silent upload of reference images or live camera frames.
4. **Reference/result pairing:** the core unit of value is the inspiration and the recreation together.
5. **Helpful, not judgmental:** match feedback explains what to adjust; it does not rank a person's body or attractiveness.
6. **Progressive capability:** manual overlay → sensor leveling → approximate framing → on-device human pose guidance.
7. **Portable architecture:** Firebase is the first backend, not a reason to couple all app logic to Firestore.

## 4. Main user stories

- As a user, I can open the camera and test a reference image without creating an account.
- As a user, I can select a reference from my device, preview it over the camera, and adjust opacity, size, and position.
- As a user, I can maintain a local **To-Shoot Queue** of inspiration shots (saved from References, imported from Photos, or shared into Shotti from another app) and access them directly inside the camera.
- As a user, I can share an image or social post link (e.g., from TikTok, Instagram, or Facebook) to Shotti so images become shootable references and post links are saved as Reference Bookmarks ready for a screenshot or photo attachment.
- As a user, I can see grid lines and a level guide while composing the shot.
- As a user, I can capture a photo where only the camera scene is saved, not the translucent overlay.
- As a user, I can compare the result with its reference, retake quickly, and keep the setup available.
- As a user, I can save locally and optionally share/export an image pair.
- As an authenticated user, I can back up selected reference/result pairs and share them privately with friends.
- As a user, I can invite someone to recreate a reference in a challenge and see their submission.
- As a user, I can control who sees my images, block/report users, and delete my data.

## 5. MVP scope

### MVP-A: camera prototype (highest priority)

- Camera permission flow and state handling.
- Front/back camera switching where supported.
- Import a reference using the system photo picker, and switch via an **In-Camera Reference Tray** (`Photos`, `Saved Queue`, `Samples`).
- Adjustable opacity with an accessible control, visible percentage/state, and hold-to-peek live preview.
- Move and scale reference; reset/center, explicit lock/unlock separation (unlocked adjusts guide, locked zooms/focuses camera), and horizontal flip.
- Fit/crop behavior that respects the reference aspect ratio (`Match Ref` ratio option).
- Optional grid and sensor-based horizon/roll indicator.
- Capture, review, retake, and accept flow.
- Capture photo must not contain the overlay.
- Save to device gallery and share a result using native system UI.
- Graceful errors, loading feedback, and empty states.

### MVP-B: connected private gallery

- Firebase Authentication (email/password or provider sign-in selected after setup constraints are verified) with opt-in local-to-cloud backup continuity on sign-up.
- Profile basics and account deletion path.
- Cloud Storage for explicit user-selected uploads; Firestore metadata.
- Personal reference/recreation gallery (`Studio`) and local **To-Shoot Queue** with private-by-default behavior.
- **Share-to-Shotti Reference Inbox:** native OS share receiver bypassing the splash screen to show a lightweight `Added to SHOTTI` confirmation sheet (`image/*` direct import to `Ready to Shoot` or Camera with optional quick-crop for screenshots so `Outline` mode avoids social UI chrome; `text/plain` social URL bookmark handled 100% local-first in MVP—no Meta App Review or backend oEmbed proxy required—supporting explicit `Image received`, `URL received`, `Preview available`, `Preview unavailable`, `Screenshot attached`, and `Post unavailable` states, plus 1-tap `Attach Photo / Screenshot` upgrade).
- Friend requests/invites and friends-only post visibility.
- Reference/result pair post, reactions, and basic comments.
- Security Rules and emulator-based tests before shared features are deployed.

### MVP-C: differentiation and retention

- One-to-one and group recreation challenges.
- Shareable comparison cards and challenge-entry gallery.
- Optional streaks that tolerate missed days and can be turned off.
- Weekly inspiration prompt and personal memory recap.
- Basic push notifications with user preferences/quiet hours.

## 6. Explicitly deferred

Do not build these in MVP-A:

- Automated body pose matching, pose scores, or arrow recommendations based on ML.
- Automatic capture when pose is matched.
- General arbitrary-scene perspective matching.
- Group chat or full direct messaging.
- Public Explore feed and creator ranking systems.
- Video recreation, filters, advanced collage editor, monetization, subscriptions, advertising.
- Cross-device live camera collaboration.

These are future opportunities, gated by core camera usability and user validation.

## 7. Main screens and navigation

Use **Option A (`3 + Camera` + Account Sheet)** — a clean, non-swipeable bottom dock where every tab directly serves `Reference → Recreation`:

- **Studio (`/studio` — Default Home Workbench):** Primary **`Pick Reference & Shoot`** action, **`Resume Last Setup`** (or **`Try a Sample`** for first-run), horizontal **`Ready to Shoot`** queue (`To-Shoot Queue` + Reference Bookmarks), and **`Your Recreations`** 2-column `Reference → Take` pair archive. Never fabricates follower counts, view counts, or demo social posts inside the user's archive.
- **References (`/references`):** Unified searchable Reference Book (consolidating discovery and search; no Tinder swipe deck or hidden `/search` route). Category filters, `+ Import`, framing recipe tips, `Save to To-Shoot Queue`, and `Shoot in Camera`.
- **Camera (`/capture`):** Elevated central primary action opening the Reference Viewfinder.
- **Together (`/together`):** Consolidated social & prompt space with two segments (`Prompts` for weekly/group recreation challenges created from real photos, and `Friends` for private invite-only friend pairs and `"Recreate this ref"` sends).
- **Account & Settings (Top-Right Avatar Pill on Studio):** Local-first privacy status, Firebase sign-in/cloud sync, opt-in *"Launch directly to Camera"* preference, and *"Replay onboarding"*.

Avoid overcrowding the bottom bar or introducing horizontal tab-swipe physics that conflict with in-screen comparison sliders.

## 8. Camera-screen specification

The viewfinder is full-screen and dark (`#0E0E11`), prioritizing the image. Controls sit in legible, high-contrast surfaces without covering key subject areas unnecessarily.

- Top instrument bar: close/back, frame ratio (`Auto / Match Ref`, `3:4`, `4:5`, `9:16`, `Full`), timer, grid/level toggles, flash, and camera flip — surfaced cleanly without hiding core guide tools behind a hamburger menu.
- Main viewfinder: live preview, ghost/outline/split overlay, optional third/grid lines, level indicator.
- Guide control bar (above shutter when a reference is active): mode switcher (`Ghost`, `Outline`, `Split`, `Off`) + inline opacity slider with `%` readout and **hold-to-peek-live** visibility eye toggle.
- Active reference strip (contextual top-left): `Lock/Unlock` (clearly separating guide adjustment from camera focus/zoom gestures), `Mirror`, `Match Frame Ratio`, and `Reset`. No accidental drag-to-delete drop zones.
- Bottom shutter deck: **left** `Reference Slot` (opens the **In-Camera Reference Tray** with `Photos`, `Saved Queue`, and `Samples` tabs), **center** large `Shutter`, **right** `Session Last Take` thumbnail (opens Review). **Do not place a live color-filter carousel around the shutter.**
- Busy state: show capture progress; disable duplicate shutter presses.
- Error state: explain camera denial/unavailability and provide a system-settings path when available.
- On capture: preserve the selected reference and overlay setup so retakes and multi-take sessions are immediate.

Do not show all advanced controls at once. Keep the shutter, reference slot, and guide controls immediately reachable without burying alignment tools.

## 9. Review and comparison screen

- Default to **Split Wipe** (draggable before/after curtain), with quick mode toggle to **Side by Side**, **Recreation**, and **Reference**.
- Primary actions: **Retake**, **Save Pair** (saves clean photo to device + `Reference → Take` pair to local Studio).
- Post-save continuation: transition cleanly to **Done (Studio)**, **Shoot Another**, and **Share / Export Diptych**.
- Optional **Tone** filter drawer stays collapsed as a secondary utility so post-capture grading never competes with framing comparison.
- **Export comparison** is an explicit action that renders the reference and recreation into a combined diptych image.
- Do not claim an AI match score exists in the manual MVP. If a future match indicator is added, explain it as an estimate and expose a non-score alternative.

## 10. Social interaction

The signature social loop is **Recreation Challenge**: send a reference, let one or more people recreate it, and preserve everyone's result together.

Start with private/friend spaces. Public content discovery should only follow moderation, reporting, blocking, safety tooling, and privacy review. Avoid engagement mechanics that punish users for not posting every day.

## 11. Success criteria for MVP-A

Test with 10–15 target users as exploratory usability research. Observe:

- Can first-time users import a reference and understand the overlay without help?
- Can they adjust opacity/position and capture successfully?
- Does the resulting photo stay clean, without the overlay burned into it?
- Do permission denial and app interruption recover safely?
- Does the overlay reduce confusion or unnecessary retakes compared with their normal process?
- Can users describe how they would save or share the pair?

Treat these sessions as directional, not statistically representative. Do not set arbitrary retention goals before the first real user data exists.
