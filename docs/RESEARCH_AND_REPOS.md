# Research Notes: Documentation, Dependencies, and GitHub Repositories

**Research date:** 2026-10-28. Package versions and platform requirements can change; verify again when adding dependencies. This is a shortlist, not a promise that every repo/package is production-ready for this app.

## 1. Official Flutter and Antigravity guidance

- Flutter architecture recommendations: https://docs.flutter.dev/app-architecture/recommendations
  - Recommends UI/data separation, repositories, views/view models, dependency injection, immutable models, and testing components separately. Use this as the architecture baseline without overengineering the early camera prototype.
- Flutter architecture guide: https://docs.flutter.dev/app-architecture/guide
- Antigravity Rules docs: https://www.antigravity.google/docs/rules/
  - Supports workspace-scoped `AGENTS.md` / `GEMINI.md` and `.agents/rules/*.md`. Root instructions are always active; every `.agents/rules/*.md` file needs valid YAML frontmatter with `trigger` (`always_on`, `model_decision`, `glob`, or `manual`). This pack uses `model_decision` for detailed domain rules.
- FlutterFire setup: https://firebase.google.com/docs/flutter/setup
- Cloud Storage for Flutter: https://firebase.google.com/docs/storage/flutter/start
  - Current docs require the Blaze pay-as-you-go plan for Cloud Storage for Firebase. Check current billing/region details before enabling production uploads.
- Firebase App Check for Flutter: https://firebase.google.com/docs/app-check/flutter
- Firebase SQL Connect: https://firebase.google.com/docs/sql-connect
  - Managed PostgreSQL/Cloud SQL with declared schema/operations and generated type-safe clients. Potential future evaluation if relational queries become a better fit.

## 2. Primary dependencies (current candidate set)

The exact version is intentionally resolved by Pub at install time. The following versions were visible in Pub.dev listings during this research; verify SDK compatibility before pinning or committing a lockfile.

| Package | Observed listing / role | Why it fits | When |
|---|---|---|---|
| `camera` | `0.12.1`; official Flutter plugin | Preview, capture, optional image stream | MVP-A |
| `image_picker` | `1.2.4`; official Flutter plugin | OS photo library picker | MVP-A |
| `flutter_riverpod` | `3.4.3` listing | State and dependency injection | MVP-A |
| `go_router` | `18.1.1` listing | Navigation and auth redirects | MVP-A |
| `sensors_plus` | `7.1.1` listing | Accelerometer/gyroscope for basic leveling | MVP-A if sensor feature is included |
| `path_provider` | `2.1.6` listing | App-owned file paths | MVP-A |
| `shared_preferences` | Verify current listing | Small UI preferences only | MVP-A |
| `gal` | `2.3.3` listing | Save result to device photo library | MVP-A |
| `share_plus` | `13.3.1` listing | Native share sheet | MVP-A |
| `flutter_image_compress` | `2.5.1` listing | Upload derivative compression | Connected phase |
| `firebase_core` | Verify current listing | Firebase initialization | MVP-B |
| `firebase_auth` | Verify current listing | Account identity | MVP-B |
| `cloud_firestore` | Verify current listing | Initial metadata database | MVP-B |
| `firebase_storage` | Verify current listing | Cloud image objects | MVP-B; requires Blaze plan under current docs |
| `firebase_app_check` | Verify current listing | Reduce unauthorized client abuse | MVP-B / before launch |
| `firebase_messaging` | Verify current listing | Push notification delivery | Challenges phase |
| `firebase_crashlytics` | Verify current listing | Crash diagnostics | Before beta/release |
| `firebase_analytics` | Verify current listing | Minimal, privacy-aware product events | After event/privacy plan |
| `cached_network_image` | `4.0.5` listing | Remote gallery thumbnail caching | Cloud gallery phase |
| `uuid`, `intl` | Verify current listings | IDs/date localization where necessary | As needed |
| `mocktail` | Verify current listing | Unit test doubles when useful | Tests as needed |

Avoid introducing `freezed`, broad image-editing frameworks, chat SDKs, analytics, remote config, or ML packages until a specific phase requires them. Some recent packages have minimum SDK requirements newer than older tutorials assume.

## 3. GitHub repositories worth studying

Use repositories as references to inspect, not as code to wholesale copy. Verify their current activity, license, supported platforms, and transitive dependencies before copying code.

### Recommended

1. **Flutter official samples** — https://github.com/flutter/samples
   - Why: maintained collection of Flutter examples. `compass_app` is referenced in official Flutter architecture docs as an MVVM example. Study the view/view-model/repository separation and test seams.
   - Official architecture walkthrough: https://docs.flutter.dev/app-architecture/guide
   - Do not copy the Compass product UI; reuse architectural lessons only.

2. **Flutter official packages / camera plugin** — https://github.com/flutter/packages/tree/main/packages/camera/camera
   - Why: authoritative implementation, changelog, example, and platform-specific caveats for camera lifecycle/setup.
   - Pub package: https://pub.dev/packages/camera
   - Review platform and SDK changes before troubleshooting against old Stack Overflow answers.

3. **FlutterFire plugins** — https://github.com/firebase/flutterfire
   - Why: official plugin source, examples, issues, and release compatibility for Firebase in Flutter.
   - Use alongside the official setup docs: https://firebase.google.com/docs/flutter/setup

4. **Very Good CLI** — https://github.com/VeryGoodOpenSource/very_good_cli
   - Why: established Dart/Flutter project scaffolding and test/lint conventions. Optional; use it only if its generated template suits the project's learning requirements. A normal `flutter create` project is sufficient.

### Experimental / inspect before adopting

5. **ThinkSys MediaPipe Flutter** — https://github.com/ThinkSys/mediapipe-flutter
   - Why: a relevant GitHub lead for pose detection in Flutter/iOS; repository description mentions real-time pose tracking.
   - Caveat: a relevant description is not evidence of production readiness. Audit latest commit/release, license, Android and iOS support, supported MediaPipe Tasks version, camera frame formats, model assets, and performance. Keep it in an isolated ML spike until proven.

6. **Pose-specific community samples** — GitHub search: https://github.com/search?q=Flutter+MediaPipe+pose&type=repositories
   - Caveat: search results include forks and demos of uneven maturity. Prefer official MediaPipe docs and a small proof of concept; don't base the production architecture on a random demo repo.

### Avoid using as production starter without a thorough audit

- Small “Instagram clone”/“social media app” repositories found via broad GitHub search. Many are tutorials with permissive rules, hard-coded Firebase projects, stale dependencies, unmaintained APIs, and no robust privacy model. Learn from isolated UI patterns only; do not copy their backend/security rules.
- Any app that uses publicly readable Firebase Storage or `allow read, write: if true` rules.
- Any project whose README doesn't state a license. Public GitHub visibility alone does not grant permission to copy/redistribute code.

## 4. Pose model references

- ML Kit Pose Detection: https://developers.google.com/ml-kit/vision/pose-detection
- MediaPipe Pose Landmarker: https://ai.google.dev/edge/mediapipe/solutions/vision/pose_landmarker

Use these docs to understand landmark output and constraints. Pose landmarks help compare human joint geometry; they do not solve general camera perspective, scene layout, aesthetic similarity, or lighting by themselves. Treat the guide as probabilistic and hide advice when confidence is insufficient.

## 5. Asset sourcing

- Build simple icons with built-in Material icons first.
- Use original illustrations or photos supplied by the project owner for initial screens.
- For sample reference photos, use original self-created images or assets whose license explicitly permits the planned app use. Keep the URL, author, license, and attribution in `assets/ASSET_SOURCES.md`.
- Do not scrape Pinterest, Instagram, or other users' feeds for bundled imagery. For a curated in-app reference library, establish rights and consent for distribution and derivative recreations.
- Pick a bundled licensed font only after choosing the typography. `google_fonts` supports bundling, but follow the font's license and include license information as required.

## 6. Main implementation risks to monitor

- Camera preview cropping differs from captured image dimensions/orientation. Verify the overlay mapping rather than assuming a one-to-one coordinate system.
- Image stream processing can tank frame rate/battery if it is unthrottled.
- Cloud Storage billing and image bandwidth can become expensive; use thumbnails, compression, explicit upload intent, and budget alerts.
- Firestore rules must encode private/friends/group visibility in both metadata and media access.
- A future PostgreSQL move is not automatic: repositories help isolate application code, but query model, data shape, auth, storage, and policy still need a deliberate migration.
