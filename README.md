<div align="center">

# Momentum 3.0

### Build Focus. Protect Your Future Self.

**Start with 10 minutes. Protect your focus. Return stronger tomorrow.**

A bright, psychology-adapted focus and study companion for Android students.

[Download APK](https://github.com/Darshan-RA/Momentum/releases) · [Privacy](docs/privacy.md) · [Architecture](docs/architecture.md)

</div>

---

## About Momentum

Momentum helps students begin studying, protect their attention, recover after distractions, and build self-trust through visible progress.

It is designed to feel like a supportive focus coach—not a strict screen-time blocker or a generic Pomodoro timer.

Momentum never uses shame, guilt, fear, insults, or unhealthy comparison. When a day does not go as planned, the user can always begin again.

## Features

### Focus sessions

- 10-minute Quick Start
- 25-minute Pomodoro
- 50-minute Deep Work
- Revision and recovery sessions
- Custom durations and intentions
- Pause, resume, and early-ending support
- Calm completion and break experiences

### Study planning

- Subjects and color-coded tasks
- Daily focus plans
- Exam countdowns
- Session history
- Custom study intentions
- Quick access to the next useful task

### Focus audio

Momentum includes optional ambient study sounds:

- Deep Focus
- Calm Focus
- Alpha-inspired Focus
- Beta-inspired Focus
- Gamma-inspired Focus
- Dopamine Reset
- Exam Mode

These tracks are intended to support a calm study environment. Momentum does not make medical or guaranteed brainwave claims.

### Distraction Control

- Installed-app selection
- Usage-based app suggestions
- Daily app limits
- Timed app blocks
- Block selected apps during study
- Psychological distraction redirects
- Browser shielding during focus
- Deliberate emergency access

Usage Access and Accessibility permissions are optional and must be enabled by the user.

Momentum does not read, store, or transmit browsing content or browsing history. Private browser tabs cannot be reliably detected, so the selected browser application can be shielded during a focus session instead.

### Progress and Focus Insights

- Today’s Momentum
- Daily focus minutes
- Weekly focus charts
- Session completion rate
- Subject distribution
- Best focus window
- Active-day calendar
- Achievements and optional streaks
- Supportive recovery insights

### Dopamine Map

The Dopamine Map turns completed study activity into an interactive visual universe.

It represents:

- Focus Energy
- Momentum Flow
- Distraction Gravity
- Recovery Strength
- Reward Sparks
- Focus Zones
- Subject Strength
- Momentum consistency

The Dopamine Map is a motivational visualization of attention and behavioral momentum. It is not a medical measurement of dopamine.

### Focus Rooms

- Solo Focus
- Invite-only rooms
- Two to eight participants
- Synchronized focus timers
- Group Momentum
- Supportive participant status
- No public rankings
- No comparison-based pressure

Online rooms require a connected room service. Solo Focus remains available offline.

## Energy Playground

Momentum 3.0 introduces the bright **Energy Playground** design system.

| Element | Style |
|---|---|
| Background | Soft cream and lavender |
| Primary accent | Vivid violet |
| Focus accent | Electric blue |
| Success accent | Fresh green |
| Motivation accent | Warm coral |
| Reward accent | Sunny yellow |
| Dopamine Map accent | Pink-magenta |
| UI font | Plus Jakarta Sans |
| Timer font | JetBrains Mono |

The interface uses colorful gradients, rounded cards, soft shadows, friendly icons, and purposeful animations.

## Psychology and tone

Momentum uses supportive, non-judgmental language:

- “You can begin again.”
- “One small action is enough.”
- “Your momentum is waiting.”
- “You chose your future self.”
- “You showed up today.”
- “Let’s make it easy.”
- “You are building self-trust.”

Progress is shown to encourage the user—not to shame or compare them.

## Privacy

- Core functionality works without an account.
- Tasks and sessions are stored locally by default.
- Momentum does not collect browsing content or history.
- Permissions are explained before being requested.
- Cloud synchronization is optional.
- Online Focus Rooms are optional.
- Users remain in control of app limits and protection rules.

Read the full [Privacy Notes](docs/privacy.md).

## Download and install

1. Open the [Momentum Releases](https://github.com/Darshan-RA/Momentum/releases) page.
2. Select the latest release.
3. Download `Momentum-3.0-Android.apk`.
4. Open the APK on your Android device.
5. If Android asks, allow installation from the selected browser or file manager.
6. Install and open Momentum.

> The current APK is intended for direct sideloading and testing. A private production upload key and Play App Signing are required before publishing through Google Play.

## Development setup

### Requirements

- Flutter SDK
- Android SDK or Android Studio
- Java Development Kit
- Android device or emulator

### Clone the project

```bash
git clone https://github.com/Darshan-RA/Momentum.git
cd Momentum
```

### Install dependencies

```bash
flutter pub get
```

### Run the application

```bash
flutter run
```

### Run analysis and tests

```bash
flutter analyze
flutter test
```

### Build the Android APK

```bash
flutter build apk --release
```

The generated APK will be available at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Verification

Momentum 3.0 was checked with:

- Clean Flutter static analysis
- 81 passing automated tests
- 360-pixel-wide phone layout testing
- SQLite migration testing
- Android APK signature verification
- Android ZIP-alignment verification

## Project structure

```text
lib/
├── core/               Theme, widgets, time and shared utilities
├── data/               Local database and optional synchronization
├── features/
│   ├── auth/
│   ├── contract/
│   ├── focus/
│   ├── home/
│   ├── onboarding/
│   ├── progress/
│   ├── protection/
│   ├── psychology/
│   ├── recovery/
│   ├── rooms/
│   ├── settings/
│   ├── study/
│   └── tasks/
└── services/

android/                Native Android integrations
assets/                 Branding, fonts and focus audio
docs/                   Architecture, privacy and release notes
integration_test/       End-to-end study flow
test/                   Unit and widget tests
```

## Current limitations

- App detection and blocking require Android permissions.
- Android behavior can vary between device manufacturers.
- Private browser tabs cannot be identified reliably.
- Friend Focus Rooms require a configured backend.
- The current downloadable APK is not a Google Play production build.

## Product promise

> You are not behind. You are one small action away from momentum.

## Contributing

Suggestions, bug reports, and thoughtful improvements are welcome through GitHub Issues.

Please keep contributions:

- Supportive and non-judgmental
- Privacy-conscious
- Accessible and readable
- Honest about Android capabilities
- Free from medical or guaranteed productivity claims

## License

A software license has not been selected yet. Until one is added, the source code remains protected by standard copyright rules.

---

<div align="center">

**Momentum 3.0 — Start small. Build focus. Return stronger.**

</div>
