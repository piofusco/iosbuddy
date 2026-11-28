# Architecture

IOSBuddy is a macOS 26 menu bar app that shows how much disk space Xcode and the simulators use, and clears it. SwiftUI throughout, MVVM with `@Observable` `@MainActor` view models, XcodeGen project.

## Folder map

```
IOSBuddy/
  App/IOSBuddyApp.swift        MenuBarExtra scene + AppDelegate, which owns the MenuViewModel and runs launch/wake work
  Models/                      Value types
    AutoClearSchedule          never / daily / weekly
    SimulatorDevice            one simctl device
    SizeRecord                 one size sample
  FileManager+Extensions/      directorySize(at:), removeAndRecreate(at:)
  UserDefaults+Extensions/     every UserDefaults key
  Screens/
    Menu/                      MenuView + MenuViewModel (whole window), ServiceRowView + ServiceRowViewModel (one row)
    History/SizeHistoryView    Swift Charts history for one service
    Simulators/SimulatorDeviceView   list and delete simulator devices
  Services/                    One CleanableService per location, plus app services and TaskLauncher
  Utilities/                   ImageAsset (asset names), PreviewServices (DEBUG preview fakes)
IOSBuddyTests/                 Mirrors IOSBuddy/; mocks in IOSBuddyTests/Mocks/
```

## Cleanable services

`CleanableService` (`name`, `totalSize()`, `clear()`) is the core abstraction. Each implementation takes its root `URL` in `init(url:)` so tests point it at a temp directory.

| Service | Location | Clear behavior |
|---|---|---|
| `DefaultDerivedDataService` | `~/Library/Developer/Xcode/DerivedData` | Remove and recreate; also per-project clear (`DerivedDataService`) |
| `DefaultDeviceSupportService` | `~/Library/Developer/Xcode/<platform> DeviceSupport` | Delete every version except the newest per platform |
| `DefaultSimulatorCacheService` | `~/Library/Developer/CoreSimulator/Caches` | Remove and recreate |
| `DefaultSPMCacheService` | `~/Library/Caches/org.swift.swiftpm` | Remove and recreate |
| `DefaultXcodeCacheService` | `~/Library/Caches/com.apple.dt.Xcode` | Remove and recreate |
| `DefaultArchivesService` | `~/Library/Developer/Xcode/Archives` | Remove and recreate |
| `DefaultDeviceBackupService` | `~/Library/Application Support/MobileSync/Backup` | Remove and recreate |
| `DefaultCrashLogsService` | `~/Library/Logs/DiagnosticReports` | Remove and recreate |

Each folder belongs to exactly one service, so the total never double-counts. The scan and clear methods are `@concurrent`, so they never block the menu.

App services, each a protocol with a default implementation injected into the view models:

| Protocol | Default | Backed by |
|---|---|---|
| `SettingsStore` | `DefaultSettingsStore` | `UserDefaults` |
| `SizeHistoryStore` | `DefaultSizeHistoryStore` | `UserDefaults` JSON, one record per day, last 30 |
| `LaunchAtLoginService` | `DefaultLaunchAtLoginService` | `SMAppService` |
| `NotificationService` | `DefaultNotificationService` | `UNUserNotificationCenter` |
| `SimulatorDeviceService` | `SimctlSimulatorDeviceService` | `xcrun simctl list/delete` |
| `DiskSpaceProvider` | `DefaultDiskSpaceProvider` | `FileManager` file system attributes |
| `RunningAppsProvider` | `WorkspaceRunningAppsProvider` | `NSWorkspace` |
| `TaskLauncher` | `DefaultTaskLauncher` | `Task {}` |

## Flow

1. At launch `AppDelegate` calls `MenuViewModel.start()`: request notification permission, refresh, start the hourly auto-clear timer, check auto-clear. It skips this under tests. Opening the menu refreshes again.
2. `MenuViewModel` builds a `ServiceRowViewModel` per service.
3. Refresh measures every service in parallel (task group), records each size in history (one sample per day), updates the total, and checks free disk space against the threshold and whether Xcode is running.
4. Views call synchronous intents (`refreshTapped()`, `clearAllTapped()`, `clearTapped()`, `clearProjectTapped(_:)`, `deleteSimulatorTapped(_:)`). Each ignores repeat taps while its work runs and launches the work through `TaskLauncher`.
5. Clearing one row deletes, re-measures and notifies with the bytes freed. Clear All clears the included rows without per-row notifications, then sends one summary.
6. Auto-clear: `checkAutoClear()` runs hourly and on wake. It runs Clear All once the schedule's interval has passed since `lastAutoClearAt`. The first check, and any schedule change, only starts the clock.
7. Settings (notifications, low-disk threshold, auto-clear schedule and last run, launch at login, per-row include in Clear All) persist through `SettingsStore`.
