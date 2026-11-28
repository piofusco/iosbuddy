# Parity Plan

**Status (2026-11-28):** phases 1–4 done on branch `parity-cleanup`.

Bring IOSBuddy in line with the conventions in `CLAUDE.md` (shared with Skrong and Lanesnap). Each phase is one branch. Behavior-preserving phases need a green suite before and after; behavior changes follow the TDD steps.

## Phase 1 — Mechanical (no behavior change)

1. Move the `FileManager` extensions (`directorySize(at:)`, `removeAndRecreate(at:)`) out of `Services/CleanableService.swift` into `FileManager+Extensions/FileManager+Directory.swift`.
2. Delete the unused `CleanableService.formattedSize()` extension.
3. One parameter per line: the `SimulatorDevice(...)` call in `SimulatorDeviceService.parseDevices`, the `UNNotificationRequest(...)` call, and the `init(url: URL = ...)` declarations whose default spans lines.
4. Settle the app name: the menu now says "iOS Buddy" but "Quit IOSBuddy" and the README still say "IOSBuddy".

## Phase 2 — Dependencies behind protocols

Today four types are `static`-only and two are created inline, so view models can't be tested without touching real `UserDefaults`, login items or notifications.

1. `AppSettings` → `protocol SettingsStore` + `DefaultSettingsStore(defaults: UserDefaults)`. Also absorbs the `autoClearSchedule` key in `MenuViewModel` and the `clearAll_<name>` keys in `ServiceRowViewModel`. Keys in one `UserDefaults+Extensions/` file.
2. `SizeHistoryStore` → protocol + `Default*` taking `UserDefaults`.
3. `LaunchAtLoginService` → protocol + `DefaultLaunchAtLoginService` (`SMAppService`).
4. `NotificationService` → protocol + `DefaultNotificationService` (`UNUserNotificationCenter`).
5. `SimulatorDeviceService` → protocol + `SimctlSimulatorDeviceService`, injected into `MenuViewModel` instead of `SimulatorDeviceService()` in two methods.
6. `ServiceRowViewModel` checks `service as? any DerivedDataService` instead of `DefaultDerivedDataService`, so `MockDerivedDataService` covers the project breakdown.
7. Disk-free and Xcode-running checks behind small protocols (`DiskSpaceProvider`, `RunningAppsProvider`) so the warnings are testable.
8. Mocks for each in `IOSBuddyTests/Mocks/`; move `MockCleanableService` and `MockDerivedDataService` there too.

## Phase 3 — Concurrency

1. Add `TaskLauncher` / `DefaultTaskLauncher` and `MockTaskLauncher` (copy from Lanesnap).
2. Replace view `Task { await viewModel.x() }` calls with synchronous intents that guard repeat taps: `refreshTapped()`, `clearAllTapped()`, `clearTapped()`, `clearProjectTapped(_:)`, `deleteSimulatorTapped(_:)` (`MenuView`, `ServiceRowView`, `SimulatorDeviceView`).
3. Make it explicit that directory scans run off the main actor. Today the services' `async` methods run on the global executor only because `project.yml` doesn't turn on `NonisolatedNonsendingByDefault` (Approachable Concurrency). With that setting they would run on the caller's actor, and `directorySize` would block the menu on big DerivedData folders. Mark the scan work `@concurrent`.
4. `SimulatorDeviceService.runSimctl` reads the pipe only after exit; a large `simctl list` can fill the pipe buffer and hang. Read while running.

## Phase 4 — Correctness found during review

1. **Double counting**: `DefaultBuildCacheService` measures `com.apple.dt.Xcode` and `org.swift.swiftpm` caches, which `DefaultXcodeCacheService` and `DefaultSPMCacheService` also measure. The total overstates recoverable space. Drop Build Caches or make it cover different folders.
2. `DerivedDataProject.id` is a fresh `UUID()` each scan, so the list re-identifies every row on refresh. Use the URL.
3. `SizeHistoryStore` records the size *after* clearing (usually ~0), so the chart shows the floor, not growth. Record on refresh, or record both.
4. Notifications fire once per service during Clear All (up to 9). Send one summary for Clear All and auto-clear.
5. Auto-clear only runs while the app is open and resets its timer on every launch, so "daily" can never fire if the Mac sleeps or the app restarts. Store the last run date and check it on launch and on wake.
6. Previews: `SizeHistoryView` and `SimulatorDeviceView` have no `#Preview`.

## Decided

IOSBuddy keeps system styling and does not adopt AmericoStyle (iOS-only).
