# Momentum: complete kit (Parts 01-15)

Written against the handbook. NOT compiled or run by the author (no Flutter SDK was available), so your first `flutter analyze` / `flutter test` / `flutter run` is the real verification. Paste any error and it will be fixed.

## Install into D:\Momentum_Prjct\momentum
1. Copy `lib\`, `test\`, `assets\`, `integration_test\` and `docs\` into the project (replace existing files). Also copy `firestore.rules` and `firestore.indexes.json` to the project root.
2. `flutter pub add shared_preferences sqflite path`
3. In `pubspec.yaml` register the assets (under `flutter:`) and add the integration test package:

       flutter:
         uses-material-design: true
         assets:
           - assets/brand/
       dev_dependencies:
         integration_test:
           sdk: flutter

4. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`.
5. Existing Part 05 installs upgrade automatically (database migrations v2 and v3).

## What is in each part
| Part | What you get |
|---|---|
| 06 Timer | Persistent session engine: pause (max 2), resume, restart recovery, completes exactly once, 5/15-minute breaks |
| 07 Contract | Quick start (1 tap) or a contract: task, intention, 10/15/25/35/50/custom minutes, if-then plan |
| 08 Psychology | Optional check-in with deterministic suggestions, supportive copy catalog, calm return screen |
| 09 Progress | Real daily minutes, weekly recap, optional points/milestones/streak (all switchable), reflection |
| 10 Recovery | Kind early-end screen with a smaller restart, Fresh Start after 3 idle days |
| 11 Protection | Gateway + safe no-op default + accurate status screens. NO native app blocking (see docs/protection-feasibility.md) |
| 12 Browser | Browser-free pledge + an honest capability table. No incognito detection is claimed |
| 13 Accounts/sync | Auth, consent, outbox sync, export, deletion. App works without a backend; Firebase files are in `firebase_optional/` |
| 14 Rooms | Invite-only rooms, shared timer, host controls, report. Visible only when a backend exists and you are signed in |
| 15 Release | Integration test, release checklist, privacy summary, signing steps |

## Be aware of
- Parts 11-14 depend on things only you can do: Android permission review, a Firebase project, moderation. Read `docs/protection-feasibility.md` and `docs/firebase_setup.md` first.
- The Firebase adapter code and `firestore.rules` are untested; test them with the Firebase emulator before real users.
- SQLite code (`LocalSessionRepository`, `LocalSyncOutbox`, migrations) is only exercised on a device or emulator. Unit tests use in-memory fakes.
- Pause limit of 2 per session comes from the brochure. Change `FocusSession.maxPauses` if you prefer.
- `assets/brand/logo.png` is a placeholder. Replace it before release.
