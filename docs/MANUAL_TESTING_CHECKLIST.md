# Shotti Manual Testing Checklist — Phase 3 Validation

This document defines the structured manual testing protocol for validating the camera viewfinder, ghost overlay engine, pre-bundled sample references, tactile haptic feedback, and error handling in Shotti.

---

## Test Environment

- **Target Platforms:** Android (tested on realme RMX3630, Android 14 / API 34+), iOS (simulator & hardware matrix).
- **Network Requirement:** Zero network required (100% offline, privacy-first local operation).
- **Account State:** Guest mode / no account required.

---

## 1. First-Time User Experience (FTUX)

| Test ID | Scenario | Steps to Execute | Expected Behavior | Status |
|---|---|---|---|---|
| **FT-01** | App launch without account | Open app on fresh install. | App opens directly to Home Screen with no login or account prompt. | [ ] Pass |
| **FT-02** | Sample reference discovery from Home | Tap "Sample photo" card in Quick Actions. | Opens bottom sheet presenting 3 pre-bundled samples with titles, categories, and composition tips. | [ ] Pass |
| **FT-03** | Select sample and auto-transition | Tap "Golden Hour Portrait" in the sample sheet. | Closes sheet, navigates smoothly to `/capture`, loads the portrait as a semi-transparent ghost overlay, and displays confirmation snackbar. | [ ] Pass |
| **FT-04** | "Try a sample" discovery in camera | Open `/capture` with no reference loaded. | Viewfinder displays a prominent dual prompt: `[✨ Try a sample]` and `[📷 Choose photo]`. | [ ] Pass |

---

## 2. Camera Viewfinder & Ghost Overlay Engine

| Test ID | Scenario | Steps to Execute | Expected Behavior | Status |
|---|---|---|---|---|
| **VO-01** | Opacity slider adjustment | Drag the top opacity slider from 0% to 100%. | Ghost overlay smoothly transitions from invisible to fully opaque with zero frame stutter. Preference persists across app re-opens. | [ ] Pass |
| **VO-02** | Drag translation | Drag reference image across the viewfinder. | Image follows finger accurately with normalized bounds clamping (-1.5 to +1.5). | [ ] Pass |
| **VO-03** | Pinch-to-scale | Pinch to zoom reference in and out. | Scale zooms smoothly between 0.5x and 3.0x around current focal center. | [ ] Pass |
| **VO-04** | Overlay lock / unlock | Tap Lock button on the floating bottom bar. | Padlock turns coral red. Subsequent drag and pinch gestures are ignored until unlocked. | [ ] Pass |
| **VO-05** | Horizontal flip | Tap Horizontal Flip button on the bottom bar. | Reference image mirrors horizontally along the vertical axis without altering offset or scale. | [ ] Pass |
| **VO-06** | Reset geometry | Position and scale overlay, then tap Reset/Center button. | Overlay immediately re-centers at origin `(0, 0)` and resets scale to `1.0x`. | [ ] Pass |
| **VO-07** | Temporary hide / eye toggle | Tap Eye toggle on the bottom bar. | Overlay hides instantly. Tapping again restores overlay at its exact previous transform. | [ ] Pass |

---

## 3. Sensors, Grid & Tactile Haptic Feedback

| Test ID | Scenario | Steps to Execute | Expected Behavior | Status |
|---|---|---|---|---|
| **HF-01** | Horizon roll angle readout | Enable leveler and tilt phone left/right. | Rotating horizon line moves inverse to device roll angle; degree counter updates smoothly. | [ ] Pass |
| **HF-02** | Level alignment lock | Tilt device until roll is within `±1.5°` of true horizon. | Reticle turns bright green (`#4ADE80`), displays `LEVEL 0°`, and emits a tactile light haptic impact. Does NOT continuously vibrate while held level. | [ ] Pass |
| **HF-03** | Shutter button press | Tap the 76px shutter button. | Shutter emits a medium haptic impact, enters capturing state with spinner, and disables duplicate taps. | [ ] Pass |
| **HF-04** | Capture completion | Wait for capture file write to finish. | Emits a light completion haptic pulse and opens Review screen immediately. | [ ] Pass |
| **HF-05** | Toolbar button clicks | Tap Lock, Reset, Flip, or Eye on the floating overlay toolbar. | Each tap emits a crisp selection click haptic vibration. | [ ] Pass |
| **HF-06** | Rule-of-thirds grid | Tap Grid icon in top HUD. | Displays subtle white rule-of-thirds grid lines across the camera preview. Setting persists across restarts. | [ ] Pass |

---

## 4. Capture, Review & Comparison Workflow

| Test ID | Scenario | Steps to Execute | Expected Behavior | Status |
|---|---|---|---|---|
| **RC-01** | Capture isolation (CRITICAL) | Capture photo with overlay visible at 50% opacity. | Review screen displays the clean captured photo with ZERO ghost overlay burned into the pixels. | [ ] Pass |
| **RC-02** | Retake continuity | On Review screen, tap "Retake". | Navigates back to `/capture`; the previous reference image, opacity, offset, and scale remain EXACTLY preserved. | [ ] Pass |
| **RC-03** | Save to device photos | Tap "Save to photos" on Review screen. | Saves photo via `Gal`, updates button to "Saved to photos", and shows a floating green confirmation snackbar. | [ ] Pass |
| **RC-04** | Comparison export | Tap "Export side-by-side comparison" on Review screen. | Composites reference on left and capture on right into a unified canvas and opens the native OS share sheet. | [ ] Pass |
| **RC-05** | Native share | Tap share icon in top app bar. | Opens native Android/iOS system share sheet targeting the captured photo file. | [ ] Pass |

---

## 5. Privacy, Lifecycle & Edge Case Handling

| Test ID | Scenario | Steps to Execute | Expected Behavior | Status |
|---|---|---|---|---|
| **PE-01** | Permission denial | Deny camera permission on system prompt. | Displays friendly error state: *"Camera permission denied. Grant camera access to align references with the live viewfinder."* along with a Retry button. | [ ] Pass |
| **PE-02** | System picker cancellation | Tap "Choose photo" or thumbnail, then press system back button without selecting. | Picker dismisses gracefully with NO crash, NO error banner, and current state unchanged. | [ ] Pass |
| **PE-03** | App background / minimize | Press Home button while camera is running, then return to app. | Camera cleanly disposes during pause, frees hardware, and re-initializes seamlessly on resume without black screen. | [ ] Pass |
| **PE-04** | Rapid shutter tapping | Rapidly tap shutter button multiple times. | Only one capture initiates; subsequent taps are ignored while `isCapturing` is true. | [ ] Pass |
| **PE-05** | Front / rear camera switch | Tap camera switch icon in top HUD. | Switches between front selfie lens and rear wide lens smoothly; overlay maintains geometry. | [ ] Pass |

---

## 6. Accessibility & Touch Targets Audit

| Test ID | Verification Item | Target Standard | Status |
|---|---|---|---|
| **AC-01** | Minimum touch target size | All buttons, icons, and chips have at least 48×48 logical px interactive bounding box. | [ ] Pass |
| **AC-02** | Screen reader semantics | Shutter, overlays, sliders, and buttons provide descriptive `semanticLabel` and `tooltip` values. | [ ] Pass |
| **AC-03** | Viewfinder contrast | Controls feature semi-transparent dark backgrounds (`AppColors.cameraSurfaceOverlay`) ensuring readability over bright scenes. | [ ] Pass |
| **AC-04** | Dynamic text scaling | App remains functional without layout breaks or text truncation at system text scale factors `1.5x` and `2.0x`. | [ ] Pass |

---

## 7. Observed Target User Testing (Sample: 10–15 Users)

Use this section to record field observations during exploratory user testing:

- **Participant ID:**
- **Time to first capture:**
- **Did the user find the sample references without prompting?** (Yes / No)
- **Did the user understand how to position/scale the ghost overlay?** (Yes / No)
- **Did the haptic leveler assist the user in leveling the phone?** (Yes / No)
- **Notes & Friction points observed:**
