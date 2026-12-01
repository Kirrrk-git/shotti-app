# Shotti — Release Readiness & Production Audit

**Application:** Shotti  
**Version:** 1.0.0+1  
**Target Platforms:** Android & iOS  
**Backend:** Google Firebase (`shotti-app`), Cloudinary (`h8xwkhtc`), Local SQLite (`shotti_local.db`)  
**Audit Date:** November 2026  

---

## 1. Security & Privacy Audit

### 1.1 Local-First Architecture & Data Isolation
- **Camera Viewfinder & Hardware Isolation:** Camera frames are captured directly by the device hardware without streaming or intercepting frames over networks.
- **Reference Overlays:** Overlays operate solely as in-memory Flutter UI layers above the viewfinder. Normal shutter capture (`takePicture()`) records only the authentic camera sensor image.
- **Comparison Exports:** Paired reference + recreation comparison exports are created strictly via explicit user action ("Export comparison" in Review Screen).
- **Offline Persistence:** All user creations are stored locally in SQLite (`shotti_local.db`) and device app storage before any optional cloud publishing.

### 1.2 Authentication & Authorization Boundary
- **Firebase Authentication:**
  - Anonymous Guest authentication supported for zero-friction local exploration.
  - Email/Password authentication for cloud persistence, cross-device sync, and community interaction.
  - Token handling managed securely by the Firebase SDK with refresh token encryption.
- **Cloud Firestore Security Rules:**
  - Default deny on root.
  - `posts/{postId}`: Authenticated create with author ownership enforcement. Read allowed for public posts or authenticated users. Updates restricted to author, with isolated atomic increment rules for community like counters.
  - `posts/{postId}/comments/{commentId}`: Read allowed for post viewers; create restricted to authenticated commenter; delete restricted strictly to comment author.
  - `friendships/{friendshipId}`: Restricted to involved participants (`sender_id` or `receiver_id`). Update permissions strictly guarded against relationship forgery.
  - `reports/{reportId}`: Authenticated write-only for user safety; public read disallowed.
  - `challenges/{challengeId}`: Authenticated read; creator-only update/delete.
  - `challenges/{challengeId}/entries/{entryId}`: Authenticated read; participant-only submission and update.
  - `streaks/{userId}`: Strict owner-only access (`request.auth.uid == userId`) with non-negative integer validation.

### 1.3 Media Storage Privacy (Cloudinary & Local Storage)
- **Zero Live Frame Uploads:** Shotti never streams or uploads camera viewfinder frames.
- **Cloud Media Uploads:** User-initiated only when a user explicitly chooses to share to the Community Feed or submit to a Challenge.
- **Location Metadata:** Stripped by default during image compression and export.
- **Preset Isolation:** Cloudinary unsigned preset `shotti_unsigned` restricted to folder `shotti_photos`.

---

## 2. On-Device Machine Learning (Phase 8 Guidance)

- **100% On-Device:** All landmark calculations and angular comparisons are computed locally in pure Dart / on-device ML. Zero landmark data is transmitted to cloud APIs.
- **Opt-In HUD Control:** Posture guidance defaults to OFF; photographers toggle it explicitly via the camera HUD button.
- **Zero Shutter Blocking:** When disabled, zero frame analysis runs, guaranteeing full camera frame rate and battery conservation.
- **Graceful Confidence Handling:** If subject is occluded or lighting is poor (< 0.65 likelihood), guidance softens to *"Ensure subject is clearly visible"* rather than providing misleading arrows.
- **Hysteresis Window:** 1.2-second stabilization interval prevents HUD flickering between adjusting and ready states.

---

## 3. Platform Configuration & Metadata

### 3.1 Android
- **Application ID:** `com.example.shotti_app`
- **Application Label:** `Shotti`
- **Permissions:**
  - `android.permission.CAMERA` (Declared with `android.hardware.camera` optional for broad compatibility)
  - `android.permission.WRITE_EXTERNAL_STORAGE` (Max SDK 28; modern Android uses scoped storage via `gal`)
- **Compilation Target:** Java 17, Android SDK 34.

### 3.2 iOS
- **Bundle Display Name:** `Shotti`
- **Permissions & User-Facing Justifications (`Info.plist`):**
  - `NSCameraUsageDescription`: *"Shotti needs camera access to capture recreations aligned with your inspiration photos."*
  - `NSPhotoLibraryUsageDescription`: *"Shotti needs photo library access so you can select inspiration reference photos."*
  - `NSPhotoLibraryAddUsageDescription`: *"Shotti needs photo library access to save your captured recreations."*

---

## 4. Test Suite & Verification Matrix

- **Static Analysis:** `dart analyze` — **0 issues found** across all 105 files.
- **Test Suite:** `flutter test` — **109 tests passed** (100% pass rate).
  - 84 Unit Tests covering models, repositories, controllers, math engines, and services.
  - 25 Widget Tests covering UI components, app shell, camera HUD, opacity sliders, review comparisons, social sheets, and pose guidance HUD.

---

## 5. Deployment & Release Readiness Checklist

- [x] Application name unified to **Shotti** across Android, iOS, and Dart codebases.
- [x] Cloudinary media service configured and tested.
- [x] Firebase Authentication and Firestore Security Rules deployed to production (`shotti-app`).
- [x] On-device pose guidance experiment completed, tested, and decoupled.
- [x] Local-first offline recreation capture and SQLite storage validated.
- [x] Accessibility touch targets (>= 48px) and dark viewfinder contrast verified.
- [x] Zero hard-coded secrets or credentials in git repository.
