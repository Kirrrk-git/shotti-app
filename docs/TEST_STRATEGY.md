# Test Strategy

## Unit tests

- Overlay transform normalization, clamp/reset, aspect-ratio fit/crop decisions, and coordinate conversion.
- Camera state model transitions: initializing → ready, denied, unavailable, capture in progress, captured, recoverable failure, disposed.
- View model behavior for switching the reference, toggling grid/level, adjusting opacity, retaking, accepting a photo, and cancelling.
- Repository behavior using fakes; domain logic must not require a live Firebase project.
- Challenge lifecycle, membership rules, streak rules, and pagination logic when those features are implemented.

## Widget tests

- Home first-run and empty states.
- Reference import selection state and cancel handling.
- Camera control semantics and enabled/disabled states using a fake camera service.
- Opacity slider current value and accessible label.
- Review choices: Retake versus Use photo; comparison export is explicit.
- Loading/error/retry feedback and navigation behavior.
- Text scaling and narrow-screen overflow.

## Integration/manual tests

### Camera

- First permission request; denial; permanent denial/settings path.
- No camera hardware or camera unavailable error.
- Back/front switch; flash/timer controls where supported.
- Portrait/landscape layout and preview/capture aspect mismatch.
- Import common JPG, PNG, HEIC if supported by platform/plugin; handle unsupported/corrupt image gracefully.
- Opacity extremes, drag, pinch/resize, reset, lock/unlock, temporary hide.
- Confirm normal captured image contains no UI overlay.
- Rapid shutter presses and retakes.
- App backgrounds during preview and resumes correctly.
- Save-to-Photos permissions and native share sheet on Android/iOS.

### Firebase (before cloud launch)

- Two distinct users cannot read each other's private photos or metadata.
- Unauthorized users cannot write/modify ownership, accepted friendship, challenge completion, counters, or moderation records.
- Friends/group members can access only resources allowed by the visibility policy.
- Storage and Firestore permissions remain aligned when a post is changed/deleted or a user is blocked.
- Upload failures, interrupted network, retries, duplicate taps, and account deletion.
- Firebase Emulator Suite tests for rules; do not rely only on UI tests.

## Performance

- Measure first camera frame and shutter latency on physical devices.
- Watch for frame drops or excessive CPU if image streams are introduced.
- Avoid retaining full-resolution images/byte arrays longer than needed; use thumbnails in lists.
- Test low-memory interruption and large reference images.
- For ML, log aggregate latency/performance in local test builds, not image contents or landmarks tied to a person.

## Release checklist

- `dart format --output=none --set-exit-if-changed .`
- `flutter analyze`
- `flutter test`
- Integration tests where infrastructure supports them.
- Security-rule emulator tests.
- Check app permissions, privacy disclosures, user image visibility, account deletion, and third-party licenses.
