# Data Model, Privacy, and Database Migration Strategy

## 1. Keep local media and cloud metadata distinct

The photo files should live in local app/Photos storage or Cloud Storage. Firestore should hold small metadata documents, storage paths, ownership, sharing scope, and timestamps—not image bytes.

Recommended concepts:

- `UserProfile`: `uid`, `displayName`, `username`, `avatarPath`, `createdAt`, privacy/preferences. Do not expose private auth/contact information in public profile reads.
- `Reference`: `id`, `ownerId`, `storagePath` or local path, `aspectRatio`, `createdAt`, `visibility`, optional title/tags, `isQueuedToShoot` (active To-Shoot Queue flag), `isShootable` (true when an actual image file/asset is attached), optional external bookmark metadata (`sourceUrl`, `sourcePlatform`, `previewThumbnailPath` for social links awaiting a screenshot/photo attachment), and attribution/license metadata if imported from a curated library.
- `Recreation`: `id`, `ownerId`, `referenceId`, `resultStoragePath` or local path, `createdAt`, `overlaySettings` snapshot, optional caption and visibility.
- `Post`: `id`, `ownerId`, `recreationId`, `visibility`, `createdAt`, caption, moderated state. A post references a recreation rather than duplicating all metadata.
- `Friendship`: stable ID, two UIDs, request state, created/updated timestamps. Define pending/accepted/blocked semantics before coding.
- `Challenge`: `id`, `createdBy`, `referenceId`, participant UIDs, status, createdAt, optional deadline and visibility.
- `ChallengeEntry`: challenge ID, user UID, recreation ID, submittedAt, state.
- `Reaction` / `Comment`: explicit owner and parent post, timestamps, validated content, and moderation/reporting links where appropriate.

Only create collections needed by the active phase. This is a logical model, not a command to implement every collection immediately.

## 2. Candidate Firestore layout

One reasonable starting layout:

```text
users/{uid}
users/{uid}/references/{referenceId}
users/{uid}/recreations/{recreationId}
friendRequests/{requestId}
friendships/{friendshipId}
posts/{postId}
posts/{postId}/comments/{commentId}
posts/{postId}/reactions/{uid}
challenges/{challengeId}
challenges/{challengeId}/entries/{uid}
reports/{reportId}
```

Use a separate top-level post document only when it is intended to be queryable by a friends feed or profile. Do not duplicate full objects across documents without describing why and how they remain consistent. Use server timestamps where trust/ordering matters, and explicit pagination for feeds.

## 3. Security invariants

- Private by default. A user's private references and recreations are readable/writable only by that user unless an explicit sharing record grants access.
- Only the owner can edit or delete their profile fields, reference metadata, and recreation metadata, with an allowlist of editable fields.
- Friendship acceptance requires authorized participants; clients cannot create an accepted friendship for other users.
- Challenges validate creator, invited/participant members, and entry ownership. Challenge completion/streak counts must not be trusted solely from the client.
- Comments and reactions can be created only by authorized users who can see the parent post. Rate-limit or otherwise mitigate abuse for public/shared interactions.
- Storage rules must match the metadata visibility and membership rules. Validate content type and size where supported. Do not rely on an unguessable URL to protect a private image.
- Blocked users cannot access content or send interactions where product policy forbids them.
- Reports and moderation actions need restricted access; users must not be able to read other people's reports arbitrarily.
- Deletion should remove/disable access to related media and metadata, with a documented retention policy for legally/security-required records.
- Never deploy test rules or allow-all rules.

Before launch, use the Firebase Emulator Suite to test unauthorized access as well as successful access. A correct UI is not proof of security.

## 4. Local-first behavior

The basic camera workflow, **To-Shoot Queue**, and **Share-to-Shotti Reference Inbox** should function without a login or a network connection. During early prototype, temporary/session references may be held locally. For durable guest libraries, use an explicit local metadata store (for example SQLite via `sqflite`) and app-owned image files. Do not store a large photo or a large list of photos in `shared_preferences`.

When a user shares a social post URL (TikTok, Instagram, Facebook) into Shotti, store only the user's private bookmark (`sourceUrl`, platform tag, and an optional locally cached public preview thumbnail) — never run automated media scrapers, never treat temporary external preview URLs (such as TikTok's 6-hour TTL cover URLs) as permanent references, and never redistribute third-party copyrighted media. Wait for the user to attach their own downloaded photo or screenshot to turn a bookmark into a live camera guide, and allow deleting a locally attached image while optionally retaining the `sourceUrl` bookmark.

When a user signs in, preserve all existing local `RecreationPair` and `To-Shoot Queue` records, do not automatically upload every local photo silently, and offer a clear opt-in backup/share action with visible upload progress. If future sync is introduced, define duplicate handling, deletion semantics, retries, and conflict resolution explicitly.

## 5. Migration-readiness rules

- UI and domain types must not import Firestore classes.
- Repository methods should express product operations (for example `saveRecreation`, `watchFriendPosts`, `submitChallengeEntry`), not generic vendor-specific query builders.
- Firebase document DTOs and converters stay under `features/<feature>/data/` or `data/firebase/`.
- Store timestamps consistently and define server-authoritative fields.
- Avoid hard-coding Firestore paths in widgets.
- Media paths are references resolved by `MediaStorageService`; they are not assumed to be permanent Firebase download URLs.
- Keep a short `docs/data/` note of required composite indexes, denormalized counts, Cloud Functions, and rules.

## 6. When to evaluate PostgreSQL

Consider a move or hybrid architecture if evidence shows that the application's social graph/feed needs many relational joins, integrity constraints, SQL reporting, or a predictable query model that is awkward in Firestore.

Evaluate these options in this order:

1. Improve the Firestore schema, indexes, pagination, caching, and Cloud Functions if that meets the need.
2. Evaluate Firebase SQL Connect/Cloud SQL for PostgreSQL if remaining in Firebase is valuable.
3. Evaluate Supabase/PostgreSQL if the team prefers direct SQL, standard Postgres tooling, or a more independent backend platform.

A real migration plan must cover schema mapping, data backfill, incremental changes during migration, authentication identity mapping, Storage paths and access policy, security-rule/RLS parity, data validation, rollout/cutover, rollback, and recurring costs. Abstracting repositories reduces application refactoring, but it does not make a data migration automatic.
