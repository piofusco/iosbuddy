# iOS Buddy (macOS)

<img src="IOSBuddy/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="128" />

## Install 📦

Download `IOSBuddy-<version>.zip` from the [latest release](https://github.com/piofusco/iosbuddy/releases/latest), unzip, and drag `IOSBuddy.app` to `/Applications`. Releases are signed with Developer ID and notarized, so the app opens without a Gatekeeper warning. Requires macOS 26.

To measure and clear **Device Backups**, grant iOS Buddy Full Disk Access (System Settings > Privacy & Security > Full Disk Access).

## Setup ⚙️

### Generate the Project with Xcodegen

To get started, you'll need to generate the `IOSBuddy.xcodeproj`. This repository uses [Xcodegen](https://github.com/yonaskolb/XcodeGen). You'll first need to install [Homebrew](https://brew.sh/), then install Xcodegen with the following command:

```bash
brew install xcodegen
```

Once installed, generate the Xcode project by running:

```bash
xcodegen generate
```

**Note**: You'll need to run this command when:
1. Adding/removing a file.
2. Adding/removing a dependency.
3. Updating any part of the Xcode project.

This project uses **Xcode 26.1**.

## Architecture

MVVM. `@Observable @MainActor` ViewModels. SwiftUI throughout via `MenuBarExtra`.

- `IOSBuddy/App/` — app entry point
- `IOSBuddy/Screens/` — views and view models, grouped by feature
- `IOSBuddy/Services/` — business logic behind protocols for testability

## Testing

Two schemes:

- `IOSBuddy` — run the app
- `IOSBuddyTests` — unit tests

Tests use **Swift Testing** (`@Test`, `#expect`). Mocks follow an invocation-tracking pattern (`*Invocations` counters + `next*` seed values).

## Releasing 🚀

Releases are built locally with fastlane:

```bash
bundle install
bundle exec fastlane mac release version:1.0.0
```

The lane bumps `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `project.yml`, runs the tests, archives with Developer ID signing, notarizes and staples, zips the app, commits the bump, tags `v<version>`, pushes, and creates the GitHub release with generated notes. Add `dry_run:true` to build and notarize without committing, tagging or publishing.

Requirements:
- A **Developer ID Application** certificate in the keychain (Xcode > Settings > Accounts > Manage Certificates).
- The App Store Connect API key at `AuthKey_M9DFLB62QL.p8` in the repo root (gitignored), or its path in `ASC_KEY_PATH`.
- The GitHub CLI, signed in: `brew install gh && gh auth login`.
- A clean working tree on `main`.
