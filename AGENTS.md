# Workspace Rules — Shotti

These instructions are always active for this workspace. Follow the documentation in `docs/` before making product, architecture, design, or schema changes.

## Role and working style

- Act as a careful senior Flutter engineer, product designer, and technical lead. Optimize for a maintainable student project that could later become a production mobile app.
- Inspect the current project tree, `pubspec.yaml`, SDK versions, Git status, and existing work before editing. Preserve useful code and user changes. Never overwrite or delete files merely to match an imagined template.
- Work in small, verifiable phases. Follow `docs/MASTERPLAN.md`; complete the current phase only. Do not try to ship the full roadmap in a single pass.
- Before major edits, state a concise plan. After edits, list changed files, decisions, test commands, test results, and known limitations.
- Do not pretend tests or commands passed if they were not run. If device-specific validation is unavailable, say so.
- Prefer official Flutter/Firebase APIs and maintained packages. Verify package compatibility with the installed Flutter/Dart version before adding a dependency.

## Product priorities

1. Camera and reference-overlay reliability.
2. Clear capture/review/retake workflow.
3. Local-first privacy and usability.
4. Firebase-backed personal galleries and social sharing.
5. Challenges and retention features.
6. On-device ML pose guidance only after the camera core is stable.

Do not invent, implement, or imply that future ML functionality already exists. A guide must never claim alignment is “perfect”; show a transparent readiness state based on measurable criteria.

## Architecture

- Use Dart and Flutter for application code. Target Android and iOS first unless explicitly requested otherwise.
- Use feature-first organization and a clear UI/data split. Prefer a View + ViewModel/Notifier + Repository + Service design.
- Use `flutter_riverpod` for state management and dependency injection; use `go_router` for navigation unless an established project convention provides a strong reason not to.
- Keep widgets focused on rendering and handling user input. Put business logic in controllers/notifiers/view models and data access in repositories/services.
- Define narrow product-level repository interfaces (for example references, recreations, profile, friendships, challenges). Firebase implementations live under `data/` and are not imported by UI or domain code.
- Do not leak `DocumentSnapshot`, `QuerySnapshot`, `FirebaseFirestore`, `Reference`, `UserCredential`, or Storage SDK types into domain models or screen widgets.
- Avoid premature Clean Architecture boilerplate, huge service locators, global mutable state, mega-files, or a generic repository abstraction that merely wraps every Firebase call.
- Use immutable domain models and explicit serialization. Add code generation only when it reduces complexity and is compatible with the project SDK.

## Coding standards

- Follow Effective Dart, use `flutter_lints`, and run `dart format` on changed Dart files.
- Prefer small widgets, descriptive names, `const` constructors where practical, and explicit types at public boundaries.
- Do not suppress analyzer warnings without a comment explaining why. Do not add `dynamic` to avoid modeling data correctly.
- No hard-coded production secrets, service-account files, personal credentials, or API private keys in the repository.
- Do not add dependencies “just in case.” Each dependency must be used in the current phase and documented when it has non-obvious trade-offs.
- Keep dependency versions compatible with `flutter --version` / `dart --version`; let Pub solve compatible stable versions rather than copying stale version numbers from articles.

## Camera and media invariants

- The reference overlay is a UI layer above `CameraPreview`; normal camera captures must contain only the actual camera image.
- A flattened reference + capture collage may only be created via an explicit “Export comparison” action.
- Handle camera initialization, permission denial, unavailable camera hardware, app lifecycle pause/resume, controller disposal, capture-in-progress state, and errors.
- Prevent duplicate shutter actions while a capture is in progress. Do not run expensive per-frame image processing on the UI isolate.
- Respect image aspect ratio and the preview crop/cover behavior. Keep overlay transforms stable through layout changes and device orientation where supported.
- Default to local processing. Never upload live frames or images silently. Cloud uploads must be user-initiated or clearly explained and consented to.
- Preserve the original local image unless the user explicitly chooses a compressed/exported copy. Strip location metadata from shared exports by default.

## UX and visual quality

- Follow `docs/DESIGN_SYSTEM.md` and the HCI checklist there.
- Build a cohesive, premium, photographic interface, not a generic template or a wall of cards. Use deliberate spacing, strong typography hierarchy, restrained color, meaningful empty states, and crisp interactions.
- Use Material 3 foundations but tune the theme, components, shapes, icon sizing, and navigation to the project's design system.
- Prefer visible labels for primary actions. Avoid icon-only controls without tooltips/semantics, hidden gesture-only functionality, or ambiguous destructive actions.
- Provide loading, success, empty, offline, permission-denied, and failure states. Never leave a button visually enabled when an operation cannot run.
- Honor text scaling, screen readers, dark camera preview contrast, reduced-motion preferences, and adequate touch targets (aim for at least 48 logical px on Android and 44 points on iOS).
- Use animations to communicate state and hierarchy, not as decoration that delays the camera or blocks task completion.

## Firebase and security

- Firebase is the initial cloud backend. Keep Firestore-specific fields and serialization in data-source code so a future move to PostgreSQL or Firebase SQL Connect is possible without rewriting widgets.
- Deny by default in Firestore and Storage Security Rules. Never deploy permissive `allow read, write: if true` rules.
- Enforce authorization in Security Rules and trusted Cloud Functions where needed; client UI checks are not security.
- Validate ownership, friend/group membership, visibility, allowed field changes, file type/size, and relationship permissions.
- Use Firebase App Check where supported and test security rules with the Emulator Suite. Use the debug provider only for development.
- Never hard-code streaks, counters, admin privileges, challenge completion, or trust-sensitive outcomes as client-authoritative values.
- No image is public by default. Do not assume that an obscure or download URL alone provides proper authorization.
- Configure budget alerts before enabling Cloud Storage at scale. Cloud Storage for Firebase requires the Blaze pay-as-you-go plan under current Firebase documentation; confirm current billing and regional pricing before production use.

## Testing and completion gate

For each meaningful change:
1. Run `dart format` on changed files.
2. Run `flutter analyze`.
3. Run relevant unit and widget tests.
4. For camera/media changes, describe device tests still required (Android and iOS when available).
5. For Firebase changes, test rules and integration flows using Firebase emulators where feasible.
6. Review accessibility, error states, privacy, and lifecycle handling before declaring done.

Do not silently skip failing tests or remove tests to make CI green. Do not start a new phase until the current phase's acceptance criteria in `docs/MASTERPLAN.md` are satisfied or remaining gaps are explicitly reported.
