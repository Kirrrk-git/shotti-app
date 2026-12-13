# SHOTTI: Product Identity, Experience, and UI/UX — Brutally Honest Critique & Product Blueprint

---

## Executive Verdict

Your concern is not just justified — **it actually understates how far SHOTTI has drifted from its own thesis.**

On paper ([PRODUCT_SPEC.md](PRODUCT_SPEC.md), [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md)), SHOTTI is a local-first, camera-first photographic recreation studio where *"the core unit of value is the inspiration and the recreation together"* and *"public follower/like counts"* are explicitly rejected.

In the actual running codebase, however, **SHOTTI has been assembled out of five recognizable consumer-social app clones**:
1. **Home** ([home_screen.dart](../lib/features/home/presentation/home_screen.dart)) is an **Instagram + TikTok feed clone** (circular Story rings, `"Add story"`, fake `12.3k` likes, repost counts, hashtags, and hardcoded fake notifications).
2. **Discover** ([discover_swipe_screen.dart](../lib/features/explore/presentation/discover_swipe_screen.dart), 3,375 lines) is a **Tinder / Bumble swipe-deck clone** (Scarlet X Dislike, Magenta Heart Love, Yellow Bookmark Save, Swipe-Up to Burger Menu).
3. **Search** ([explore_screen.dart](../lib/features/explore/presentation/explore_screen.dart), hidden at `/search`) is a **Pinterest masonry clone** (`"Inspired by..."`, `"See less"`, `"Download image"`, `"Report image"`).
4. **Profile** ([profile_gallery_screen.dart](../lib/features/profile_gallery/presentation/profile_gallery_screen.dart)) is a **TikTok / X creator-profile clone** (cover banner, fake `Followers`/`Following` counters, and fabricated `2.2K` eye-icon view counts stamped onto the user's own private local photos).
5. **Camera** ([camera_screen.dart](../lib/features/camera/presentation/camera_screen.dart) + [bottom_mode_carousel.dart](../lib/features/camera/presentation/widgets/bottom_mode_carousel.dart)) is a **Snapchat / Instagram lens camera clone** (a color-filter carousel orbiting the shutter ring, while SHOTTI's actual reference-alignment tools are hidden in a top-right hamburger dropdown).

**The deepest finding is not visual — it is architectural and behavioral:** right now, `Reference → Recreation` is treated as a *secondary modal tool* tucked behind a social-media shell, rather than the organizing principle of the app. Worse, an enormous amount of engineering energy has gone into flashy micro-animations (3,375-line GPU cloth-vacuum warps, 782-line video-aperture splash tracking, 2,245-line parallax onboarding stages) that create an **illusion of product polish while core product loops remain fragmented, duplicated, or stubbed with fake social metrics.**

At the same time, I will challenge two likely assumptions:
- **Do not strip SHOTTI down into a bare utility camera.** A pure overlay tool has a low usage ceiling (opened once a month on vacation, then forgotten). Social and inspiration features *do* belong in SHOTTI — just **recreation-native** ones, not broadcast-social ones.
- **Do not copy Yope's raw spontaneity.** Yope is a useful teacher for *product focus and anti-vanity restraint*, but its core photography philosophy (*"don't perform, snap instantly"*) is the exact opposite of SHOTTI's (*"compose intentionally from a reference"*).

---

## 1. Grounded Understanding of SHOTTI as Built

To critique honestly, every claim below distinguishes **Verified Codebase Facts**, **Interpretations**, and **Proposed Directions**.

### What SHOTTI Actually Does Today (Verified in Code)
- **Entry & Boot** ([app.dart](../lib/app/app.dart), [splash_screen.dart](../lib/features/splash/presentation/splash_screen.dart)): Plays a 3.2-second video (`shotti_splash_v2.mp4`) with a custom keyframed `'o'` aperture zoom portal into `/onboarding` (first launch) or `/home` (returning).
- **Onboarding** ([onboarding_screen.dart](../lib/features/onboarding/presentation/onboarding_screen.dart), [onboarding_motion_stages.dart](../lib/features/onboarding/presentation/widgets/onboarding_motion_stages.dart)): 4 passive/semi-interactive swipe pages (`Turn inspiration into your own shot` → `Match any frame in real time` → `Post, save, and inspire friends` → `Join weekly prompts, create your streak`), ending with `Start Shooting` (preloads sample #2 into `/capture`) or `Explore Home` (`/home`). Notably, the earlier interactive camera-coach beat (`OnboardingCameraCoachBeat`) and 5-page clay onboarding widgets (`lib/core/widgets/clay/`, `onboarding_*_beat.dart`) still sit in the repo as **orphaned dead code**.
- **Navigation Shell** ([app_router.dart](../lib/app/router/app_router.dart), [app_shell.dart](../lib/features/shell/presentation/app_shell.dart)): `StatefulShellRoute` with 4 swipeable tabs (`Home`, `Discover`, `Challenges`, `Profile`) + centered Coral-Berry circular Camera FAB pushing `/capture`. Two additional full screens exist outside the tab bar: `/search` (`ExploreScreen`, reached via Home's top-right search icon) and `/friends` (`FriendsChallengesScreen`, **2,780 lines** buried inside `/search`'s top-right burger menu!).
- **Camera Core** ([camera_screen.dart](../lib/features/camera/presentation/camera_screen.dart), [camera_controller.dart](../lib/features/camera/presentation/camera_controller.dart), [ghost_overlay_layer.dart](../lib/features/camera/presentation/widgets/ghost_overlay_layer.dart)): Genuine, solid technical foundations — clean separation of `CameraPreview` from `GhostOverlayLayer` (overlay never burns into `takePicture()`), normalized `OverlayTransform` (opacity, scale, offset, horizontal flip, lock, visibility), `ImageContourService` for `Outline` mode, accelerometer `HorizonLevelOverlay`, tap-to-focus + exposure drag/lock, pinch/preset zoom, and self-timer.
- **Post-Capture Review** ([review_screen.dart](../lib/features/review/presentation/review_screen.dart)): 4-tab dark review (`Split Wipe`, `Side by Side` default, `Recreation`, `Reference`), a post-capture filter + intensity strip (`PhotoFilterStrip`), explicit `Export side-by-side comparison`, `Retake` (deletes unsaved temp file, preserves reference & overlay transform), and `Save to photos` (saves to device gallery + persists `RecreationPair` to local SQLite).
- **Local & Cloud Data** ([recreations_controller.dart](../lib/features/recreations/presentation/recreations_controller.dart), [recreation_detail_sheet.dart](../lib/features/recreations/presentation/widgets/recreation_detail_sheet.dart), [firebase_auth_repository.dart](../lib/features/auth/data/firebase_auth_repository.dart)): Local SQLite stores `RecreationPair` including exact overlay transform parameters (`opacity`, `scale`, `dx`, `dy`, `isFlipped`), enabling 1-tap `"Recreate again"` restoration! Cloudinary backup, Firebase Auth, Firestore friendships/posts/challenges exist in repositories, though much of the UI still renders hardcoded demo data (`DemoShowcaseCatalog`).

### The Core Disconnect
Look at the central concept: **Reference → Recreation**.
In the current app, that relationship is **only genuinely alive in two places**:
1. `RecreationReferenceStage` ([recreation_reference_stage.dart](../lib/core/widgets/recreation_reference_stage.dart)) — the stacked-print thumbnail swap + recreate icon on cards.
2. `GhostOverlayLayer` + `ReviewScreen` + `RecreationDetailSheet` — the actual capture/compare/restore loop.

Everywhere else — boot, home feed, stories, notifications, discover swiping, profile stats, view counts, search menus, and even the bottom half of the camera — **the app behaves like a generic social network.**

---

## 2. Product Identity and Positioning

### Brutal Diagnosis: What SHOTTI Feels Like Today
Open SHOTTI as a first-time user who skips onboarding and lands on `/home`:
- You see `"Good morning, Local Guest"`, a notification bell with an unread red dot (hiding 3 fake notifications claiming strangers liked and reposted photos you never took), circular Instagram Story rings (`Add story`, `Mika`, `Kenji`, `Aira`), and a vertical scroll of full-bleed photos with `12.3k` hearts, `250` repost arrows, and comments.
- Nowhere on `Home` does the screen say *"Pick a reference photo to recreate"* or *"Continue your last shoot."*
- Tap `Discover` and you are playing Tinder on photography cards.
- Tap `Profile` and you are told you have `60 Followers`, `18 Following`, and `2.2K` views on a brand-new local guest account.

**Verdict:** A new user cannot distinguish SHOTTI's identity from a niche Instagram/VSCO/Lemon8 clone until they accidentally notice the tiny 44×56px thumbnail in the top-left corner of a feed card or stumble into the camera. Even in the camera, they open in `Normal` mode staring at a Snapchat filter carousel (`camera · warm · kindred · crisp · mist · matte · mono`).

### Why This Happened (Interpretation)
Two forces pulled SHOTTI off course:
1. **UI-kit gravity:** Comments throughout the codebase explicitly reference generic consumer UI kits (*"modeled on the Shotti editorial reference"*, *"matching Image 1 right screen"*, *"inspired by happn and Explorer refs"*, *"Social Kits sajon.co"*). Borrowing screen layouts from dating apps, creator networks, and video feeds quietly imported **their product identities** along with their aesthetics.
2. **Demo-data inflation:** To make the prototype look "alive" before backend users exist, every screen was padded with fake `12.3k` likes, fake followers, fake view counts, a `3w streak`, and fake notifications. Fake broadcast vanity metrics actively poison a product's psychology — they signal *"this is a clout-chasing social feed"* even when `DESIGN_SYSTEM.md` explicitly forbade it.

### What Genuinely Differentiates SHOTTI
SHOTTI sits in an **unclaimed, genuinely useful space** between three saturated categories:
- **Pinterest / Instagram Saves / TikTok Bookmarks** help you *collect* photo inspiration — then abandon you the second you open your camera.
- **Native / Pro Cameras (iPhone Camera, Halide, Dazz Cam)** help you *shoot* — with zero memory of the composition or pose you were trying to achieve.
- **Photo Editors (Lightroom, VSCO, Tezza)** help you *grade after the fact* — when a bad angle, awkward crop, or wrong framing is already unfixable.

**SHOTTI's real positioning:**
> **The Reference Camera.** The only camera built around the photo you already have in your head (or your screenshots folder) — turning inspiration into a live framing guide, a clean capture, and a side-by-side story you can keep or recreate with the people you shoot with.

Notice the real-world human scenario from [PRODUCT_SPEC.md](PRODUCT_SPEC.md):
- A couple on a trip: *"Can you take a photo of me like this Pinterest shot?"* — instead of 15 frustrating retakes and arguments over angles, you load the reference, hand them the phone, and they line up the outline in 10 seconds.
- Friends recreating a childhood photo, a travel landmark, or a weekly creative brief together.
- A solo creator or café shooter matching a pose, flat-lay geometry, or architectural symmetry using the self-timer + ghost guide.

**Every screen in SHOTTI should feel built for *that* human moment.**

---

## 3. Reference Analysis: Yope (`https://yope.app/`)

### What Makes Yope Cohesive and Recognizable
Based on Yope's positioning (`yope.app`) and product structure:
1. **Radical Thesis Clarity (*"Don't perform, just yope"*):** Yope defines itself by what it *refuses* to include — no public explore feed, no follower counts, no public profiles, no algorithmic ranking, no filters, no performance anxiety.
2. **One Atomic Product Unit:** Everything revolves around **private close-friend groups** and their shared **Wall** (an evolving visual collage/recap of the group's snaps). Every interaction — camera, chat, lock-screen widget, streaks — feeds that single object.
3. **Minimal, Task-Locked Navigation:** No bloated multi-tab social portal. The chrome exists strictly to move between capturing and your close circles.
4. **Ambient, Low-Friction Loop:** Lock-screen widgets / Live Activities pull users back organically because the value comes from *real people you care about*, not artificial engagement hooks.

### Where Yope Is a GREAT Teacher for SHOTTI — and Where Copying Yope Would HURT SHOTTI

| Dimension | Yope's Principle | Transfer to SHOTTI? | Why |
| :--- | :--- | :--- | :--- |
| **Product Focus** | Every screen serves one atomic object (Group Wall). | **YES — Crucial** | Every screen in SHOTTI must serve one atomic object: the **Reference → Recreation Pair (Shoot)**. |
| **Anti-Vanity Restraint** | Zero public follower counts, zero view counts, zero algorithmic clout feeds. | **YES — Crucial** | SHOTTI's fake `12.3k` likes, `60 Followers`, and `2.2K` views directly contradict its identity and `DESIGN_SYSTEM.md`. |
| **Intimate Social Graph** | Small circles (partners, best friends, travel crew) instead of public broadcasting. | **YES — Crucial** | People actually recreate photos *with* partners and close friends, not for 12,000 strangers. |
| **Photography Philosophy** | Raw, unfiltered, instant, zero-planning, chaotic snapshots. | **NO — Opposite** | SHOTTI is about **intentional composition, deliberate framing, and craft**. Imitating Yope's chaotic spontaneity would ruin SHOTTI's precision. |
| **Editing / Visual Craft** | Rejects curation and staging. | **NO — Opposite** | SHOTTI exists precisely to help people *succeed* at staged/inspired compositions without feeling intimidated. |
| **No Reference Discovery** | Purely closed groups; no browsing inspiration. | **PARTIAL / CAUTION** | Yope needs no inspiration library because friends' lives *are* the prompt. SHOTTI *does* benefit from a curated reference/lookbook catalog — **as long as it behaves like a Photographer's Reference Book, not a Tinder/Instagram feed.** |

**The real lesson from Yope:** Yope feels unmistakably like *Yope* because **its navigation, empty states, camera, and social layer all obey the same opinionated philosophy.** SHOTTI currently has an opinionated thesis in `docs/`, but an unopinionated, copy-pasted social-media skeleton in `lib/`.

---

## 4. Critique of the Entire Information Architecture & Navigation

### Current Navigation Map (Verified in [app_router.dart](../lib/app/router/app_router.dart) & [app_shell.dart](../lib/features/shell/presentation/app_shell.dart))

```text
Bottom Dock (4 swipeable tabs + centered Camera FAB):
  [Tab 0] Home        (/home)       -> HomeScreen (IG Stories + TikTok-style endless feed)
  [Tab 1] Discover    (/explore)    -> DiscoverSwipeScreen (Tinder 4-way card deck)
  [FAB]   Camera      (/capture)    -> CameraScreen (pushed over shell)
  [Tab 2] Challenges  (/challenges) -> ChallengesScreen (Hero banner + Pair Studies / Active Briefs / My Entries)
  [Tab 3] Profile     (/profile)    -> ProfileGalleryScreen (Cover + Followers/Following + Creations/Collections/Saved)

Hidden / Disconnected Routes:
  /search   -> ExploreScreen (Pinterest masonry + search + burger menu)  [only via Home's top-right search icon]
  /friends  -> FriendsChallengesScreen (2,780-line Friends Feed + People) [buried inside /search's burger menu!]
```

### Brutal Critique of Every Destination

1. **`Home` (`/home`) — Redundant, Misaligned, and Actively Harmful to Identity**
   - **What's wrong:** It is an endless synthetic social feed (`baseFeed.length * 10` loops 6 cards 10 times!). It puts your *own* saved local photos into the feed with fabricated `42` likes and a fake comment from `"Mika"` ([home_screen.dart](../lib/features/home/presentation/home_screen.dart#L106-L124)). It has an `"Add story"` circle that just opens `/capture` — even though SHOTTI **has no Stories feature**. It has zero path to import a reference from your phone or resume your last camera setup.
   - **Verdict:** **Replace completely.** Home should NOT be an Instagram feed.

2. **`Discover` (`/explore`) vs. `Search` (`/search`) — Split-Brain Discovery**
   - **What's wrong:** You built **two completely separate reference-discovery screens** with conflicting interaction models:
     - `Discover` is a Tinder card-swipe game where you *dislike* (X) or *love* (Heart) reference photos one by one, with a hidden "Maybe Later" swipe-up flying into a burger menu. Photographers choosing a reference want to **scan visually and filter by context** (e.g., *"I'm at a café right now"*, *"couple standing pose"*, *"sunset silhouette"*), NOT play hot-or-not one card at a time!
     - `Search` (`ExploreScreen`) actually has the right functional model (search bar + category filters + browsable masonry + save + `"Use Reference in Camera"`), yet it is **hidden behind a tiny icon on Home** instead of being the actual reference browser!
   - **Verdict:** **Eliminate the Tinder swipe paradigm as a primary tab.** Consolidate reference browsing, filtering, searching, importing, and saved lookbooks into **one dedicated `References` (or `Library`) destination**.

3. **`Challenges` (`/challenges`) vs. `Friends` (`/friends`) — Fragmented Social Layer**
   - **What's wrong:** `ChallengesScreen` is actually one of the most SHOTTI-aligned screens conceptually (`Pair Studies`, `Active Briefs`, `My Entries`, side-by-side REF/SHOT cards), **but**:
     - It hardcodes a fake `'3w streak'` badge for every user ([challenges_screen.dart](../lib/features/challenges/presentation/challenges_screen.dart#L263)).
     - `"Propose Weekly Challenge"` asks normal mobile users to paste a raw `Reference Image URL (https://...)` ([challenges_screen.dart](../lib/features/challenges/presentation/challenges_screen.dart#L108-L114)) instead of picking an image from Photos or Saved References!
     - Meanwhile, `FriendsChallengesScreen` (`/friends`) — a massive 2,780-line screen implementing real Firestore friendships, friend requests, and friends' recreation posts — is **almost unreachable**, buried 2 levels deep inside `/search`'s burger menu!
   - **Verdict:** **Consolidate Challenges + Friends into one coherent, recreation-native `Circle` (or `Prompts`) destination** — where private friend shoots and weekly recreation prompts live together, centered around *"shoot this reference together."*

4. **`Profile` (`/profile`) — Identity Confused Between Creator Clout & Personal Archive**
   - **What's wrong:** Your own saved recreations (the actual output of the entire app!) are pushed to Tab 4 under a TikTok-style profile header with fake `Followers` (`friendsCount * 12`), fake `Following` (`saved + 18`), fake view counts (`2.2K`), and demo photos mixed right into your `Creations` grid! Worse, editing your display name/bio in `_showEditProfileSheet` only mutates local `_customName`/`_customBio` state and disappears on app restart.
   - **Verdict:** **Split personal photography work from account settings.** Your saved `Reference → Take` pairs and `To-Shoot` queue are **core workflow assets**, not buried profile vanity. Account/settings/cloud sync belong in a clean top-bar Profile/Account sheet or dedicated Settings route.

5. **Shell Interaction Conflict: `AppShellPager` Horizontal Swipe**
   - Swiping horizontally to switch top-level tabs (`AppShellPager`) fights horizontal carousels, swipe-to-compare curtains, and card decks (forcing the fragile global `AppShellPager.isSwipeLocked` static hack). Standard bottom-nav switching (without full-screen horizontal tab paging) eliminates gesture collisions and makes in-screen gestures (like split-wipe comparison on cards!) reliable.

### Structural Navigation Options & Trade-Offs

| Architecture | Structure | Pros | Cons / Trade-Offs |
| :--- | :--- | :--- | :--- |
| **Option A: Workbench-First `3 + Camera` (Recommended)** | **1. Studio** (Home workbench: Import Reference, Resume Setup, To-Shoot Queue, Your Pairs) · **2. References** (Unified Search + Curated Reference Book + Saved) · **[Center Camera]** · **3. Together** (Private Friend Recreations + Recreation Challenges/Prompts). Account/Settings in top-right avatar pill. | Every tab directly serves `Reference → Recreation`. Eliminates Instagram-feed Home, Tinder Discover, and TikTok Profile vanity. Zero overlap between tabs. Clean, uncrowded mobile dock. | Requires re-architecting `HomeScreen` and retiring `DiscoverSwipeScreen`. Social feed is no longer the default launch screen (a *feature*, not a bug, for SHOTTI). |
| **Option B: Camera-First Launch (Snapchat / Halide-adjacent)** | App launches directly into **Reference Viewfinder** with pull-up Reference Tray; swipe left for **Studio (Pairs)**, swipe right for **Together (Prompts/Friends)**. | Maximum speed to capture; unmistakable camera-first identity from frame 1. | Cold-launch camera init + permission wall hurts first-run exploration and battery when user just wants to browse/review pairs; harder to discover curated references. **Better offered as an opt-in setting ("Open directly to Camera") for returning users.** |
| **Option C: Retuned 4-Tab Shell** | Keep 4 tabs (`Studio`, `References`, `Challenges`, `Gallery`) + Center Camera; remove fake metrics and `/search` duplication. | Lowest router/test migration cost; keeps `StatefulShellRoute` 4-branch shape. | Forces artificial separation between `Studio` (Home) and `Gallery` (Profile) — leading to either redundant grids or temptation to refill Home with a generic social feed. |

**Recommendation:** Adopt **Option A (`Studio · References · [Camera] · Together`)** with a clean top-right Account/Profile pill, plus an optional setting in Account Preferences for power users to **"Launch straight into Camera."**

---

## 5. Reimagining the Complete End-to-End Product Experience

### A. First Launch & Onboarding
- **Current reality:**
  1. A **3.2-second video splash** plays on *every single cold launch* ([splash_screen.dart](../lib/features/splash/presentation/splash_screen.dart)). On launch #1 it feels cinematic; by launch #15 when a user quickly wants to capture a sunset shot before the light dies, a 3.2-second unskippable video becomes infuriating friction.
  2. Onboarding ([onboarding_screen.dart](../lib/features/onboarding/presentation/onboarding_screen.dart)) devotes **Page 2** to *"Post, save, and inspire friends"* (with a purple `#6B3EC7` accent not even in the brand palette!) and **Page 3** to *"Join weekly prompts, create your streak."* Half of onboarding pitches a social network instead of demonstrating *how effortless reference-guided shooting is*.
  3. Worse, the interactive camera coach (`OnboardingCameraCoachBeat`) was removed in favor of passive scrolling marquees.
- **What it should be:**
  - **Splash:** Full 1.2–1.6s signature iris reveal on first launch only (or skippable on tap); near-instant lightweight boot (`<400ms`) on returning launches so SHOTTI feels like a fast camera tool.
  - **Onboarding (3 crisp, purposeful beats, <20 seconds total):**
    1. **The Promise (Interactive Split Reveal):** *"Have a shot in mind? Recreate it cleanly."* Users immediately drag a real `Reference ↔ Recreation` split curtain on a relatable everyday photo (portrait / café / travel).
    2. **The Magic (Interactive Mini-Guide):** *"Overlay it live — your photo stays clean."* Users slide opacity or toggle `Ghost ↔ Outline` directly over a mock viewfinder and tap shutter once to *feel* that the guide guides framing without burning into the saved shot.
    3. **Start Your First Shoot (Actionable Finale, not passive marketing):** Three honest, clear paths:
       - **Pick a photo from my gallery** (the #1 real-world intent — opens system photo picker directly into Camera!).
       - **Try a sample reference in Camera** (zero-friction instant demo).
       - **Explore Studio first** (enters Studio as guest; subtle `"Sign in"` link in top-right).

### B. Guest Experience
- **Current reality:** Guest mode is technically supported (camera works without login, SQLite saves locally), which is **one of SHOTTI's biggest strengths**. However, the UI undermines it:
  - Guest users are called `"Local Guest"` (`@local_studio`) with fake `60 Followers`, fake `18 Following`, fake `3w streak`, and fake notifications — making guest mode feel like a deceptive mockup rather than a real private studio.
  - Clicking `"Continue as Guest"` in `AuthModalSheet` calls `signInAnonymously()` (which fails if Firebase is offline/unconfigured!), even though the user is *already* using the app locally as a guest — creating two confusing "guest" states (unauthenticated local vs. Firebase anonymous).
- **What it should be:**
  - **Local-first by default, zero "Anonymous Auth" jargon.** Everything a solo user needs — importing references, saving a To-Shoot queue, shooting with Ghost/Outline guides, comparing, saving `Reference → Take` pairs to local Studio, and exporting side-by-side cards — works **100% offline with zero account and zero fake stats.**
  - Show a truthful, reassuring studio badge: *"Saved on this device · Private"*, not `@local_studio · 60 Followers`.

### C. Sign-Up, Sign-In, and Continuity
- **Current reality (Critical Technical & UX Gap):**
  - `AuthModalSheet` only appears when triggered from Settings/Profile, Onboarding, or tapping `+` in Challenges.
  - In [firebase_auth_repository.dart](../lib/features/auth/data/firebase_auth_repository.dart#L94), `registerWithEmailPassword` calls `createUserWithEmailAndPassword` rather than linking an anonymous session (`linkWithCredential`), and [recreations_controller.dart](../lib/features/recreations/presentation/recreations_controller.dart) has **no automatic local-to-cloud sync or migration prompt** when a guest creates an account.
  - Worse, `AuthModalSheet` is email/password only (high friction on mobile compared to Google/Apple sign-in when ready) and houses `"Replay onboarding"` inside an authentication modal — a strange IA placement.
- **What it should be:**
  - **Value-triggered authentication:** Ask for an account *only* at the exact moment cloud identity adds real value: (1) Backing up Studio pairs to cloud, (2) Sharing a pair or sending a `"Shoot This"` challenge to a friend, or (3) Joining a synced weekly challenge.
  - **Seamless continuity:** When a local guest creates an account, explicitly preserve their local SQLite `RecreationPair`s and saved references, and offer a clear opt-in toggle: *"Back up your X local recreations to your account? (Private by default)"*.

### D. First-Time Experience Inside the App
- **Current reality:** Dropping a brand-new user into an infinite feed of 6 strangers' photos with `12.3k` likes gives them **no obvious first action to recreate a photo** except the unlabeled camera FAB at the bottom.
- **What it should be:** Landing on **Studio** when you have 0 recreations should present a **clean, calm, purpose-built Photographer's Desk**:
  1. Primary hero card: **"Start a Recreation"** with two crystal-clear buttons: **`Pick from Photos`** (imports any screenshot/inspiration straight into the viewfinder) and **`Try a Sample`** (loads a curated reference with framing tips).
  2. **Starter Reference Pack** (3–4 high-craft, distinct scenarios: *Portrait*, *Café Flat-Lay*, *Street Symmetry*, *Golden Backlight*) — tapping any card previews its framing recipe and launches straight into Camera.
  3. Zero fake notifications, zero fake streaks, zero fake followers.

### E. Everyday Usage & Returning Users
- **Current reality:** Nothing connects yesterday's session to today's. If you saved 4 references to shoot on your weekend trip, they sit in Tab 4 (`Profile → Saved`) mixed under fake stats, with no "Ready to Shoot" workflow. If you captured a shot and want to refine it later, `Home` buries it inside an endless loop of demo posts.
- **What makes users return to SHOTTI naturally:**
  1. **The "To-Shoot Queue" (Saved References as Active Intent):** Users constantly screenshot poses, café shots, and travel angles during the week (from Pinterest, Instagram, TikTok) and forget them when they arrive at the location. SHOTTI should act as their **pre-shoot staging board** — share/import inspiration into SHOTTI anytime, and when you open the app on location, your **To-Shoot Queue** is right there at the top of Studio (and inside the Camera's Reference Tray!).
  2. **Resume Last Setup:** If you were tweaking an overlay transform or took 2 attempts at a shot, Studio surfaces *"Continue: Café Flat-Lay (2 takes)"* with 1 tap back into the exact framing setup.
  3. **Paired Memory Archive (Multi-Take Continuity):** Instead of flat single photos, returning users build a **Studio Archive of `Reference → Best Take` pairs** (optionally grouped into Shoot Sets like *"Kyoto Trip"*, *"Weekend Coffee"*, *"Couple Poses"*).
  4. **Weekly Prompt & Friend Sends:** A low-pressure weekly creative brief (and friend-to-friend *"Try recreating this"* sends) gives users a fun reason to open the camera on an ordinary week without punishing daily streak anxiety.

### F. Complete Experience Beyond the Camera
Right now, the surrounding screens feel like **four separate apps** stapled together:
- You save a reference in `Discover` (via Tinder cloth-vacuum) OR `Search` (via Pinterest popover) → it goes into `savedLookbookProvider` → to find it again you go to `Profile → Saved` (which has no direct relation to `Camera`!) → when you open `Camera`, **you cannot even access your Saved References or Sample References from inside the Camera!** (`BottomModeCarousel`'s `gallery` button ONLY opens the OS system photo picker!)
- That single broken link summarizes the whole app: **Reference discovery, Saved references, Camera, Review, and Personal archive do not form a continuous loop.**

A cohesive loop connects them directly:
`Import / Browse / Friend Send` → `To-Shoot Queue (optional)` → `Reference Viewfinder (with live in-camera Reference Tray!)` → `Compare & Pick Best Take` → `Local Studio Pair` → *(optional)* `Export Comparison Card` or `Share to Circle / Prompt`.

---

## 6. The Camera Experience — Deep Critical Audit

Your intuition here is **spot on**. Here is the exact, line-by-line reason `CameraScreen` ([camera_screen.dart](../lib/features/camera/presentation/camera_screen.dart)) feels like a generic social-media camera with overlays bolted on top:

### What Makes the Current Camera Feel Generic (Verified in Code)
1. **The Centerpiece of the Bottom Deck Is a Snapchat/Instagram Filter Carousel (`BottomModeCarousel`):**
   - Look at [bottom_mode_carousel.dart](../lib/features/camera/presentation/widgets/bottom_mode_carousel.dart#L13-L17): `[gallery] ( [SHUTTER RING] ) [warm] [kindred] [crisp] [mist] [matte] [mono]`.
   - Swiping the shutter area cycles **Instagram-style color filters** (`warm`, `kindred`, `crisp`, `mist`, `matte`, `mono`) — a feature `docs/PRODUCT_SPEC.md` explicitly **deferred**!
   - Even worse, **when you swipe to any filter, the `gallery` button fades out and disappears** (`opacity = 1.0 - page * 1.15`).
   - Color filters are a generic, commoditized social-camera trope. Putting them in the single most valuable thumb zone in the entire app screams *"I am a filter selfie camera,"* not *"I am a Reference Recreation camera."*

2. **The Reference Picker Is Misleading, Hidden, and Incomplete:**
   - The bottom-left circle is labeled `gallery` and shows your **last captured photo** (`recentPhotoPath`) when no reference is loaded ([bottom_mode_carousel.dart](../lib/features/camera/presentation/widgets/bottom_mode_carousel.dart#L253-L263)). Every smartphone user on earth expects that thumbnail to **open their captured photos** — instead, tapping it opens the OS file picker to import a reference!
   - Meanwhile, **`SampleReferenceSheet` is completely orphaned** — you cannot pick a sample reference OR access your `Saved` lookbook references from inside the camera at all!
   - When opening `/capture` directly from the bottom FAB without a pre-selected reference, the camera defaults to `CameraViewMode.normal` with **zero prompt or affordance to add a reference**. Tapping `Ghost` or `Outline` just flashes a 1.6-second toast (*"Pick a photo in Gallery to overlay"*).

3. **SHOTTI's Signature Reference Tools Are Buried Behind a Top-Right Hamburger Menu:**
   - Look at `_StudioBurgerSheet` ([camera_screen.dart](../lib/features/camera/presentation/camera_screen.dart#L1375-L1530)): `Aspect Ratio`, `Timer`, `Grid`, `Lock Guide`, `Mirror Guide`, and `Reset Guide` are all stuffed inside a top-right 3-line dropdown menu — the hardest corner to reach one-handed!
   - And `HorizonLevelOverlay` cannot even be toggled in that menu (it's stuck on `isLevelerEnabled = true` with no UI toggle).
   - **Auto-match aspect ratio to reference** doesn't exist — if your reference is `4:3` or `1:1` and your viewfinder is `Full` (20:9), the reference sits letterboxed in the middle of a tall preview while the camera shoots the full sensor, breaking framing accuracy!

4. **Gesture & Interaction Hazards Inside the Viewfinder:**
   - When a reference is unlocked (`GhostOverlayLayer`), a 2-finger pinch scales the **reference overlay** — which silently hijacks **camera pinch-to-zoom** on the underlying `GestureDetector`! Users have no clear mental model of whether pinching zooms the lens or resizes the guide.
   - Dragging a guide downward near the bottom triggers a `"Drop here to remove"` trash zone ([ghost_overlay_layer.dart](../lib/features/camera/presentation/widgets/ghost_overlay_layer.dart#L319-L322)) — meaning a user simply trying to nudge their reference image lower in the frame can **accidentally delete their reference and lose their transform**!
   - `GhostOverlayLayer` has `isPeekingLive` wired in its API, yet `camera_screen.dart` hardcodes `isPeekingLive: false` ([camera_screen.dart](../lib/features/camera/presentation/camera_screen.dart#L575)) — so the ultra-useful **"press & hold to peek live without overlay"** interaction is disabled!

5. **Post-Capture Review (`ReviewScreen`) Feels Like a Generic Editor Screen, Not a Recreation Studio:**
   - Defaulting to a Material `AppBar` + 4 scrollable text tabs (`Split Wipe | Side by Side | Recreation | Reference`) + a filter strip + `"Export side-by-side comparison"` text link + `Retake` / `Save to photos` splits vertical height awkwardly, shrinking the actual photos!
   - After saving, there is **no natural continuation** — no `"Keep Shooting (Next Take)"`, no `"Done (View in Studio)"`, no `"Send to Friend / Submit to Prompt"`. The `Save to photos` button simply disables into `Saved to photos` and leaves you stranded on the review screen.

### What Is Actually Working Well in the Camera (Preserve!)
- **Clean capture invariant:** `GhostOverlayLayer` sits strictly above `CameraPreview`; `takePicture()` always saves an unpolluted original photo.
- **Outline stencil extraction (`ImageContourService`):** Genuinely differentiating and super practical when a photo overlay obscures lighting/faces.
- **Normalized `OverlayTransform` + persisted opacity + `Retake` preservation:** Smart engineering that directly supports real-world shooting.
- **Horizon leveler (`HorizonLevelOverlay`) & tap-to-focus/exposure reticle:** Tactile, crisp, and genuinely helpful for photography.
- **Split-wipe & side-by-side review + explicit comparison export:** Conceptually strong — just needs tighter layout and flow integration.

### How to Make SHOTTI's Camera Unmistakably Purpose-Built (Without Sacrificing Usability)
Keep standard camera ergonomics where muscle memory expects them (bottom-center shutter, tap-to-focus, lens flip, flash), and **reclaim the camera's hierarchy for Reference → Recreation**:

1. **Replace the Snapchat Filter Carousel with the Reference Dock:**
   - **Left of Shutter:** **Reference Slot** (a crisp rounded-rectangle print card showing the active reference thumbnail with a subtle `"Ref"` badge, or a clear `+ Reference` dashed viewfinder frame when empty). Tapping opens the **In-Camera Reference Tray** (3 tabs: `Photos` [system picker], `Saved` [your To-Shoot Queue], `Samples` [curated presets]) — zero leaving the camera!
   - **Center:** Tactile **Shutter Button** (no color-filter orbs orbiting it! Color grading belongs optionally in Review, or as a secondary utility, NEVER usurping the shutter).
   - **Right of Shutter:** **Last Take Thumbnail** (shows your actual captured photo(s) from this session; tapping opens Review — restoring standard smartphone muscle memory!).
2. **Make Guide Mode + Framing Precision First-Class Instruments:**
   - Directly above the shutter deck, **one clean Guide Rail** (only active/prominent when a reference is loaded, or offering a 1-tap `Add Reference` pill when empty):
     - **Mode selector:** `Ghost` · `Outline` · `Split` *(live 50/50 split viewfinder!)* · `Off` *(pure camera)*.
     - **Inline Opacity Slider** (with live `%` readout and **Hold-to-Peek-Clear** button so you can flash the live scene cleanly before pressing shutter).
   - **Active Reference Quick-Strip (compact contextual toolbar tucked cleanly at top-left or expandable from the Reference pill):** `Lock/Unlock` (clearly separates *"Adjust Guide"* mode from *"Shoot / Zoom Camera"* mode so pinch gestures NEVER collide!), `Mirror`, `Match Frame Ratio` (auto-matches viewfinder ratio to the reference's aspect ratio!), and `Reset`.
   - **Remove accidental drag-to-delete** on the guide overlay; removing a reference should be an explicit, intentional tap (`×` on the Reference Pill or `"Clear reference"` in the Reference Tray).
3. **Top Camera Bar — Optical Tools Only:**
   - `[Close]` · `[Ratio Pill: 3:4 / 4:5 / 9:16 — auto-matched to Ref]` · `[Timer]` · `[Grid / Level]` · `[Flash]` · `[Flip Lens]` (keep top bar uncluttered, max 4–5 crisp controls, no mysterious 3-line burger menu hiding core guide controls).
4. **Add a Real-World Killer Feature Grounded in Existing Capabilities: "Director / Split View" & "Multi-Take Session":**
   - Because `OverlayTransform` and `ReviewScreen` already exist, allow taking **2–3 quick takes against the same reference** without forcing a full save-and-exit after every shutter press — then pick the winning take in Review via **Split Wipe** (make `Split Wipe` the default tab, with 1-tap toggle to `Side by Side`), save the winning `Reference → Take` pair cleanly to Studio, and either **Done** or **Share / Export Diptych**.

---

## 7. Complete Visual and UI/UX Design Audit

### 1. Visual Identity & Design-System Split Personality
Right now, SHOTTI has **three conflicting visual systems** running simultaneously across its screens:

| Visual System | Where It Lives | Visual Traits | Problem |
| :--- | :--- | :--- | :--- |
| **System 1: "Heartbeat" Editorial Studio** | `AppTheme`, `ChallengesScreen`, `ExploreScreen`, `AppShell` | `#FFFBF7` warm cream canvas, `#C92450` coral-berry, hairline `#E9DDD6` borders, `PlusJakartaSans` + `JetBrainsMono` telemetry. | Actually strong, cohesive, and photo-friendly — **this should be the single source of truth.** |
| **System 2: Kinetic Pastel / 3D Satin Clay** | `OnboardingScreen`, `onboarding_motion_stages.dart`, orphaned `lib/core/widgets/clay/` | `#DD1666` / `#F82F7C` pop pink, `#FFE0F1` blush washes, `#6B3EC7` random purple accent on Page 2, soft pastel blobs, 3D depressible lips. | Feels like a playful dating/wellness app; clashes with the warm editorial camera studio once onboarding ends. |
| **System 3: Borrowed Social App Chrome** | `HomeScreen`, `DiscoverSwipeScreen`, `ProfileGalleryScreen`, `CameraScreen` | Pure `#FFFFFF` background on Profile (flashes against `#FFFBF7` on tab switch!), Tinder scarlet `#E01414` / magenta `#FF3EB5` / yellow `#FFC400` in Discover, TikTok dark overlays on Home, Snapchat filter orbs in Camera. | Destroys brand consistency; makes every tab feel designed by a different team. |

**Specific Visual & Token Inconsistencies Found in Code:**
- **Orphaned font weight bloat:** `Nunito` (4 weights) is bundled in [pubspec.yaml](../pubspec.yaml#L43-L52) but never used in `AppTypography`.
- **Orphaned color aliases:** `AppColors.lavender50`, `lavender200`, `lavender400` are secretly aliased to pink/coral blush (`#FFF3F8`, `#FFD1E2`, `#FF8BB4`) — and used in `CameraScreen` for active timer/mirror/slider highlights, mixing soft pastel pink with `#35D6C0` mint and `#FFB046` sunbeam on dark charcoal without clear semantic rules.
- **Background mismatch across tabs:** `Home`, `Discover`, `Challenges` use `AppColors.background` (`#FFFBF7`) + `StudioBackdrop`; `Profile` uses `AppColors.surface` (`#FFFFFF`) with no `StudioBackdrop`.
- **Mascot inconsistency:** `DESIGN_SYSTEM.md` defines strict calm mascot rules (*"One mascot per screen at most... thoughtful companion"*), yet the mascot appears as the guest's profile avatar on Home & Profile, as a camera toast icon (`MascotGuidancePill`), in a save snackbar (`ReviewScreen`), and as an unused 3D clay mascot in orphaned files — without a coherent role.

### 2. Layouts, Components & Hierarchy Critique
- **Overlapping controls on photos (`HomeScreen` & `DiscoverSwipeScreen`):** Feed cards stack a top-left stacked-print thumbnail, top-right camera icon, bottom-left avatar + name + handle + 2-line caption, and bottom-right 3-icon action rail directly over the photograph. For a *photography* app, burying 35% of the photo under dark gradients and floating chrome disrespects the image itself.
- **Label-free ambiguity:** `RecreationReferenceStage` deliberately uses *"label-free"* corner controls (`_StackedPrintThumbnail` + sleek camera icon). While visually clean, first-time users often do not realize the small corner thumbnail is tappable to reveal the original reference! A subtle, quiet affordance (`REF` / `SHOT` micro-tag or tactile flip cue) makes the core mechanic immediately discoverable.
- **Inconsistent button & sheet grammar:** Some screens use `AppButton`, others use raw `FilledButton`/`OutlinedButton`, others build custom `SpringPressable` + `Container` pills (`ProfileGalleryScreen` Edit/Share pills, `ChallengesScreen` Shoot Entry pill), and `lib/core/widgets/clay/` adds a fourth parallel button system (`ClayPillButton`, `ClayArrowSquircleButton`) that isn't used anywhere outside orphaned beats.
- **Broken or deceptive empty/loading/error states:**
  - `HomeScreen` and `ProfileGalleryScreen` **never show an honest empty state** for new users because demo posts and demo profile pairs are unconditionally concatenated with `localPairs`!
  - `ExploreScreen`'s `"Download image"` action ([explore_screen.dart](../lib/features/explore/presentation/explore_screen.dart#L260-L270)) is a **placebo** — it shows a snackbar `"Saved to offline references"` without actually saving anything!
  - `FriendsChallengesScreen`'s `"Send to friend"` sheet ([friends_challenges_screen.dart](../lib/features/friends_challenges/presentation/friends_challenges_screen.dart#L145-L156)) is also a placebo on demo friends.

### 3. Interactions & Motion: Meaningful vs. Decorative / Over-Engineered

| Interaction | Classification | Verdict |
| :--- | :--- | :--- |
| **`RecreationReferenceStage` optical focus-pull cross-dissolve** (`380ms` opacity + micro-scale + stacked print swap) | **Meaningful & Signature** | **Keep & refine.** Directly communicates `Reference ↔ Recreation` with photographic taste. Add a subtle `REF` / `SHOT` label state so users know which layer they're viewing. |
| **Review `Split Wipe` curtain drag** | **Meaningful & Signature** | **Keep & elevate to default.** Best possible way to judge framing accuracy between reference and capture. |
| **Camera `GhostOpacityDock` slider with 5% haptic detents + floating `%` pill** | **Meaningful** | **Keep.** Direct manipulation with clear system feedback. |
| **`DiscoverSwipeScreen` 11-controller GPU cloth-vacuum warp, liquid wave fill, banked flight into burger menu** | **Over-engineered / Misdirected** | **Cut.** 3,375 lines of dating-app motion theater spent on the wrong interaction paradigm (swiping away photos). High maintenance cost, zero improvement to recreating photos. |
| **3.2-second full-video splash portal on every app open** | **Decorative Friction** | **Trim.** Keep for first launch (or tap-to-skip); make repeat launches near-instant so the camera is ready when the moment happens. |
| **Continuous ambient background blob drift (`_ambientController.repeat()` in Onboarding, `_wavePhaseController.repeat()` in Discover)** | **Unnecessary GPU Drain** | **Remove.** Idle looping animations burn battery/GPU on mid-range Android devices without communicating state. |

---

## 8. Relationship Between Core and Supporting Features

Every supporting feature in SHOTTI should pass one brutal test:
> **Does this feature make `Reference → Recreation` easier to start, better to shoot, more rewarding to compare, or more fun to do with real people?**

| Capability | Current Role (Competing) | Proper Role (Reinforcing) |
| :--- | :--- | :--- |
| **Reference Discovery** | Split across a Tinder game (`Discover`) and hidden Pinterest masonry (`Search`). | **Pre-Shoot Reference Book:** Fast visual browsing + search + **Import from Device Photos** + 1-tap `Add to To-Shoot Queue` or `Shoot Now`. Shows *why* a shot works (angle, distance, light tip), not fake like counts. |
| **Personal Content / Gallery** | Buried in Tab 4 (`Profile`) under fake creator metrics and demo photos. | **Your Studio (Home):** The living home of your `To-Shoot Queue`, `Resume Last Setup`, and `Reference → Take` pair archive — with 1-tap `Recreate Again` (already built in `RecreationDetailSheet`!). |
| **Social / Friends** | Imitated Instagram Stories + public feed + fake likes/reposts + hidden `/friends` route. | **Private Recreation Circle (Yope-informed intimacy):** Add close friends/partner; share a `Reference → Take` pair privately; send a **"Shoot This"** reference brief directly to a friend (or hand-off); tap **"Try this ref"** on any friend's pair to load it into your camera. Zero follower counts, zero view counts. |
| **Challenges** | Siloed tab with fake `3w streak` and URL-based creation form. | **Shared Prompts inside `Together`:** Weekly themed reference prompt + friend-created group challenges (created by picking a real photo, never typing a URL!), where all participants' takes appear together against the **same Reference** — making comparison the entire social joy! |
| **Color Filters** | Hijacking the Camera shutter carousel (`BottomModeCarousel`). | **Optional Post-Capture Finishing Only:** Keep `PhotoFilterStrip` strictly inside `ReviewScreen` as a collapsed/secondary `"Tone"` drawer (or remove until core recreation loop is spotless). Never compete with reference guides in the live camera. |
| **On-Device Pose Guidance** | Half-wired (`PoseGuidanceOverlay` orphaned; `poseGuidanceControllerProvider` watched in `CameraScreen` but not user-controllable). | **Deferred / Experimental Opt-In:** Follow [MASTERPLAN.md](MASTERPLAN.md) Phase 8 strictly. Remove dead wiring from the live camera until manual `Ghost`, `Outline`, and `Split` modes are rock-solid. |

---

## 9. Usability, HCI, and Anti-Slop Design Quality Audit

| HCI / Design Criterion | Current Grade | Specific Evidence from Codebase |
| :--- | :---: | :--- |
| **Learnability** | **C-** | First-time users landing on `Home` see an Instagram feed; opening `Camera` puts them in `Normal` mode with a filter carousel and an unlabeled `gallery` button. Core workflow requires exploration to discover. |
| **Efficiency** | **C** | Importing a reference from Photos takes 2–3 taps from Home; accessing your Saved references inside Camera is **impossible**; locking/mirroring/resetting a guide requires opening a top-right burger menu. |
| **Discoverability** | **D+** | `Friends` is hidden inside `/search`'s burger menu. `SampleReferenceSheet` is unreachable from Camera. `RecreationReferenceStage` corner thumbnail has no visible affordance label. |
| **Consistency** | **D** | Three visual systems (Heartbeat cream, Pastel/Clay onboarding with stray purple, pure-white Profile + Tinder colors). Four different button implementations. Conflicting horizontal gestures (`AppShellPager` vs. cards/carousels). |
| **User Control & Freedom** | **B-** | Good: `Retake` preserves reference + overlay transform; `RecreationDetailSheet` restores saved setups. Bad: drag-to-remove zone in `GhostOverlayLayer` risks accidental reference deletion; pinch gesture collides between guide scaling and camera zoom. |
| **Feedback & System Visibility** | **C+** | Good: Opacity `%` bubble, horizon leveler, shutter blink, saving spinners. Bad: Placebo actions (`Download image`, demo `Send`), fake notifications/streaks/metrics erode user trust once noticed. |
| **Cognitive Load** | **C-** | Too many competing metaphors (Stories + Endless Feed + Swipe Deck + Masonry + Profile Stats + Filter Carousel + Burger Menus). Users must constantly context-switch mental models across tabs. |
| **Error Prevention & Recovery** | **B** | Strong camera lifecycle handling (`pauseCamera`/`resumeCamera`, duplicate shutter guard, unsupported error fallback, confirmation dialog on delete). Weak: raw URL challenge input has no validation beyond `.isEmpty`. |
| **Accessibility** | **B-** | Genuinely thoughtful `Semantics`, `Tooltip`, `48dp` touch targets, `AppMotion.reduceMotion`, and AA-verified text tokens in `AppColors` — **preserve this engineering discipline!** Minor gaps: `_ActiveGuideMiniPill` inner tap targets (`30x30`, `32x32`) fall below `48dp`; some dense dark camera controls rely on small labels. |
| **Anti-Slop / Anti-Template Check** | **C-** | Avoids generic purple-neon dark SaaS slop, *but* falls squarely into **consumer-social UI-kit slop**: fabricated `12.3k` likes, fake `2.2K` eye views, fake `Followers`/`Following`, `"Good morning, Local Guest"` greeting, unread red notification dot for fake alerts, and decorative multi-controller motion overkill (`3,375`-line swipe deck). |

---

## 10. Candid Verdict: What Deserves to Stay, Change, or Be Cut

### Preserve (Genuinely Strong Foundations)
- **The `Heartbeat` visual tokens & typography foundation** (`#FFFBF7` milk-cream, `#FFFFFF` paper, `#23181C` espresso ink, `#C92450` coral-berry, `#0E0E11` carbon viewfinder, `PlusJakartaSans` + `JetBrainsMono` telemetry, AA contrast discipline).
- **Camera technical invariants:** Separate `GhostOverlayLayer`, clean `takePicture()` capture, normalized `OverlayTransform`, `ImageContourService` (`Outline` mode), `HorizonLevelOverlay`, tap-to-focus/exposure, lifecycle handling.
- **Signature interaction patterns:** `RecreationReferenceStage` optical focus-pull swap (with clearer `REF`/`SHOT` affordance) and `ReviewScreen`'s `Split Wipe` curtain + explicit comparison export.
- **Local-first SQLite persistence (`RecreationPair`) + `"Recreate Again"` transform restoration** — this is genuinely brilliant product architecture that most apps miss.
- **Accessibility & reduced-motion rigor** across `AppMotion`, `Semantics`, and `AppColors`.

### Rework / Redesign (Right Idea, Wrong Execution)
- **Camera UI (`CameraScreen`):** Replace `BottomModeCarousel` (filter orbs) with a **Reference Dock** (`[Ref Slot / In-Camera Reference Tray]` · `[Shutter]` · `[Last Take]`); move `Lock`, `Mirror`, `Match Ratio`, `Reset` out of the top-right burger menu into a clean contextual Guide Strip; enable hold-to-peek-live; remove accidental drag-to-delete.
- **Review Flow (`ReviewScreen`):** Make `Split Wipe` the default; replace chunky AppBar + 4 text tabs with a clean full-bleed dark review canvas + compact bottom mode switcher (`Split | Side-by-Side | Photo`); move filters into an optional collapsed `"Tone"` pill; add clear post-save next actions (`Done`, `Export Diptych`, `Share to Circle`).
- **Onboarding (`OnboardingScreen`):** Tighten to 3 purposeful beats that teach & let users *feel* `Reference → Recreation` (restore a lightweight interactive mini-guide beat) and end with **`Pick a Photo`** / **`Try a Sample`** / **`Open Studio`**.
- **Challenges (`ChallengesScreen`):** Remove fake `3w streak`; replace raw `https://` URL input with real photo/reference picker; merge with `Friends` into one `Together` destination.
- **Auth & Guest Continuity (`AuthModalSheet`, `FirebaseAuthRepository`):** Unify local guest state; link/migrate local recreations cleanly on sign-up; move `"Replay onboarding"` out of the auth modal into Settings.

### Cut / Retire Completely (Actively Harming Identity or Bloating Codebase)
- **Instagram/TikTok `HomeScreen` feed** (stories strip, `"Add story"`, fake `12.3k` likes, reposts, hashtags, fake notification bell, 60-item repeating demo loop).
- **Tinder `DiscoverSwipeScreen`** (3,375 lines of 4-way X/Heart/Save/Swipe-Up dating-app mechanics).
- **Creator-clout `ProfileGalleryScreen` chrome** (fake `Followers`/`Following`, fake `2.2K` view counts on local photos, demo photos mixed into user creations, non-persisted profile edits).
- **Camera live filter carousel** (`BottomModeCarousel`'s Snapchat-style filter orbs).
- **All dead/orphaned code bloating the repo:** `lib/core/widgets/clay/*`, unused `onboarding_*_beat.dart`, unused camera widgets (`orbital_mode_dial.dart`, `reference_pose_strip.dart`, `overlay_controls_bar.dart`, `camera_settings_sheet.dart`, `shutter_ring_control.dart`, `shutter_button.dart`, `opacity_slider_widget.dart`, `capture_placeholder_screen.dart`), unused `Nunito` font assets, and placebo snackbar actions (`Download image`).

---

## 11. Unified Product Direction & Experience Blueprint

### 1. Product Identity & Experience Philosophy
- **Category:** **Reference Camera & Recreation Studio** (not a social network with a camera, and not a sterile pro-camera utility).
- **Core Thesis:** *"Every great shot starts with a reference."*
- **Atomic Unit:** The **Recreation Pair (`Reference → Take`)** — always treated as an inseparable photographic diptych, never a generic single-image social post.
- **Tone & Restraint (Heartbeat + Yope Discipline):** Warm, sunlit, tactile editorial studio on browse screens; calm, instrument-grade neutral carbon in the viewfinder. Zero vanity counters (no follower counts, no view counts, no fake clout). Social interaction is **collaborative and comparative** (*"let's shoot this reference"*), never performative.

### 2. Unified Information Architecture (`3 + Camera` + Account Sheet)

```text
Bottom Navigation Dock (Clean, non-swipeable shell — zero gesture collisions):
  [1] Studio      (/studio)     -> Your Workbench & Recreation Archive (Default Home)
  [●] Camera      (/capture)    -> Elevated Center Reference Viewfinder (Primary Verb)
  [2] References  (/references) -> Unified Reference Book, Search, Import & Saved
  [3] Together    (/together)   -> Weekly Prompts & Private Friend Recreation Circle

Top-Right Utility (on Studio):
  [Account / Settings Avatar Pill] -> Local Privacy status, Sign In / Sync, Preferences
                                      (including "Launch directly to Camera"), Replay Guide
```

### 3. Screen-by-Screen Connected Experience

#### A. `Studio` (Home Workbench — Replaces `HomeScreen` + Personal side of `ProfileGalleryScreen`)
- **Top Bar:** Quiet `shotti` wordmark on left (no generic `"Good morning, Local Guest"`), crisp Account/Sync pill on right.
- **Primary Action Strip (Always above the fold):**
  - Primary CTA: **`Pick Reference & Shoot`** (opens OS Photo Picker directly → loads into Camera with Ghost guide ready).
  - Secondary CTA (contextual): If a recent session exists, **`Resume Last Setup`** (with tiny reference thumbnail); if brand new, **`Try a Sample`**.
- **Section 1 — `Ready to Shoot` (Your To-Shoot Queue):** Horizontal filmstrip of references you saved from `References` or imported from Photos. Tapping any card launches straight into Camera with that reference loaded. (Empty state: crisp 1-line prompt linking to `References` or `Import`.)
- **Section 2 — `Your Recreations` (2-column Pair Archive):** Only **your real saved `Reference → Take` pairs** (no fake demo photos mixed in, no `2.2K` eye icons). Each card displays the recreation with a subtle corner `REF` mini-print; tapping opens `RecreationDetailSheet` (Split-Wipe compare, `Recreate Again` restoring exact transform, `Export Diptych`, `Share to Circle`, `Cloud Backup`, `Delete`).
  - *First-time empty state:* A warm, editorial starter shelf with 3 curated starter challenges (*"Pick one to shoot your first pair"*), clearly labeled as Starter References rather than pretending they are your own creations.

#### B. `References` (Unified Reference Book — Replaces `DiscoverSwipeScreen` + `/search` `ExploreScreen`)
- **Purpose:** A calm, scannable photographer's lookbook built for choosing *what to shoot next*.
- **Header:** `"References"` + **`+ Import`** button (imports any photo/screenshot from your phone into your `To-Shoot Queue` or straight to Camera).
- **Controls:** Rounded search bar (`"Search poses, café, window light, couples..."`) + clean single-row filter chips (`All`, `Portraits`, `Couples`, `Cafés`, `Travel`, `Angles`, `Saved`).
- **Cards:** Clean photography masonry where every card shows the photo + a subtle category/framing tag (e.g., `3:4 · Backlight`). **No fake like counts, no Tinder X/Heart swiping.**
- **Tap Interaction (Reference Recipe Sheet):** Shows the reference clearly, **1–2 practical shooting cues** (*"Step 2m back, shoot at chest height, align subject on right third"*), and two unmistakable buttons: **`Shoot in Camera`** (primary) and **`Save to To-Shoot Queue`** (secondary).

#### C. `Camera` (The Reference Viewfinder — Purpose-Built Core)
- **Layout Architecture (Top → Bottom on `#0E0E11` Carbon):**
  1. **Compact Top Instrument Bar:** `[Close]` · `[Frame Ratio: Auto/3:4/4:5/9:16/Full]` · `[Timer]` · `[Grid/Level]` · `[Flash]` · `[Flip Lens]`. (Everything legible in one glance; no hamburger menu hiding core tools.)
  2. **Live Viewfinder Frame:**
     - Clean rounded viewfinder (`20px` radius) that **auto-fits to the active reference's aspect ratio** when `Match Ref` is on.
     - When a reference is active: subtle **Active Reference Pill** at top-left (`[48dp touch-safe thumbnail]` + `Lock/Unlock` toggle + `Mirror` + `Reset` expandable inline strip).
     - Clear mode separation: **Unlocked** = drag/pinch moves & scales the guide (with subtle framing corner brackets); **Locked** = touches pass through cleanly to tap-to-focus, exposure drag, and pinch-to-zoom camera!
     - **Press-and-hold Peek-Clear button** (`Eye` icon on the opacity rail): instantly hides the overlay while held so you can verify focus/lighting cleanly before releasing and shooting.
     - **No-Reference State:** When opened without a reference, display a quiet, non-blocking bottom pill inside the viewfinder: **`+ Add Reference to Guide`** (tapping opens the In-Camera Reference Tray without leaving Camera), while still letting the user shoot normally if they wish.
  3. **Guide Control Bar (directly above Shutter when Reference is active):**
     - Segmented guide mode pill: **`Ghost`** · **`Outline`** · **`Split`** *(50/50 live reference-vs-camera split!)* · **`Off`**.
     - Sleek opacity slider (`10%–100%` with `%` bubble + Eye Peek button) visible in `Ghost` and `Outline` modes.
  4. **Bottom Shutter Deck (NO Filter Carousel):**
     - **Left:** **Reference Slot** (opens **In-Camera Reference Tray** with tabs: `Photos`, `Saved Queue`, `Samples`).
     - **Center:** Tactile **Shutter Button** (ring shifts subtly to coral-berry when a guide is active, mint when horizon is level).
     - **Right:** **Session Take Thumbnail** (shows last captured photo; tap to open Review).

#### D. `Review` (Post-Capture Comparison Studio)
- **Default View:** **`Split Wipe`** curtain (immediately answers *"Did I nail the framing?"*), with a compact floating pill toggle at top/bottom to switch **`Split` · `Side by Side` · `Photo`**.
- **Secondary Tools (Compact icon pills, not dominating the screen):** `Tone` (expands optional `PhotoFilterStrip` only if tapped), `Export Diptych` (explicit side-by-side comparison image export).
- **Primary Decision Bar:** **`Retake`** (returns to camera with exact reference & transform preserved) vs. **`Save Pair`** (saves clean photo to device + `Reference → Take` pair to local Studio).
- **Post-Save Confirmation Strip (replaces dead-end disabled button):** Transitions smoothly into **`Done (Studio)`** · **`Shoot Another`** · **`Share to Circle`**.

#### E. `Together` (Replaces `ChallengesScreen` + Hidden `FriendsChallengesScreen`)
- **Two clean segments:** **`Prompts`** and **`Friends`**.
- **`Prompts`:**
  - Featured Weekly Prompt card with clear visual reference, framing tip, and **`Shoot Prompt`** primary CTA.
  - Below: **Compared Takes** — everyone's submissions grouped against the *same* reference (interactive `Reference ↔ Take` stage with explicit `REF`/`SHOT` indicator and **`Try this prompt`** CTA).
  - **`+ Start a Prompt`** lets you pick any photo from your device or Saved References and invite 1 friend or a small group — **no typing `https://` URLs.**
- **`Friends`:**
  - Private, invite-only circle (no public discovery clutter, no follower counts, no view counts).
  - Shows friends' shared `Reference → Take` pairs (using `RecreationReferenceStage` with crisp `REF`/`SHOT` micro-badge) + 1-tap **`Recreate this ref`** button + simple, warm reactions/notes.
  - Clean guest empty state: *"Share recreations privately with close friends — sign in when you're ready."* (No fake demo posts masquerading as real friends.)

### 4. Visual & Interaction Design Direction (One Cohesive System)
- **Unify strictly on `Heartbeat` Editorial Studio:**
  - Light canvas everywhere outside Camera/Review: `#FFFBF7` sunlit milk-cream, `#FFFFFF` cards with crisp `1px #E9DDD6` borders, `#FBF0EA` warm inset pills.
  - Primary brand action: `#C92450` (AA-safe coral-berry) / `#A3193F` pressed; `#0F7A6F` / `#35D6C0` exclusively for optical precision (level lock, saved confirmation); `#FFB046` / `#8C4D00` exclusively for lighting/warmth tips and optional opt-in weekly rhythm badges.
  - **Eliminate** stray onboarding purple (`#6B3EC7`), Tinder scarlet/yellow/magenta, pure-white Profile scaffold mismatch, and duplicate clay vs. flat button families.
  - **Typography:** `PlusJakartaSans` for all UI & editorial headers + `JetBrainsMono` (tabular figures) strictly for photographic telemetry (`35%`, `3:4`, `0.0°`, `3s`). Drop unused `Nunito`.
  - **Motion Discipline:** Motion exists only for **optical clarity and state feedback** (`150–320ms` `easeOutExpo` transitions, `RecreationReferenceStage` focus-pull, `Split Wipe` curtain, shutter blink). Zero continuous idle animations, zero dating-app physics, zero 3-second unskippable repeat splashes.

---

## 12. Prioritized Roadmap & Practical Evaluation

| Priority | Tier | Change | Why It Matters Most | Complexity & Risk |
| :---: | :--- | :--- | :--- | :--- |
| **P0** | **Fundamental Product Direction** | **Purge fake social metrics & deceptive demo chrome** (remove fake `12.3k` likes, fake `Followers`/`Following`, fake `2.2K` eye views, fake notifications, fake `3w streak`, `"Add story"`, placebo `Download`/`Send` actions). | Nothing undermines product identity and user trust faster than fake broadcast clout. Instant identity clarity with low code risk. | **Low–Medium** (mostly deletions & honest empty states). Watch widget tests asserting demo text. |
| **P0** | **Core Camera Identity** | **Rebuild Camera Bottom Deck & Guide Controls:** Replace `BottomModeCarousel` filter carousel with **Reference Slot + In-Camera Reference Tray** (`Photos`/`Saved`/`Samples`) + **Last Take Thumbnail**; surface `Lock`, `Mirror`, `Match Ratio`, `Reset` without burger menu; fix pinch collision & remove drag-to-delete; wire hold-to-peek-live. | The Camera *is* SHOTTI. Fixing this single screen transforms how the entire app feels in 5 seconds. | **Medium–High** (touches `camera_screen.dart` & camera widget tests; preserves `camera_controller.dart` and capture invariants cleanly). |
| **P1** | **Structural / IA** | **Consolidate to `3 + Camera` Navigation (`Studio · References · [Camera] · Together`):** Replace Instagram `HomeScreen` with `Studio` workbench; retire Tinder `DiscoverSwipeScreen` and promote/refine `ExploreScreen` into `References`; merge `Challenges` + hidden `/friends` into `Together`; move Account/Settings to top-right sheet; disable `AppShellPager` horizontal tab swipe. | Eliminates split-brain discovery, buried Friends, and Instagram-clone Home; makes every tab reinforce `Reference → Recreation`. | **High** (router, shell, 4 main screens + navigation tests; clean opportunity to delete ~6,000+ lines of bloat). |
| **P2** | **Experience & Journey** | **Tighten Review, Onboarding & Guest-to-Account Continuity:** Make `Split Wipe` default in `ReviewScreen` with post-save next actions & collapsed `Tone` filter drawer; shorten returning splash (`<400ms`); streamline Onboarding to 3 beats with interactive mini-guide + direct `"Pick a Photo"` launch; fix `Create Challenge` to pick real photos; add local-pair backup prompt on account sign-up. | Closes the end-to-end loop from first launch to repeat weekly usage. | **Medium** (incremental, isolated per feature). |
| **P3** | **Visual Cohesion & Cleanup** | **Unify Design System & Delete Dead Code:** Standardize on `Heartbeat` tokens (`#FFFBF7` everywhere, single `AppButton` grammar, remove stray purple/Tinder colors, add `REF`/`SHOT` affordance badge to `RecreationReferenceStage`, remove unused `Nunito` font, orphaned `clay/` widgets, unused camera/onboarding files). | Eliminates visual whiplash between screens and dramatically reduces APK size and maintenance drag. | **Low–Medium** (high payoff, minimal behavioral risk; verify with `flutter analyze` + tests). |
| **P4** | **Polish & Future** | **Live `Split` Viewfinder Mode, Opt-In "Launch to Camera" Setting, Real-Device Camera QA & Phase 8 Pose Guidance.** | Deepens SHOTTI's craft once the core architecture and camera feel unmistakably right. | **Medium** (additive, zero regression risk to core). |

---

### Final Takeaway
SHOTTI does not have a "visual polish" problem — in fact, parts of it are already over-polished in the wrong direction. It has a **product-gravity problem**: every time a screen needed structure, the app borrowed a familiar social-media template (Instagram Home, Tinder Discover, Pinterest Search, TikTok Profile, Snapchat Filter Camera) instead of inventing from its own core mechanic (**Reference → Recreation**).

The good news is that **the hardest engineering parts of SHOTTI are already well built**: clean camera overlay separation, outline contour extraction, normalized transforms, local SQLite pair persistence with setup restoration, split-wipe comparison, and accessible warm-editorial design tokens. Re-centering the navigation, stripping out borrowed social-network vanity, and reclaiming the camera deck around the Reference Tray will turn SHOTTI from a polished social clone into a genuinely unmistakable, purpose-built photography product.

If you'd like to act on this, tell me which architecture option (**Option A: `3 + Camera` Studio-first**, **Option B: Camera-first**, or **Option C: Retuned 4-tab**) you want to commit to, and we can map out a tight, phase-by-phase implementation plan starting with **P0 (Camera Identity + Purge Fake Social Chrome)** and **P1 (IA Consolidation)**.

---

## Addendum — Locked Decisions (2026-12-12)

Following the critique review, the following product, visual, and workflow decisions are locked for implementation on branch `feat/option-a-studio` (leaving `main` untouched for safe comparison, rollback, or merge):

1. **Architecture — Option A (`3 + Camera` + Account Sheet):**
   - Primary shell destinations: **`Studio`** (`/studio`), **`References`** (`/references`), **`Camera`** (`/capture`, elevated center action), and **`Together`** (`/together`), with **`Account & Settings`** accessible from a top-right avatar pill on `Studio` (including an opt-in *"Launch directly to Camera"* preference and *"Replay guide"*).
2. **Visual Identity — Icon-Matched Blush Studio & Subtle Rich-Pastel Gradients:**
   - Unify the browse visual language directly around `assets/brand/shotti_app_icon.png`:
     - **Rich Satin Pink `S`:** `#FA3C86` / `#F82F7C` / `#E11162` (with WCAG AA-safe `#C41659` / `#A3193F` for text-safe links and white-on-pink fills).
     - **Soft Light-Pink Blush:** `#FFE0F1` / `#FFF0F7` paired with `#FFFBF7` warm porcelain-cream canvas.
     - **Warm Brown-Berry Eyes Ink:** `#3B0B24` for high-character display headlines and mascot eyes, `#2E131B` for body copy, `#6B4C56` for secondary text, and `#7D5F69` for muted labels.
     - **Subtle Rich-Pastel Gradient Atmospheres:** Carry the onboarding's gentle, easy-on-the-eye pastel radial washes (blush-rose, warm peach-cream, petal-mist) cohesively across `Studio`, `References`, and `Together` as **calm static gradients** (zero GPU-draining idle loops), while preserving neutral carbon charcoal (`#0E0E11`) in `Camera` and `Review`.
3. **Share-to-SHOTTI Reference Inbox (2-Tier Design):**
   - **Tier 1 (OS Image Share — `image/*`):** Sharing an actual image or screenshot into SHOTTI saves a clean local copy straight into the user's **`To-Shoot Queue`** or launches it directly in **`Camera`**.
   - **Tier 2 (Social Post URL Share — `text/plain` from TikTok / Instagram / Facebook):** Because social apps share post URLs rather than raw image files (and automated media scraping violates platform ToS and breaks frequently), SHOTTI stores a private **Reference Bookmark** (`sourceUrl`, platform tag, best-effort public preview thumbnail, and `"Needs photo"` badge). Tapping **`Attach Photo / Screenshot`** opens the picker to attach the user's downloaded image or screenshot — promoting the bookmark into a full camera-ready reference while preserving the original source link.
