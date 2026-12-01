# Optional: accounts, sync and rooms (Parts 13 and 14)

The app is complete and works offline WITHOUT any of this. Do this only when you want accounts, sync and study rooms. The Firebase files here are untested by the author: treat the first run as a test.

1. Create a Firebase project (Spark plan is fine to start). Enable Authentication > Email/Password and Firestore (production mode).
2. Install tools (Windows PowerShell): `npm i -g firebase-tools`, then `dart pub global activate flutterfire_cli`.
3. In the project folder: `flutterfire configure` (choose Android). This creates `lib/firebase_options.dart`.
4. Add packages: `flutter pub add firebase_core firebase_auth cloud_firestore`.
5. Copy everything inside `firebase_optional/lib/` into `lib/` (keep the folder structure; `main_firebase.dart` goes next to `main.dart`).
6. Deploy the security rules: `firebase deploy --only firestore:rules,firestore:indexes` (files `firestore.rules`, `firestore.indexes.json` are in the project root; add a `firebase.json` via `firebase init firestore` if asked).
7. Run with the backend: `flutter run -t lib/main_firebase.dart`.
8. Test the rules with the emulator (`firebase emulators:start --only firestore`) before real users. Check at least: a signed-out user reads nothing; user B cannot read user A's sessions; a non-member cannot read a room; only the host can update a room; an expired invite cannot be used to join.

Known limits (be honest about them in your store listing):
- The 8-person room cap is enforced in the app only; the rules bound who can join but cannot count members.
- Room moderation is minimal (host removal, member reports). Reports are stored but nobody reads them until you build a review process. Do not launch public rooms without one.
- Create an Android release SHA-1/SHA-256 in Firebase if you add Google sign-in later.

What leaves the device (only when the user signs in AND turns on sync): session id, planned and actual seconds, start/end times, state. Never: intentions, plans, reflections, notes, moods, tasks, browsing or app usage.
