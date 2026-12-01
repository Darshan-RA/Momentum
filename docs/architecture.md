# Architecture in one page

Layers per feature: `domain` (pure Dart, no Flutter) -> `application` (ChangeNotifier controllers) -> `presentation` (widgets). Storage and cloud sit behind interfaces in `data`.

- Dependency wiring: `lib/app_dependencies.dart`; screens read it through `AppScope.of(context)`.
- Everything that touches the outside world is injected: clock, storage, protection, notifications, auth, cloud, rooms. Tests swap in fakes (`test/helpers/fakes.dart`).
- Session truth: `FocusSession` (pure transitions) saved by `FocusController`. Progress, points and milestones are DERIVED from finished sessions, so nothing can be counted twice.
- Time policy: while the app is alive, active time = banked seconds + (now - runningSince), never negative. After a process restart a running session returns PAUSED and only counts time up to the last heartbeat (every 10 s), so closed-app time is never claimed as focus.
- Database: `lib/data/local/app_database.dart`. Add a migration function to `_migrations`; never edit an old one.
- Offline first: guest mode needs no network. Sync is a queue (`sync_outbox`) with deterministic ids and backoff.
