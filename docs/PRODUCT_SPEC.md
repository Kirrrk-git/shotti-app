# Product Specification

## 1. Product summary

**Working codename:** Shotti (not a final brand or trademark check).

**One-line product:** A camera that helps people recreate the photos they love, then lets them save and share the results with people they care about.

**Core problem:** People have a visual reference but struggle to translate it into a camera position, framing, camera angle, or subject pose. Repeated trial-and-error leads to frustration and unnecessary retakes.

**Product promise:** Make it easier to go from “I want a photo like this” to a usable recreation, without needing photography expertise.

## 2. Initial target users

Primary: couples, friends, and solo creators who use saved inspiration photos for poses, travel photos, or social content.

Secondary, after validation: families recreating old photos; fitness progress photography; beginner photographers learning framing; small businesses and homeowners matching product/room angles.

Do not design the first release for every possible photography workflow. Human pose matching, architecture matching, document scanning, and product photography need different assumptions.

## 3. Product principles

1. **Camera first:** the overlay must be helpful before social or AI features exist.
2. **Fast to first success:** allow a user to try the core camera without creating an account.
3. **Local-first privacy:** no silent upload of reference images or live camera frames.
4. **Reference/result pairing:** the core unit of value is the inspiration and the recreation together.
5. **Helpful, not judgmental:** match feedback explains what to adjust; it does not rank a person's body or attractiveness.
6. **Progressive capability:** manual overlay → sensor leveling → approximate framing → on-device human pose guidance.
7. **Portable architecture:** Firebase is the first backend, not a reason to couple all app logic to Firestore.

## 4. Main user stories

- As a user, I can open the camera and test a reference image without creating an account.
- As a user, I can select a reference from my device, preview it over the camera, and adjust opacity, size, and position.
- As a user, I can see grid lines and a level guide while composing the shot.
- As a user, I can capture a photo where only the camera scene is saved, not the translucent overlay.
- As a user, I can compare the result with its reference, retake quickly, and keep the setup available.
- As a user, I can save locally and optionally share/export an image pair.
- As an authenticated user, I can back up selected reference/result pairs and share them privately with friends.
- As a user, I can invite someone to recreate a reference in a challenge and see their submission.
- As a user, I can control who sees my images, block/report users, and delete my data.

## 5. MVP scope

### MVP-A: camera prototype (highest priority)

- Camera permission flow and state handling.
- Front/back camera switching where supported.
- Import a reference using the system photo picker.
- Adjustable opacity with an accessible control and visible percentage/state.
- Move and scale reference; reset/center and lock/unlock overlay.
- Fit/crop behavior that respects the reference aspect ratio.
- Optional grid and sensor-based horizon/roll indicator.
- Capture, review, retake, and accept flow.
- Capture photo must not contain the overlay.
- Save to device gallery and share a result using native system UI.
- Graceful errors, loading feedback, and empty states.

### MVP-B: connected private gallery

- Firebase Authentication (email/password or provider sign-in selected after setup constraints are verified).
- Profile basics and account deletion path.
- Cloud Storage for explicit user-selected uploads; Firestore metadata.
- Personal reference/recreation gallery with private-by-default behavior.
- Friend requests/invites and friends-only post visibility.
- Reference/result pair post, reactions, and basic comments.
- Security Rules and emulator-based tests before shared features are deployed.

### MVP-C: differentiation and retention

- One-to-one and group recreation challenges.
- Shareable comparison cards and challenge-entry gallery.
- Optional streaks that tolerate missed days and can be turned off.
- Weekly inspiration prompt and personal memory recap.
- Basic push notifications with user preferences/quiet hours.

## 6. Explicitly deferred

Do not build these in MVP-A:

- Automated body pose matching, pose scores, or arrow recommendations based on ML.
- Automatic capture when pose is matched.
- General arbitrary-scene perspective matching.
- Group chat or full direct messaging.
- Public Explore feed and creator ranking systems.
- Video recreation, filters, advanced collage editor, monetization, subscriptions, advertising.
- Cross-device live camera collaboration.

These are future opportunities, gated by core camera usability and user validation.

## 7. Main screens and navigation

Use a bottom navigation pattern with 4 clear destinations and a visually prominent central capture action where platform layout permits:

- **Home:** primary “Start recreating” action, recent pairs, continue last setup, optional weekly challenge.
- **Explore:** curated/sample reference ideas grouped by Couples, Solo, Travel, Friends, and Creative. Use only licensed/user-generated media.
- **Capture:** central primary action opening the camera/selection flow.
- **Friends / Challenges:** friend activity, invitations, challenge entries. Messaging can be added later.
- **Profile / Gallery:** user's saved pairs, collections, visibility controls, settings.

Avoid overcrowding the bottom bar. A top-right activity icon can handle notifications in the connected phase. Validate whether 4 destinations plus a center capture button fits on small screens; reduce to 4 total destinations if it feels cramped.

## 8. Camera-screen specification

The viewfinder is full-screen and dark, prioritizing the image. Controls sit in legible, high-contrast surfaces without covering key subject areas unnecessarily.

- Top row: back/close, flash if supported, timer, more controls.
- Main viewfinder: live preview, ghost overlay, optional third/grid lines, level indicator.
- Overlay affordances: opacity control, drag to reposition, pinch or explicit handles to scale, reset/center, lock toggle, flip reference where useful.
- Bottom row: reference thumbnail/change reference, camera switch, large shutter, last capture thumbnail.
- Busy state: show capture progress; disable duplicate shutter presses.
- Error state: explain camera denial/unavailability and provide a system-settings path when available.
- On capture: preserve the selected reference and overlay setup so retakes are immediate.

Do not show all advanced controls at once. Keep the main shutter and opacity accessible; put infrequent options in a clear bottom sheet.

## 9. Review and comparison screen

- Show reference and result side by side, with a slider/reveal option on supported layouts.
- Primary actions: **Retake**, **Use photo**. Secondary actions: **Save**, **Share**, **Export comparison**.
- “Export comparison” is the only path that deliberately renders the reference into a combined image.
- Include save/share progress and actionable error states.
- Do not claim an AI match score exists in the manual MVP. If a future match indicator is added, explain it as an estimate and expose a non-score alternative.

## 10. Social interaction

The signature social loop is **Recreation Challenge**: send a reference, let one or more people recreate it, and preserve everyone's result together.

Start with private/friend spaces. Public content discovery should only follow moderation, reporting, blocking, safety tooling, and privacy review. Avoid engagement mechanics that punish users for not posting every day.

## 11. Success criteria for MVP-A

Test with 10–15 target users as exploratory usability research. Observe:

- Can first-time users import a reference and understand the overlay without help?
- Can they adjust opacity/position and capture successfully?
- Does the resulting photo stay clean, without the overlay burned into it?
- Do permission denial and app interruption recover safely?
- Does the overlay reduce confusion or unnecessary retakes compared with their normal process?
- Can users describe how they would save or share the pair?

Treat these sessions as directional, not statistically representative. Do not set arbitrary retention goals before the first real user data exists.
