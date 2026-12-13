# Agent Masterplan — Implement in Verified Phases

## Agent contract

Do not implement the entire product in one pass. Complete the currently authorized phase, run its tests, report what passed/failed, and wait for the next instruction if a phase boundary is reached. This document is both the implementation order and acceptance checklist.

If this pack is attached to an existing project, inspect first and preserve existing user work. If no Flutter project exists, scaffold with the currently installed stable Flutter SDK. Do not assume directory names, package versions, Firebase IDs, or provisioning have already been completed.

## Phase 0 — Workspace audit and implementation plan

### Tasks

1. Inspect project tree, `pubspec.yaml`, Android/iOS targets, Flutter/Dart versions, Git status, assets, and any existing tests.
2. Run `flutter doctor -v` and `flutter analyze` if a Flutter project already exists.
3. Identify whether Firebase is configured, without printing secrets or private config contents into the response.
4. Compare the current project to this plan; record necessary deltas instead of overwriting it.
5. Produce a short file-by-file plan and highlight missing SDKs, physical-device constraints, and any package incompatibility.

### Acceptance criteria

- Existing changes are preserved.
- Agent reports installed SDK, project state, and blockers accurately.
- No product feature is silently implemented during this audit.

## Phase 1 — App shell and visual foundation

### Tasks

1. Establish or preserve Flutter app entrypoint.
2. Configure Material 3 theme and the starter tokens in `DESIGN_SYSTEM.md`.
3. Add Riverpod and `go_router` only if the project doesn't already use suitable equivalents.
4. Create a minimal app shell and navigation for Home, Explore, Friends/Challenges, Profile, and a prominent Capture action (adapt if small-screen UX is cramped).
5. Create reusable components: primary/secondary button, section header, empty state, loading/error surface, and accessible icon button.
6. Keep placeholder screens visually intentional and clearly marked as not implemented; do not simulate working backend data.
7. Add an app-level error/logging approach that does not expose private data.

### Acceptance criteria

- App compiles and launches on the selected Android target.
- Theme and navigation look intentional at compact and large screen widths.
- `flutter analyze` and widget tests pass.
- No dead/inert control is presented as if it works; unavailable actions are disabled or clearly labeled.

## Phase 2 — Camera proof of concept (highest product priority)

### Tasks

1. Add and configure the official `camera` plugin, image picker, and local path dependencies.
2. Implement camera permission, initialization/loading, camera selection, preview rendering, and error/retry states.
3. Add reference image import. Show a preview/thumbnail and allow replacing the reference.
4. Implement ghost overlay as a separate UI layer above `CameraPreview`.
5. Add opacity control, drag positioning, scale gestures or explicit resize control, reset/center, lock/unlock, and optional horizontal flip of the reference.
6. Model overlay geometry with normalized positions/scales and handle aspect ratio/crop accurately.
7. Add grid toggle and sensor-based level indicator if reliable on the test device.
8. Capture with `CameraController.takePicture()` and verify that the captured file does not contain the overlay.
9. Implement review, Retake, Use photo, saving to Photos, and native sharing.
10. Correctly handle app lifecycle pause/resume, rapid shutter presses, switching cameras, and controller disposal.

### Acceptance criteria

- Reference can be imported, positioned, scaled, made more/less transparent, hidden temporarily, and reset.
- The overlay is never burned into the normal capture result.
- Repeated retakes preserve reference and overlay setup.
- Unsupported image/permission/camera failures produce actionable UI.
- No unbounded image-stream loop or expensive frame processing is introduced.
- Camera tested on a real Android device where possible; iOS limitations are recorded until tested on iOS.
- Tests cover overlay transform math/state and camera state transitions via fakes where possible.

## Phase 3 — UX polish and prototype validation

### Tasks

1. Check first-time flow without account creation.
2. Add “Try a sample” using original/licensed demo images, and a clear system-picker path.
3. Check small and tall screens, system text scaling, semantics, and contrast.
4. Add sensible haptic feedback only for shutter/capture completion if available.
5. Test no camera permission, no photo selected, bad import, user cancels, app background/resume, capture exception, and save/share failure.
6. Create a lightweight manual test checklist and observe 10–15 target users if feasible.

### Acceptance criteria

- New user can complete a reference capture without instructions in an exploratory test.
- Key actions have visible feedback and do not depend only on gestures.
- No known critical capture, privacy, or lifecycle failure remains unresolved.

## Phase 4 — Local persistence (only if guest flow requires it)

### Tasks

1. Decide whether the local gallery needs SQLite based on the actual scope. If yes, implement a small local DB (e.g., `sqflite`) for metadata and app-owned paths for files.
2. Persist local reference/result pairs and overlay setup snapshots.
3. Handle file lifecycle, missing files, storage quota, duplicate imports, and deletion.
4. Keep file bytes out of preferences and metadata DB records.

### Acceptance criteria

- App restarts without corrupting saved local pairs.
- Deleting a pair handles both metadata and owned files safely.
- Local data remains usable with no network connection.

## Phase 5 — Firebase foundation

### Tasks

1. Confirm a Firebase dev project and run FlutterFire configuration for Android/iOS.
2. Add Firebase initialization and environment-aware configuration without breaking core camera behavior.
3. Implement authentication entry points and account-state routing.
4. Define user/profile, reference/recreation, and post data models at the domain layer; add Firestore DTOs at the data layer.
5. Add explicit image upload/download via a `MediaStorageService`; compress uploads as derived copies and preserve local originals unless the user chooses otherwise.
6. Implement Firestore repositories with pagination and bounded queries.
7. Write deny-by-default Firestore and Storage Security Rules; test with Firebase Emulator Suite.
8. Enable App Check in an appropriate mode and create billing alerts for Cloud Storage.

### Acceptance criteria

- Camera still works without logging in if guest mode is part of the agreed first release.
- Authentication can be tested end-to-end in dev.
- Private user content cannot be accessed as another user in emulator tests.
- Uploads are user-initiated, show progress, handle retries/failures, and do not leak private metadata.

## Phase 6 — Friends and private sharing

### Tasks

1. Implement friend invitations/requests with pending/accepted/rejected/block states.
2. Implement friends-only reference/result pair posts.
3. Add reactions and basic comments only after parent-post visibility rules are tested.
4. Add pagination, loading/empty/offline states, and delete/edit actions.
5. Add report/block support before exposing posts to non-friends or public discovery.

### Acceptance criteria

- Friend relationship state cannot be forged by a client.
- Private posts are not visible to non-authorized users through Firestore or Storage.
- Blocking/reporting behavior is documented and tested.

## Phase 7 — Recreation challenges and retention

### Tasks

1. Define challenge lifecycle: draft/invited/active/completed/expired/cancelled.
2. Allow a user to send an approved reference to one person or a private group.
3. Let participants submit a recreation and display entries as paired comparison tiles.
4. Add server-authoritative completion/notification logic where needed.
5. Add opt-in streaks with forgiving rules, a weekly prompt, and user-controlled notification settings.
6. Add analytics events only for product decisions; never log image contents or private text.

### Acceptance criteria

- Invited users can join/submit only according to challenge state and membership.
- Duplicate submissions and late submissions follow defined rules.
- Streaks and counts cannot be inflated by arbitrary client writes.
- Push notifications respect permissions and in-app settings.

## Phase 8 — On-device pose guidance experiment

Do not start until Phase 2/3 camera criteria are met.

### Tasks

1. Compare suitable maintained pose-landmark options, license, platform support, package health, model size, and performance on representative devices.
2. Build a separate experiment branch/prototype, not a tightly coupled production implementation.
3. Run landmark extraction on a controlled sample of reference images and live camera frames.
4. Normalize keypoints, account for mirrored camera and aspect/crop differences, and identify missing/low-confidence landmarks.
5. Compute a transparent pose similarity estimate and select one actionable cue at a time.
6. Hide guides when confidence is low. Add a ready state only after alignment remains stable for a short interval.
7. Benchmark frame rate, heat, battery, memory, and model latency on actual devices.

### Acceptance criteria

- Pose suggestions are tested across different lighting, body sizes, partial occlusion, and multiple people.
- UI does not present a misleading precise score when data is insufficient.
- Camera remains responsive; inference can be disabled without breaking the app.
- All inference stays on device unless explicit future consent and backend design say otherwise.

## Phase 9 — Release readiness

### Tasks

- Audit privacy policy, terms/community guidelines, photo use rights, account deletion, data export/deletion paths, App Check, Firestore/Storage Rules, moderation flows, analytics, crash reporting, and budget alerts.
- Validate release configuration, app IDs, icons, launch/splash screens, store screenshots, permission descriptions, and platform minimums.
- Test on a matrix of real device sizes and operating system versions.
- Review performance and image file sizes.
- Check third-party dependency licenses, update status, and transitive native requirements.

### Acceptance criteria

- No open critical security/privacy issues.
- Rules and permissions tested in release-like configuration.
- Store disclosures match actual data collection and sharing.
- Known platform gaps and support policy documented.

## Definition of done for every phase

- Code is formatted and analyzer-clean, or pre-existing warnings are documented with the delta explained.
- Relevant tests pass.
- No secrets or personal test data are committed.
- Accessibility, loading/error/empty behavior, privacy, and lifecycle paths are considered.
- The agent reports changed files, commands run, outcomes, and remaining risks.

---

## Option A Rearchitecture Plan (Active Branch: `feat/option-a-studio`)

Following [PRODUCT_CRITIQUE_AND_BLUEPRINT.md](PRODUCT_CRITIQUE_AND_BLUEPRINT.md), the Option A transformation executes in five focused, verifiable phases on branch `feat/option-a-studio` (keeping `main` untouched until reviewed and merged).

### Phase A1 — Purge Fake Social Chrome & Dead Code

**Tasks**
1. Remove fabricated broadcast metrics and deceptive demo chrome (`12.3k` likes, fake `Followers`/`Following`, fake `2.2K` eye views, fake `3w streak`, fake notifications, `"Add story"`, and placebo snackbar actions such as `"Download image"` and demo `"Send"`).
2. Remove orphaned/unused UI code and assets (`lib/core/widgets/clay/*`, unused `onboarding_*_beat.dart`, orphaned camera widgets, `capture_placeholder_screen.dart`, unused `Nunito` font weights in `pubspec.yaml`).
3. Replace synthetic demo padding in user-owned views with honest empty states while keeping curated reference samples clearly labeled as starter inspiration.

**Acceptance criteria**
- Zero fake follower/view/like/streak numbers appear on user-owned surfaces.
- `dart format`, `flutter analyze`, and existing/updated widget tests pass cleanly.

### Phase A2 — Reclaim Camera & Review Identity

**Tasks**
1. Replace `BottomModeCarousel` (live color-filter carousel) with a purpose-built Reference Shutter Deck: **left** `Reference Slot` opening an **In-Camera Reference Tray** (`Photos`, `Saved Queue`, `Samples`), **center** `Shutter`, **right** `Session Last Take` thumbnail.
2. Surface `Lock/Unlock`, `Mirror`, `Match Frame Ratio`, and `Reset` directly in a compact contextual Guide Strip instead of a top-right hamburger dropdown; expose Grid and Horizon Level toggles cleanly in the top instrument bar.
3. Enforce clean gesture separation: unlocked allows overlay drag/scale; locked passes touches to focus, exposure, and camera zoom. Wire `isPeekingLive` hold-to-peek-live on the opacity dock and remove the accidental drag-to-delete drop zone.
4. Upgrade guide modes to `Ghost · Outline · Split · Off` (adding live 50/50 split viewfinder).
5. Streamline `ReviewScreen`: default to `Split Wipe` with compact switcher (`Split | Side by Side | Photo`), collapse `PhotoFilterStrip` into an optional secondary `Tone` drawer, and add clear post-save actions (`Done`, `Shoot Another`, `Export Diptych`, `Share to Circle`).

**Acceptance criteria**
- Opening Camera lets users pick from `Photos`, `Saved Queue`, or `Samples` without leaving `/capture`.
- Normal captures never burn in the overlay; retakes preserve reference and `OverlayTransform`.
- Camera unit/widget tests cover tray selection, lock/zoom separation, peek-live, and review post-save flow.

### Phase A3 — Option A Shell & `3 + Camera` Consolidation

**Tasks**
1. Update `app_router.dart` and `AppShell` to **Option A (`Studio · References · [Camera] · Together`)**; disable `AppShellPager` horizontal tab-swipe physics to eliminate gesture collisions.
2. Build **Studio** (`/studio`) replacing `HomeScreen` and the archive side of `ProfileGalleryScreen`: `Pick Reference & Shoot`, `Resume Last Setup` / `Try a Sample`, horizontal `Ready to Shoot` (`To-Shoot Queue`), and 2-column `Your Recreations` pair grid.
3. Consolidate `ExploreScreen` (`/search`) into **References** (`/references`) with search, context filters, `+ Import`, framing recipe sheet, and `Save to To-Shoot Queue`; retire `DiscoverSwipeScreen`.
4. Merge `ChallengesScreen` and hidden `FriendsChallengesScreen` (`/friends`) into **Together** (`/together`) with `Prompts` and private `Friends` segments, replacing raw `https://` URL prompt creation with real photo/reference selection.
5. Move Account, local privacy status, preferences (including opt-in *"Launch directly to Camera"*), and *"Replay onboarding"* into a clean top-right **Account & Settings** sheet on Studio.

**Acceptance criteria**
- Every bottom tab directly reinforces `Reference → Recreation` with zero split-brain navigation or buried `/friends` routes.
- Router, shell, and navigation tests pass cleanly on compact and wide screens.

### Phase A4 — Icon-Matched Visual Unification & 3-Beat Onboarding

**Tasks**
1. Unify `AppColors`, `AppTheme`, and `StudioBackdrop` around `assets/brand/shotti_app_icon.png`: rich satin pink (`#FA3C86` / `#F82F7C` / `#E11162`, AA text-safe `#C41659` / `#A3193F`), soft light-pink blush (`#FFE0F1` / `#FFF0F7`), warm brown-berry eyes ink (`#3B0B24` / `#2E131B`), and calm static rich-pastel atmospheric washes (eliminating stray purple, Tinder accents, pure-white Profile mismatch, and continuous idle GPU loops).
2. Add a subtle `REF` / `SHOT` state tag to `RecreationReferenceStage` so the tap-to-reveal thumbnail affordance is unmistakable.
3. Streamline Onboarding to 3 purposeful, interactive beats (Split Reveal → Interactive Mini-Guide → Actionable Start with `Pick a Photo`, `Try a Sample`, `Open Studio`).
4. Keep full splash portal for first launch (tap-to-skip) and shorten returning cold launches (`<400ms`).

**Acceptance criteria**
- All browse screens share one cohesive icon-matched Blush Studio aesthetic with WCAG AA text contrast verified.
- Onboarding fits compact screens (`360x640` at `1.3x` text scale) with zero overflow.

### Phase A5 — Share-to-Shotti Reference Inbox & Continuity

> **Status (in progress):** Android `ACTION_SEND` (`image/*`, `text/plain`) → local SQLite Reference Inbox → splash bypass → `Added to SHOTTI` sheet → `Ready to Shoot` strip, with attach/remove/delete actions, is implemented and unit/widget tested. **Remaining:** iOS Share Extension (needs macOS/Xcode), 1-tap Quick-Crop, allowlisted public preview fetch (`Preview available` / `Post unavailable` states are modeled but not yet produced), guest-to-account continuity + opt-in cloud backup, and on-device Android verification.

**Tasks**
1. Implement native Android Intent (`ACTION_SEND` via verified share-intent package or lightweight `MethodChannel` compatible with Dart `^3.13.5`) and iOS Share Extension handling into a local **Reference Inbox**, **bypassing the splash screen** on inbound share launches to display a lightweight `Added to SHOTTI` confirmation sheet:
   - **Tier 1 (`image/*`):** Save shared image locally straight into `Ready to Shoot` (`To-Shoot Queue`) or open directly in `Camera`, with an optional 1-tap **Quick-Crop** step for shared screenshots so `Outline` mode does not trace social UI chrome.
   - **Tier 2 (`text/plain` URL from TikTok, Instagram, Facebook, web):** Keep URL parsing and platform detection 100% local-first in MVP (no Meta App Review or backend oEmbed proxy required). Support explicit states (`Image received`, `URL received`, `Preview available`, `Preview unavailable`, `Screenshot attached`, `Post unavailable`); if a public preview thumbnail (such as TikTok's 6-hour TTL cover) is fetched via strictly allowlisted domains, cache it locally as a preview only and never rely on remote preview URLs as permanent references. Provide a 1-tap **`Attach Photo / Screenshot`** upgrade and allow deleting the locally attached image while preserving the `sourceUrl` bookmark.
2. Add seamless guest-to-account continuity: preserve local SQLite `RecreationPair`s and `To-Shoot Queue` items on sign-up and offer opt-in private cloud backup.

**Acceptance criteria**
- Sharing an image, screenshot, or social URL into Shotti from external apps bypasses splash, shows the lightweight `Added to SHOTTI` sheet, and adds a clean entry to `Ready to Shoot` across all 6 states without crashes or brittle media scraping.
- Signing up after guest usage preserves local pairs and offers explicit backup control.
