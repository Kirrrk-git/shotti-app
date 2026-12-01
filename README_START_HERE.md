# Shotti — Starter Pack

> **Working codename only.** Validate the final product name and availability before publishing. This pack defines the product direction and gives Antigravity project-level instructions; it is not a generated Flutter app.

## What this project is

A mobile-first reference-guided photography app. A user imports a reference photo, aligns a translucent “ghost” image over the live camera preview, captures a recreation, then saves or shares the reference/result pair. Later releases may add sensor-based guidance, on-device pose matching, friends, challenges, and social galleries.

## Read these files in order

1. `AGENTS.md` — always-on instructions for Antigravity.
2. `docs/PRODUCT_SPEC.md` — agreed product scope and user journeys.
3. `docs/DESIGN_SYSTEM.md` — UI language, screen structure, and HCI requirements.
4. `docs/TECH_STACK.md` — stack and dependency policy.
5. `docs/DATA_MODEL_AND_MIGRATION.md` — Firebase model, security expectations, and database portability.
6. `docs/MASTERPLAN.md` — phased implementation plan and acceptance gates.
7. `docs/RESEARCH_AND_REPOS.md` — official docs, packages, GitHub references, and research notes.
8. `docs/ANTIGRAVITY_FIRST_PROMPT.md` — copy this into the Antigravity agent to start work.

The `.agents/rules/` files are automatically discoverable workspace rules. They supplement, not replace, `AGENTS.md`. Antigravity's current docs recognize a root `AGENTS.md` and `.agents/rules/*.md`; if the rules do not appear, open the Antigravity Agent side panel's menu → **Customizations** → **Rules** and verify you opened this repository root as the workspace. Keep these rules workspace-scoped; do not copy them to global rules unless you intentionally want them applied to all projects.

## First steps

From the Flutter project root, have Antigravity inspect the existing workspace and report its state before changing files. Do not replace an existing app without reviewing it. If the workspace is empty, create the Flutter project using the installed stable SDK and then configure the package dependencies.

```bash
flutter --version
flutter doctor -v
git status --short
```

For the camera-only prototype, add packages first, rather than every future social package at once:

```bash
flutter pub add flutter_riverpod go_router camera image_picker path_provider shared_preferences sensors_plus
flutter pub add share_plus gal flutter_image_compress
```

Firebase is added in the connected-app phase:

```bash
dart pub global activate flutterfire_cli
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_app_check
flutterfire configure
```

Add `firebase_messaging`, `firebase_analytics`, `firebase_crashlytics`, and `cached_network_image` when the corresponding features are being built. Run `flutter pub get` and verify constraints against the installed Flutter/Dart versions. Never blindly paste old versions from a tutorial.

## Important decisions already made

- Flutter/Dart is the app stack; Android and iOS are the initial targets.
- Firebase is the required initial cloud backend.
- The camera/overlay must work locally and should not require a login.
- The image captured by the camera must **not** contain the overlay unless the user explicitly chooses to export a composite comparison.
- Reference photos and captured results remain private by default. Uploading/sharing must be an intentional action.
- Use feature-first organization, MVVM-style UI separation, repositories, dependency injection, and tests.
- Start with a polished manual overlay and sensor-based leveling. Do not implement pose ML, group chat, or a public social feed during the first camera milestone.
- Do not build a generic “universal database abstraction.” Keep a few clear repository interfaces around product concepts and isolate Firebase SDK types in data-source implementations.
- Use Material 3 as the Flutter foundation, with a restrained custom design system.

## What “done” means for the first prototype

A real device can open the camera, select a reference image, position/scale it, adjust opacity, show a grid and level indicator, capture the scene without rendering the overlay into the photo, review reference versus result, retake, and save/share the result. Camera permissions, lifecycle interruptions, loading states, error states, and disposal are handled. `flutter analyze` and relevant tests pass.
