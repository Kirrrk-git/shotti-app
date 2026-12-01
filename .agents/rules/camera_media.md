---
trigger: model_decision
description: Apply to camera preview, image import, overlay transforms, sensor leveling, capture, image export, photo storage, or future on-device ML work.
---

# Camera and Media Rules

- Use the official `camera` Flutter plugin unless a verified device capability or issue requires a different approach.
- Wrap the camera plugin behind a small `CameraService`/controller boundary so lifecycle and platform handling are testable.
- Treat the camera controller as a resource: initialize once per active configuration, dispose it when no longer needed, and handle app lifecycle transitions.
- Put the reference image in a separate Flutter overlay layer. Do not blend it into the image captured by `takePicture()`.
- Keep overlay transform state independent from transient widget sizes. Prefer normalized alignment/scale values and recalculate geometry when the viewfinder changes size.
- Explicitly model fit/crop behavior and device orientation; do not stretch the reference to an unrelated aspect ratio.
- Avoid unbounded `startImageStream` processing. If frame analysis is added, throttle frames, handle backpressure, avoid blocking the UI isolate, and measure frame time/memory on real hardware.
- Use motion sensors for phone roll/level indicators; do not imply that a sensor-only guide can infer subject pose or camera distance.
- ML output must include confidence/quality handling. When landmarks are missing, occluded, or unreliable, hide or soften guidance rather than giving assertive incorrect instructions.
- Do not upload camera frames, landmarks, or photos for analysis without explicit disclosure and consent. Prefer on-device inference where practical.
- Test on real Android and iOS devices; simulators/emulators alone cannot validate camera performance or all permission flows.
