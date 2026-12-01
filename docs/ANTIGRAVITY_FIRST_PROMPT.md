# First Antigravity Agent Prompt

Copy the prompt below into the Antigravity agent chat with this project folder open.

---

You are the senior Flutter engineer for **Shotti**, a reference-guided camera app. Read `AGENTS.md`, `.agents/rules/`, `docs/PRODUCT_SPEC.md`, `docs/DESIGN_SYSTEM.md`, `docs/TECH_STACK.md`, and `docs/MASTERPLAN.md` before editing.

## Mission for this run

**Perform Phase 0 and Phase 1 only** from `docs/MASTERPLAN.md`: audit the workspace, preserve existing work, then establish or refine the minimal app shell and visual foundation. Do not implement Firebase social features, ML pose guidance, group chat, or a public feed in this run. If Phase 1 is already satisfied, report that and recommend the next phase instead of rewriting it.

## Required first actions

1. Inspect the file tree, `pubspec.yaml`, Flutter/Dart versions, Android/iOS configuration, existing tests, and Git status. Don't print secrets or private configuration contents.
2. Run `flutter doctor -v`, `flutter analyze`, and tests where valid. Separate pre-existing failures from changes you make.
3. State a short plan based on the actual repository. Preserve all useful existing code and user changes; do not `flutter create .` over an existing app without understanding its state.
4. Verify package versions and minimum SDK requirements against the installed Flutter/Dart versions before installing dependencies.
5. If a Flutter project must be created, use the installed stable SDK and a temporary/clean path strategy that avoids overwriting user files.

## Implementation requirements

- Use Dart/Flutter, Material 3, Riverpod, and `go_router` unless the existing project has a sound equivalent.
- Follow feature-first structure and the repository/view-model boundaries in `docs/TECH_STACK.md`.
- Implement a polished but small shell: Home, Explore, Friends/Challenges, Profile/Gallery, and a prominent Capture action. Adapt navigation if it feels cramped on narrow devices.
- Establish theme tokens from `docs/DESIGN_SYSTEM.md`, reusable buttons, empty/loading/error states, and semantic icon-button patterns.
- Use realistic empty states and original/simple placeholders. Do not present fake users, fake counts, or fake working backend operations as real functionality.
- Do not overbuild. Leave future features clearly deferred and use disabled/marked placeholders rather than dead controls that look functional.
- Do not wire Firebase until the phase requires it and configuration is confirmed. The standalone camera flow is designed to work without an account.

## Verification

Before finishing, run `dart format` on changed Dart files, `flutter analyze`, and relevant tests. If a simulator or device is unavailable, state which platform behavior remains unverified. Review responsive layout, text scaling, touch targets, contrast, semantics, reduced motion, empty/loading/error feedback, and privacy.

## Completion report

Report:
- Current Flutter/Dart versions and initial repository status.
- Phase/task completed and any skipped items.
- Files changed/created.
- Packages added and why.
- Commands run and actual results.
- Screens/device sizes tested.
- Risks, blockers, and the single next recommended phase.

Do not proceed beyond Phase 1 without a new instruction.
