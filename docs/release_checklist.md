# Part 15: release checklist

## Before every release
- [ ] `flutter analyze` is clean, `flutter test` passes.
- [ ] `flutter test integration_test/study_flow_test.dart` passes on an emulator in Airplane mode (add `dev_dependencies: integration_test: {sdk: flutter}`).
- [ ] Manual pass on at least two real Android phones (one low-end, one Samsung/Xiaomi): onboarding, task create/edit/archive, quick start, pause x2, background for 1 minute and return, kill the app mid-session and reopen, finish a session, end early, fresh-start after 3 idle days (change the phone date to test).
- [ ] Largest font size, dark mode, small screen, landscape: no overflow on Home, Focus, Contract, Progress, Settings.
- [ ] TalkBack: every button is announced; the timer reads minutes remaining; the progress chart has a text summary.
- [ ] Upgrade test: install the previous release, create data, install this one over it, confirm data survives (database migrations).
- [ ] Update `docs/privacy.md` if anything about data changed.

## App identity (edit in the generated android folder)
- `android/app/src/main/AndroidManifest.xml`: `android:label="Momentum"`.
- Application id (`namespace` / `applicationId` in `android/app/build.gradle*`): choose it once, e.g. `com.yourname.momentum`. You cannot change it after publishing.
- Version in `pubspec.yaml`: `version: 1.0.0+1` (build number must increase every upload).
- Launcher icon: use the `flutter_launcher_icons` package with your own artwork (`assets/brand/logo.png` is a placeholder).

## Signing (never commit secrets)
1. Create a keystore once: `keytool -genkey -v -keystore $HOME/momentum-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload` and BACK IT UP somewhere safe.
2. Create `android/key.properties` (see `docs/key.properties.example`) and wire it into `android/app/build.gradle*` following the Flutter docs "Build and release an Android app".
3. Add the entries in `docs/gitignore_additions.txt` to `.gitignore`.
4. `flutter build appbundle --release`. Test the release build on a device (not just debug).
5. Use Play App Signing.

## Play Console
- [ ] Data safety form matches `docs/privacy.md` exactly.
- [ ] Privacy policy URL is live.
- [ ] Verify that timed, daily, and study-only app blocks work on supported devices, and complete the Accessibility API declaration before a Play release. The browser-free pledge is a reminder.
- [ ] Do not claim health, therapy or ADHD treatment effects; the app gives study-habit suggestions only.
- [ ] Content rating questionnaire, target audience (see the children note in privacy.md), screenshots, short and full description.
- [ ] Start with Internal testing, then Closed testing with at least a few real students before Production.

## Optional completion notification
The timer works without notifications. To add one: `flutter pub add flutter_local_notifications`, implement `NotificationService` (schedule at `at`, cancel on `cancel`), request the notification permission on Android 13+, handle denial by doing nothing, and pass it as `notifications:` to `AppDependencies`. Follow the package's Android setup (it needs Gradle desugaring settings).

## After launch
- Watch Play Console crash and ANR reports. Fix crashes before features.
- Keep a short changelog and a support email in the listing.
