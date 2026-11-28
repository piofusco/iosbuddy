import Foundation
import Observation

@Observable
@MainActor
final class MenuViewModel {
    let rows: [ServiceRowViewModel]
    var totalSize: String = "Calculating..."
    var totalBytes: Int64 = 0
    var isClearing: Bool = false
    var isRefreshing: Bool = false
    var showLowDiskWarning: Bool = false
    var isXcodeRunning: Bool = false
    var launchAtLoginError: String? = nil
    var sortedBySize: Bool = false
    var showSimulators: Bool = false
    var simulatorDevices: [SimulatorDevice] = []
    var isLoadingSimulators: Bool = false
    var simulatorError: String? = nil

    var notificationsEnabled: Bool {
        didSet { settings.notificationsEnabled = notificationsEnabled }
    }
    var diskWarningThresholdGB: Double {
        didSet { settings.diskWarningThresholdGB = diskWarningThresholdGB }
    }
    /// Changing the schedule restarts the clock, so the first auto-clear comes one full interval
    /// later instead of immediately.
    var autoClearSchedule: AutoClearSchedule {
        didSet {
            settings.autoClearSchedule = autoClearSchedule
            settings.lastAutoClearAt = now()
        }
    }

    var displayRows: [ServiceRowViewModel] {
        sortedBySize ? rows.sorted { $0.rawBytes > $1.rawBytes } : rows
    }

    private let settings: any SettingsStore
    private let launchAtLogin: any LaunchAtLoginService
    private let notifications: any NotificationService
    private let simulatorService: any SimulatorDeviceService
    private let diskSpace: any DiskSpaceProvider
    private let runningApps: any RunningAppsProvider
    private let taskLauncher: any TaskLauncher
    private let now: () -> Date
    private var autoClearTimer: Timer?
    private var deletingSimulatorIDs: Set<SimulatorDevice.ID> = []

    init(
        services: [any CleanableService] = MenuViewModel.defaultServices(),
        settings: any SettingsStore = DefaultSettingsStore(),
        historyStore: any SizeHistoryStore = DefaultSizeHistoryStore(),
        launchAtLogin: any LaunchAtLoginService = DefaultLaunchAtLoginService(),
        notifications: any NotificationService = DefaultNotificationService(),
        simulatorService: any SimulatorDeviceService = SimctlSimulatorDeviceService(),
        diskSpace: any DiskSpaceProvider = DefaultDiskSpaceProvider(),
        runningApps: any RunningAppsProvider = WorkspaceRunningAppsProvider(),
        taskLauncher: any TaskLauncher = DefaultTaskLauncher(),
        now: @escaping () -> Date = { .now }
    ) {
        self.settings = settings
        self.launchAtLogin = launchAtLogin
        self.notifications = notifications
        self.simulatorService = simulatorService
        self.diskSpace = diskSpace
        self.runningApps = runningApps
        self.taskLauncher = taskLauncher
        self.now = now
        notificationsEnabled = settings.notificationsEnabled
        diskWarningThresholdGB = settings.diskWarningThresholdGB
        autoClearSchedule = settings.autoClearSchedule
        rows = services.map {
            ServiceRowViewModel(
                service: $0,
                settings: settings,
                historyStore: historyStore,
                notifications: notifications,
                taskLauncher: taskLauncher
            )
        }
    }

    /// Called once at launch: asks for notification permission, measures everything, then starts
    /// the auto-clear check. Measuring first gives an auto-clear's notification the real bytes freed.
    func start() async {
        await notifications.requestAuthorization()
        await refreshAll()
        startAutoClearTimer()
        checkAutoClear()
    }

    func refreshTapped() {
        guard !isRefreshing else { return }
        isRefreshing = true
        taskLauncher.launch { [weak self] in
            await self?.refreshAll()
        }
    }

    func clearAllTapped() {
        guard !isClearing else { return }
        isClearing = true
        taskLauncher.launch { [weak self] in
            await self?.clearAll()
        }
    }

    func deleteSimulatorTapped(_ device: SimulatorDevice) {
        guard !deletingSimulatorIDs.contains(device.id) else { return }
        deletingSimulatorIDs.insert(device.id)
        taskLauncher.launch { [weak self] in
            await self?.deleteSimulator(device)
            self?.deletingSimulatorIDs.remove(device.id)
        }
    }

    /// Runs Clear All when the auto-clear interval has passed since the last run. The last run is
    /// saved, so a missed run (app quit, Mac asleep) happens at the next check instead of never.
    func checkAutoClear() {
        guard let interval = autoClearSchedule.interval, !isClearing else { return }
        guard let lastRun = settings.lastAutoClearAt else {
            settings.lastAutoClearAt = now()
            return
        }
        guard now().timeIntervalSince(lastRun) >= interval else { return }
        settings.lastAutoClearAt = now()
        clearAllTapped()
    }

    func refreshAll() async {
        isRefreshing = true
        await withTaskGroup(of: Void.self) { group in
            for row in rows {
                group.addTask { await row.refresh() }
            }
        }
        updateTotal()
        checkDiskSpace()
        checkXcodeRunning()
        isRefreshing = false
    }

    /// Clears every included row and sends one summary notification instead of one per row.
    func clearAll() async {
        isClearing = true
        let includedRows = rows.filter(\.isIncludedInClearAll)
        let bytesFreed = await withTaskGroup(of: Int64.self) { group in
            for row in includedRows {
                group.addTask { await row.clear(notifies: false) }
            }
            var total: Int64 = 0
            for await bytes in group {
                total += bytes
            }
            return total
        }
        updateTotal()
        isClearing = false
        if !includedRows.isEmpty && settings.notificationsEnabled {
            notifications.notifyClearedAll(bytesFreed: bytesFreed)
        }
    }

    func updateTotal() {
        totalBytes = rows.reduce(Int64(0)) { $0 + $1.rawBytes }
        totalSize = ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }

    var launchAtLoginEnabled: Bool {
        launchAtLogin.isEnabled
    }

    func toggleLaunchAtLogin() {
        do {
            try launchAtLogin.setEnabled(!launchAtLogin.isEnabled)
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
        }
    }

    func refreshSimulators() async {
        isLoadingSimulators = true
        simulatorError = nil
        do {
            simulatorDevices = try await simulatorService.devices()
        } catch {
            simulatorError = error.localizedDescription
        }
        isLoadingSimulators = false
    }

    func deleteSimulator(_ device: SimulatorDevice) async {
        do {
            try await simulatorService.delete(device)
            await refreshSimulators()
        } catch {
            simulatorError = error.localizedDescription
        }
    }

    /// Checks hourly. The timer doesn't fire while the Mac sleeps, so the app also calls
    /// `checkAutoClear()` on wake.
    private func startAutoClearTimer() {
        autoClearTimer?.invalidate()
        autoClearTimer = Timer.scheduledTimer(withTimeInterval: 3_600, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkAutoClear()
            }
        }
    }

    private func checkDiskSpace() {
        let threshold = Int64(diskWarningThresholdGB * 1_024 * 1_024 * 1_024)
        showLowDiskWarning = diskSpace.freeBytes() < threshold
    }

    private func checkXcodeRunning() {
        isXcodeRunning = runningApps.isRunning(bundleIdentifier: "com.apple.dt.Xcode")
    }

    static func defaultServices() -> [any CleanableService] {
        [
            DefaultDerivedDataService(),
            DefaultDeviceSupportService(),
            DefaultSimulatorCacheService(),
            DefaultSPMCacheService(),
            DefaultXcodeCacheService(),
            DefaultArchivesService(),
            DefaultDeviceBackupService(),
            DefaultCrashLogsService()
        ]
    }
}
