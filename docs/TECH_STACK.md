# Technical Stack and Dependency Plan

## 1. Chosen stack

| Concern | Choice | Why |
|---|---|---|
| Main language | Dart | Native Flutter application language |
| UI/runtime | Flutter, Material 3 | Cross-platform Android/iOS UI with custom theming |
| State/DI | `flutter_riverpod` | Clear async state and repository injection |
| Navigation | `go_router` | Declarative navigation, deep links, and auth redirects |
| Camera | `camera` | Official Flutter camera preview, capture, image streams when needed |
| Image picking | `image_picker` | OS-native photo library selection |
| Motion | `sensors_plus` | Accelerometer/gyroscope values for basic leveling |
| Local paths | `path_provider` | App documents/support/cache directories |
| Settings | `shared_preferences` | Small non-sensitive settings such as last opacity/grid preference |
| Saving to Photos | `gal` | Save images to the device's photo library with permission handling |
| Native sharing | `share_plus` | OS share sheet for captured/exported images |
| Image compression | `flutter_image_compress` | Compress cloud derivatives without overwriting originals |
| Cloud auth | `firebase_auth` | Authentication for cloud/social features |
| Cloud metadata | `cloud_firestore` | Initial NoSQL document database |
| Cloud media | `firebase_storage` | User-selected reference/result images |
| Abuse/billing protection | `firebase_app_check` | App attestation layer where supported |
| Push | `firebase_messaging` | Add when challenge/activity notifications are built |
| Observability | `firebase_crashlytics`, `firebase_analytics` | Add after MVP camera flow and privacy events are defined |
| Network image cache | `cached_network_image` | Add when cloud galleries display remote media |
| IDs and formatting | `uuid`, `intl` | Add when model IDs/date/locale formatting need them |
| Tests | `flutter_test`, hand-written fakes; optionally `mocktail` | Unit/widget tests and repository test seams |

Do not add all packages on day one. Add the camera/local packages for MVP-A, Firebase packages in MVP-B, and social/notification packages only when their milestone is scheduled.

## 2. Add dependencies using Pub

First check the installed environment:

```bash
flutter --version
dart --version
flutter doctor -v
```

Camera prototype:

```bash
flutter pub add flutter_riverpod go_router camera image_picker path_provider shared_preferences sensors_plus
flutter pub add share_plus gal flutter_image_compress
```

Cloud phase:

```bash
dart pub global activate flutterfire_cli
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_app_check
flutterfire configure
```

When needed:

```bash
flutter pub add firebase_messaging firebase_crashlytics firebase_analytics cached_network_image uuid intl
flutter pub add --dev mocktail
```

The version ranges shown by Pub at setup time are the source of truth. Package APIs and minimum Flutter/Dart versions change. For example, the current `camera` package listing identifies recent minimum SDK requirements, and `cached_network_image`, `flutter_riverpod`, `go_router`, and other packages have had recent major updates. Verify current compatibility before adding them; do not downgrade Flutter to fit an old tutorial without a clear reason.

## 3. Optional dependencies — add only when justified

- `sqflite` if a durable local catalogue of reference/recreation metadata is needed before login or offline cloud sync is implemented. Do not add merely to store a few settings.
- `json_serializable` + `json_annotation` and `build_runner` when model serialization becomes repetitive. Use codegen only after checking SDK constraints.
- `freezed` if immutable model unions/copyWith logic becomes meaningfully complex and the installed Dart SDK is compatible with the selected version.
- `flutter_svg` only if the design system needs custom SVG assets.
- `google_fonts` during design exploration; for production offline reliability, bundle the chosen font and its license rather than relying on network fetch.
- A pose-estimation plugin/model only in the ML milestone. Audit Android/iOS coverage, model license, sample-frame performance, bundle size, and maintenance before committing.

Do not add `permission_handler` by reflex: use the camera/image picker's supported platform permission flow unless another permission is actually needed. Do not add a chat SDK before deciding whether chat is a real post-MVP requirement and assessing pricing/data implications.

## 4. Tooling

Install and use:

- Flutter stable SDK and Dart SDK.
- VS Code/Antigravity IDE with Flutter and Dart extensions.
- Android Studio SDK/emulator; Xcode and a real iPhone or iOS simulator for iOS builds (macOS required for iOS compilation).
- Git and GitHub for version control.
- FlutterFire CLI for Firebase project configuration.
- Firebase CLI and Firebase Emulator Suite for Auth/Firestore/Storage/Functions local testing.
- Flutter DevTools for frame performance, memory, widget rebuilds, and debugging.
- `flutter analyze`, `dart format`, and `flutter test` in local checks/CI.
- Optional GitHub Actions workflow for analyze/test once the project exists.

Do not expose or commit Firebase service-account files. The generated client Firebase options are configuration, not a substitute for restrictive security rules.

## 5. Application architecture

Use feature-first folders with separation of UI and data layers, consistent with Flutter architecture guidance:

```text
lib/
  app/
    app.dart
    router/
    theme/
  core/
    errors/
    logging/
    permissions/
    media/
    widgets/
  features/
    home/
      presentation/
      domain/
      data/
    camera/
      presentation/
      domain/
      data/
    references/
    recreations/
    gallery/
    friends/
    challenges/
    profile/
    settings/
  data/
    firebase/
  main.dart
```

Start with only the folders needed by the current phase. Avoid creating empty folders for every roadmap feature. Group by feature; use `core/` only for genuinely shared infrastructure.

Suggested camera boundaries:

- `CameraService`: platform camera initialization, lifecycle coordination, capture and switching.
- `ReferenceImage`: source path, dimensions/aspect ratio, and local/cloud identity.
- `OverlayTransform`: normalized position/scale, opacity, fit/crop mode, locked state.
- `CameraViewModel` or Riverpod notifier: owns current reference, opacity, grid/level settings, loading/capture states, last result.
- `RecreationRepository`: persists the reference/result pairing; use a local implementation first if guest mode is supported and a Firebase implementation later.
- `MediaStorageService`: local file operations or Cloud Storage upload/download; separate media bytes from Firestore metadata.

## 6. Firebase initialization requirements

1. Create separate Firebase projects for dev/test and production when deployment begins.
2. Configure Android/iOS app IDs with `flutterfire configure`.
3. Configure platform permission descriptions that match actual use: camera access for capture, photo-library add/read text for the chosen save/picker implementation, and a motion usage description where the selected sensor plugin/platform requires it. Do not request microphone permission unless video/audio capture is actually introduced.
4. Initialize Firebase before `runApp` only after platform configuration is present; keep the camera prototype able to run without Firebase if the intended guest flow is still being developed.
4. Enable only the auth providers the UI actually supports.
5. Define Firestore and Storage rules with private-by-default access. Use emulator tests for both allowed and denied reads/writes.
6. Enable App Check appropriately; use debug providers only on dev builds.
7. Create budget alerts and review Cloud Storage/Firestore pricing before real user uploads. Current Cloud Storage for Firebase onboarding requires the Blaze pay-as-you-go plan, so account for billing setup even when expected usage is small.
8. Avoid storing full-resolution duplicate images unnecessarily. Generate and upload derivatives deliberately; retain local original as appropriate.

## 7. Database portability plan

The app starts with Firestore because Firebase is required for the coursework and it supports realtime/offline mobile patterns. Keep Firebase classes at data boundaries and use repository interfaces around application concepts.

Do not design every collection for speculative migration. Instead:

- Keep domain types independent from Firestore DTOs.
- Do not leak query/document snapshots into UI state.
- Keep media storage behind a small storage interface.
- Avoid making UI depend on Firestore query shapes or document IDs beyond opaque IDs.
- Document current indexes, denormalized counters, and security behavior.

Potential next database options:

- **Firebase SQL Connect / Cloud SQL for PostgreSQL:** strongest first candidate if you want relational constraints and SQL while remaining inside Firebase's ecosystem. It uses PostgreSQL with generated/type-safe SDKs and declared operations. It is not automatically a drop-in migration from Firestore; data and access patterns still need redesign.
- **Supabase PostgreSQL:** good candidate if direct SQL, relational joins, portable PostgreSQL, and broader backend control become priorities. Auth/storage integration, policies, triggers/functions, and migration effort must be considered together.

Trigger a database review when product requirements create repeated Firestore denormalization, complex many-to-many queries, difficult feed queries, reporting needs, or growing query/index/counter complexity. Do not migrate based on trend or preference alone. Record the concrete problem, expected cost, performance evidence, migration risk, and rollback plan first.
