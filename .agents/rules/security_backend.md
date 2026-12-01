---
trigger: model_decision
description: Apply to Firebase setup, Firestore/Storage schemas or rules, authentication, cloud uploads, sharing visibility, friendships, posts, challenges, moderation, analytics, or migration planning.
---

# Backend, Privacy, and Security Rules

- Treat all client input as untrusted. Validate on both client and server/rules as appropriate.
- Default references, recreations, and albums to private. A user must choose to share or publish content.
- Store media in object storage and metadata in Firestore; never put large image bytes inside Firestore documents.
- Store storage paths and relevant metadata, not raw download URLs as the only source of truth. Request URLs through the storage service and match access policy to the record's visibility.
- Authorize each operation by current authenticated UID, ownership, and verified friendship/group membership. Validate allowed changes field-by-field.
- Create security rules that deny by default and add Emulator Suite tests for allowed and denied scenarios. Never use unrestricted rules in any environment that may be deployed.
- Do not expose private profile details, location EXIF, email addresses, or exact location in public feeds unless an explicit product requirement and user choice justify it.
- Use Cloud Functions for trusted counters, streak policies, notification fan-out, moderation hooks, and operations that cannot be trusted to client code.
- Avoid excessive analytics. Do not log image contents, access tokens, email addresses, or private message text.
- Use App Check where supported and only use debug tokens in development. Do not confuse Firebase client configuration with server credentials, but never commit service-account keys or private credentials.
- Keep Firestore DTOs and SDK calls in data implementations. Keep repository interfaces independent of the database vendor.
- Before recommending Firestore-to-PostgreSQL migration, identify the observed limitation, compare Firebase SQL Connect and a managed PostgreSQL option such as Supabase, plan data export/backfill, dual-read or controlled cutover, authorization parity, rollback, and storage/auth dependencies.
