# Momentum 3.0

> Start with 10 minutes. Protect your focus. Return stronger tomorrow.

Momentum is a psychology-adapted Android focus and study companion designed for students. It combines supportive coaching, focused study sessions, distraction protection, and motivating progress visualizations.

Momentum never uses shame, guilt, fear, or unhealthy comparison. It helps users begin small, recover after difficult days, and build self-trust through consistent action.

## Highlights

- Energy Playground visual design
- Mood-adaptive Home screen
- 10-minute Quick Start
- 25-minute Pomodoro sessions
- Custom focus sessions
- Subjects, tasks, and study plans
- Focus audio and ambient study sounds
- User-selected app blocking
- Per-app daily limits and timed blocks
- Psychological distraction redirects
- Weekly progress charts and focus insights
- Interactive Dopamine Map
- Recovery and Fresh Start experiences
- Solo focus and invite-only Focus Rooms
- Offline-first local storage

## Energy Playground

Momentum 3.0 uses a bright and emotionally warm design system featuring:

- Plus Jakarta Sans for interface text
- JetBrains Mono for timer digits
- Cream and lavender backgrounds
- Violet, blue, green, coral, yellow, and pink accents
- Rounded cards, soft shadows, gradients, and supportive animations

## Dopamine Map

The Dopamine Map is a motivational visualization of attention and behavioral momentum.

It represents:

- Focus Energy
- Momentum Flow
- Distraction Gravity
- Recovery Strength
- Reward Sparks
- Subject Strength
- Focus Zones

It is not a medical measurement of dopamine.

## Distraction protection

Momentum can provide:

- Installed-app selection
- Usage-based app suggestions
- Daily app limits
- Timed app blocks
- Focus-session blocking
- Psychological redirect screens
- Browser shielding during focus

Android Usage Access and Accessibility permissions are optional and must be enabled by the user.

Momentum does not read, store, or transmit browsing content or browsing history. Private browser tabs cannot be detected reliably, so the browser application can be shielded during focus instead.

## Privacy

- Tasks and sessions are stored locally by default.
- No account is required for offline use.
- No browsing content is collected.
- Permissions are explained before they are requested.
- Cloud synchronization and online rooms are optional.

See [docs/privacy.md](docs/privacy.md) for more information.

## Installation

1. Open the [Releases](https://github.com/Darshan-RA/Momentum/releases) page.
2. Download `Momentum-3.0-Android.apk`.
3. Open the APK on an Android device.
4. Allow installation from the selected browser or file manager if Android requests it.
5. Install and open Momentum.

Android 7.0 or later is recommended.

The current APK is intended for direct sideloading and testing. A production upload key and Play App Signing will be required for a Google Play release.

## Development

Momentum is built with Flutter and includes native Android integrations.

### Requirements

- Flutter SDK
- Android Studio or Android SDK
- Java Development Kit
- Android device or emulator

### Run locally

```bash
flutter pub get
flutter analyze
flutter test
flutter run
