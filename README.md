# Study Focus

A student study planner app built with Flutter. Create and manage assignments, keep deadlines visible, complete 25-minute focus sessions, and track your study progress.

## Features

- Welcome, sign-in/sign-up demo flow, and three-step onboarding
- Home dashboard and bottom navigation
- Task forms with subject, notes, deadline, and full create/read/update/delete actions
- Local persistence for tasks, profile, and progress
- 25-minute focus timer with pause, resume, reset, and completion reward
- Progress statistics, levels, and achievement badges

The sign-in screen is a local demonstration; it does not connect to an authentication provider. Data is stored on the device using SharedPreferences.

## Open on iPhone

Open the published web version in Safari and use **Share → Add to Home Screen**. The PWA keeps tasks and progress in the browser on that device. It does not require TestFlight.

Web source is in `web/`. The `docs/` directory contains the static site used by GitHub Pages.

## Build a release APK

```sh
flutter pub get
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.
