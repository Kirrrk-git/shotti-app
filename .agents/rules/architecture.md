---
trigger: model_decision
description: Apply when creating or editing Flutter structure, Dart state, navigation, repositories, dependency injection, models, or tests.
---

# Flutter Architecture Rules

- Use feature-first folders under `lib/features/<feature>/` with presentation, data, and domain responsibilities separated where useful.
- Prefer MVVM-style components: screen/view renders state; a Riverpod notifier/view model owns view state and user commands; a repository exposes product data; a service wraps a specific external API or platform plugin.
- Keep dependencies flowing inward: UI → view model/provider → repository interface → repository implementation/service. Domain models must not import Firebase or Flutter widget libraries.
- Keep repository interfaces small and specific to product needs. Do not build generic CRUD abstractions or use cases for trivial operations without a clear reason.
- Inject repositories with Riverpod providers. Do not instantiate Firebase clients deep inside widgets.
- Use `go_router` for declarative navigation and auth redirects after authentication is implemented. Deep links must validate resource access.
- Use `AsyncValue` or an equally explicit state type for loading/data/error. Avoid booleans that allow impossible state combinations such as loading + success + error simultaneously.
- Use immutable models. Make IDs, created timestamps, ownership, and visibility explicit. Use `DateTime`/UTC conventions consistently and map Firestore timestamps at the data boundary.
- Add unit tests for non-trivial view-model logic and repository behavior; use fake repositories to make presentation tests independent of Firebase.
- Avoid large `main.dart`, god objects, screen-level Firebase queries, hidden global state, and catch-all `utils.dart` files.
