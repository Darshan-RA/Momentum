# Momentum 3.0 — Energy Playground

This release implements the attached *Momentum Complete App Architecture, UI & Development Guide* on top of the existing application.

## What changed

- Energy Playground is the default theme for fresh installs, using the specified cream, lavender, violet, blue, green, coral, yellow, and pink palette.
- Plus Jakarta Sans is the primary interface typeface; JetBrains Mono remains exclusive to timer digits.
- Home now includes a time-based greeting, emotional check-in, adaptive supportive copy, Momentum Ring, 10- and 25-minute starts, focus plan, Explore Momentum carousel, daily challenge, and focus insight.
- The five-tab navigation now follows Home, Study, Progress, Rooms, and Control.
- The Dopamine Map uses a bright cosmic palette and explicitly describes itself as a motivational view of attention—not a medical dopamine measurement.
- Control surfaces Auto Detect, app timers, Focus Lock, Private Browsing Shield, and transparent Android permission behavior.
- Abstract backgrounds, card geometry, shadows, rounded icon containers, motion, and progress visuals follow the Version 3.0 design system.
- Existing tasks, sessions, offline storage, focus audio, app limits, rooms, progress, recovery, and privacy behavior are preserved.

## Verification

- `flutter analyze`: no issues.
- `flutter test`: 81 tests passed.
- 360-pixel-wide layout test passed.
- Android release APK built successfully.

## Android protection notes

App detection and blocking require the user to grant Android Usage Access and Accessibility permissions. Momentum does not read or store browsing content or history. Private tabs cannot be identified reliably; the app can shield the selected browser during focus instead.

The included APK uses the existing sideload/debug signing identity so it can update the previous supplied Momentum builds. A private upload key and Play App Signing are still required for store publication.
