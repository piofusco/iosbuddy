# iOS Buddy (macOS)

<img src="IOSBuddy/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="128" />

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
