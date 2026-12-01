# On-Device Pose Guidance Evaluation & Technical Strategy

**App:** Shotti  
**Phase:** 8 (Experimental Prototype & Landmark Alignment Guidance)  
**Status:** Evaluated & Prototyped  

---

## 1. Executive Summary

Shotti's primary value proposition is photographic recreation using reference image overlays and precision leveling. While manual opacity/ghosting overlays provide immediate visual feedback, users recreating specific human poses (fashion, portraits, fitness, dance) benefit from non-intrusive posture cues (e.g. "Tilt head slightly left", "Raise right elbow").

Phase 8 evaluates on-device machine learning options for posture landmark extraction and provides a completely decoupled, modular guidance engine.

---

## 2. Framework & Library Comparison

| Option | Platform Support | Model Size / Footprint | License | Inference Latency | Offline / Privacy | Assessment |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Google ML Kit Pose Detection (`google_mlkit_pose_detection`)** | Android, iOS | ~12 MB (Fast) / ~25 MB (Accurate) | Apache 2.0 / Google APIs | 25–40 ms on modern mobile NPU/CPU | 100% on-device, no cloud calls | **Recommended Production Path**. Officially supported by Google, 33 3D landmarks, robust body tracking. |
| **MediaPipe Pose Landmarker** | Android, iOS, Web | ~10 MB (.task bundle) | Apache 2.0 | 20–35 ms | 100% on-device | High performance, but Flutter package wrappers (`mediapipe`) have fluctuating maintenance vs ML Kit. |
| **TensorFlow Lite Custom PoseNet / MoveNet** | Android, iOS | ~3–6 MB (MoveNet Lightning) | Apache 2.0 | 15–30 ms | 100% on-device | Requires custom C++/ObjC native integration and manual tensor normalization in Dart. High maintenance overhead. |
| **Cloud Vision / Cloud Inference** | All | 0 MB (Client) | Commercial API | 350–1200 ms + network | ⚠️ Fails Shotti privacy invariants and requires network | **Rejected**. Live camera frames must NEVER be sent to third-party cloud servers without explicit user consent. |

---

## 3. Architecture & Reliability Invariants

1. **Zero UI Isolate Blocking:**
   - Landmark extraction runs asynchronously with strict frame-dropping backpressure (processing at at most 5–10 FPS, not the full 30/60 FPS viewfinder).
   - If a frame is currently being processed, subsequent frames are immediately discarded.

2. **Decoupled Architecture:**
   - The camera preview and capture shutter function completely independently of the pose guidance engine.
   - If pose guidance throws an exception or ML models fail to load, the camera preview, reference overlay, shutter, and saving continue working flawlessly.

3. **Probabilistic Confidence & Gentle Guidance:**
   - Human joint detection is probabilistic. If lighting is poor or key joints (shoulders, elbows, hips) have visibility confidence below 0.65, the guidance overlay automatically hides directional arrows and informs the user: *"Searching for clear subject pose..."*.
   - Never claim an alignment is "100% perfect". Guidance shows a transparent readiness state based on measurable normalized angular error (e.g., within 15 degrees across visible joints).

4. **Hysteresis & Stable Interval:**
   - To prevent flickering between "Aligning" and "Ready", the system enforces a 1.2-second hysteresis stability window before transitioning to `PoseSimilarityState.aligned`.

5. **Single Actionable Cue:**
   - Never overwhelm the photographer with multiple simultaneous corrections. The engine selects the single largest angular deviation (e.g. "Raise right hand") and presents one clean pill prompt at a time.
