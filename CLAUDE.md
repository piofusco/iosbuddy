# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Permissions

Claude may run the following without asking:
- Any `bash`, `python`, or shell command for research, exploration, or planning
- `xcodegen generate`
- Reading `.xcresult` bundles (e.g. via `xcrun xcresulttool`)
- `git log`, `git stash list`, `git diff`, and `find`/`grep` for locating prior plans, WIP, or context
- `killall IOSBuddy` to quit a running build

Do **not** run `xcodebuild` (builds or tests). Ask the user to build or run tests and share the result.

## Commands

**Generate the Xcode project** (required after adding/removing files or changing project config; the `.xcodeproj` and `Info.plist` are generated and gitignored):
```bash
xcodegen generate
```

Schemes: `IOSBuddy` (run the app), `IOSBuddyTests` (unit tests).

**Run all tests:**
```bash
bundle exec fastlane mac test
```

**Publish a GitHub release** (Developer ID signed, notarized; see README "Releasing"). Pushes and publishes, so only run it when the user asks:
```bash
bundle exec fastlane mac release version:1.2.3            # dry_run:true builds and notarizes only
```

## Architecture

Read `docs/ARCHITECTURE.md` for the full map. Keep it current when you change the shape of the app. Cleanup to bring existing code in line with the rules below is tracked in `docs/PARITY_PLAN.md`; existing code that breaks a rule is listed there, so don't copy it.

IOSBuddy is a macOS menu bar app (`MenuBarExtra`, `.window` style, `LSUIElement`) that measures and clears Xcode and simulator disk usage. Each cleanable location is a `CleanableService`; the menu shows one `ServiceRowViewModel` per service.

### Swift version

**Swift 6** (`SWIFT_VERSION: 6.0`), minimum deployment target **macOS 26**. All new code must satisfy Swift 6 concurrency. View models are `@MainActor`. File system scans and `simctl` calls run off the main actor on plain values.

### Testing

Tests use Swift Testing (`import Testing`, `@Test`, `#expect`) in the `IOSBuddyTests` target. Tests mirror the app's folder layout. Mocks (`Mock*`) track calls with `*Invocations` counters and return seeded `next*` values. File system services are tested against a temporary directory passed through their `url:` initializer, never the real `~/Library`.

## Code conventions

- **System styling.** IOSBuddy does not use AmericoStyle (it is iOS-only). Use SwiftUI system fonts and semantic colors, and the app's own icons through `ImageAsset`.
- **Macros on separate lines.** Never chain attributes on one line (e.g. `@Observable @MainActor final class` → each on its own line).
- **Multi-parameter declarations: one parameter per line, including the last**, closing `)` on its own line. Applies to `func`, `init`, type declarations and multi-line call sites.
- **No bare fire-and-forget `Task {}` in view models or services.** Inject a `TaskLauncher` (default `DefaultTaskLauncher()`) and call `taskLauncher.launch { … }`; tests pass `MockTaskLauncher`, which holds the work until the test calls `await taskLauncher.runPending()` (assert the synchronous state right after the tap, then the result after running). Views call a synchronous view-model intent (e.g. `clearAllTapped()`) that guards repeat taps. Allowed: SwiftUI `.task {}`, stored cancellable handles, and `Task { @MainActor in … }` hops out of `nonisolated` callbacks (e.g. `Timer`). Never start a long-lived task in an `init`.
- **No singletons and no static-only service types.** Never use `static let shared` / `static var shared`, and don't wrap `UserDefaults`, `SMAppService` or `UNUserNotificationCenter` in `static` functions. Use constructor injection or `@Environment`.
- Dependencies sit behind protocols so they can be mocked. Concrete implementations are named `Default*` (or describe the backing tech, e.g. `SimctlSimulatorDeviceService`).
- View models depend on protocols, never concrete types: check `service as? any DerivedDataService`, not `service is DefaultDerivedDataService`.
- Wrappers over Apple APIs go in the relevant `+Extensions` folder (e.g. `FileManager+Extensions/`, `UserDefaults+Extensions/`). `UserDefaults` keys live in one place, not as string literals in view models.
- Design for unit testability: inject dependencies via initializer, default to the real implementation, accept a protocol in tests.
- **Destructive actions are confirmed inline** (Cancel / Clear buttons in place), not with `confirmationDialog`, which dismisses the `MenuBarExtra` window.
- **TDD is mandatory. No exceptions.** For every behavior change or bug fix:
  1. Write the test first. Do not touch implementation files.
  2. Predict which tests will fail and why. Then ask the user to run the tests and share the output. Wait for confirmation they fail (matching the prediction) before proceeding.
  3. Only then write implementation code to make them pass.
  4. Ask the user to run tests again and confirm green.
  - Check for existing mocks and test files before creating new ones — never duplicate.
  - Never write or edit implementation code before a failing test exists.
  - **Stubs are required alongside tests.** When a test calls something that doesn't exist yet, add an empty stub in the same step. Stubs use no-ops or default return values — never `fatalError`. Tests must compile and fail at assertion level.
  - **Never index arrays directly in tests when they might be empty.** This includes any array a stub leaves empty. Use `map(\.property)`, `[safe:]`, or check `count` first. A crash is not a red test.
  - **Tests must compile and be crash-free.** Failing only at `#expect` / `#require`.
  - Behavior-preserving refactors (moving files, injecting a dependency with the same default) don't need a red step, but the full suite must be green before and after.

### SwiftUI Previews

Every new SwiftUI view file must include a `#Preview` block that compiles, renders without crashing, injects what it needs (e.g. a `MenuViewModel` built from `PreviewCleanableService`s), and shows the primary content path, not just the empty state.
