---
trigger: model_decision
description: Apply when creating or revising screens, visual components, navigation, text, motion, feedback, interaction patterns, or accessibility behavior.
---

# UX, HCI, and Visual Design Rules

Follow `docs/DESIGN_SYSTEM.md` as the source of truth.

- Meet the user's intent with the fewest reasonable steps. Make “Start recreation” and the shutter obvious.
- Always show system status: camera initializing, image importing, saving, uploading, or processing must have clear progress/failure feedback.
- Prevent errors: disable duplicate capture/save actions while busy, warn before destructive deletion, and explain permission requests at the point of need.
- Prefer recognition over recall. Show reference thumbnail, current opacity, selected camera, capture state, and comparison choices directly in context.
- Maintain consistency in control placement, icon meanings, spacing, button hierarchy, and navigation.
- Use progressive disclosure: keep essential capture controls visible and place infrequent settings behind a clearly labeled control/sheet.
- Respect user control: undo/retake, cancel uploads, change visibility before posting, and return to the previous task without losing the current reference setup.
- Do not make gestures the only way to access a feature. Add visible buttons and accessible semantics.
- Aim for 48 logical pixels minimum touch targets on Android and 44 points on iOS. Ensure text contrast meets WCAG AA (4.5:1 normal text, 3:1 large text and essential controls where applicable).
- Support screen readers, text scaling, localization-ready strings, keyboard/focus navigation where relevant, reduced motion, and light/dark system preferences.
- Use subtle haptics only for meaningful moments; do not use sound or vibration by default if it may startle the user.
- Provide empty, loading, offline, permission-denied, and error states that tell the user what happened and what to do next.
- Use realistic, licensed, original, or user-supplied media. Never pull random Pinterest photos or unlicensed assets into the shipped product.
