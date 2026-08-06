import AppKit
import Foundation
import Observation

@Observable
@MainActor
final class MenuViewModel {
    let rows: [ServiceRowViewModel]
    var totalSize: String = "Calculating..."
    var totalBytes: Int64 = 0
    var isClearing: Bool = false
    var showLowDiskWarning: Bool = false
    var isXcodeRunning: Bool = false
    var launchAtLoginError: String? = nil
    var sortedBySize: Bool = false
    var showSimulators: Bool = false
    var simulatorDevices: [SimulatorDevice] = []
    var isLoadingSimulators: Bool = false
    var simulatorError: String? = nil

    var notificationsEnabled: Bool = AppSettings.notificationsEnabled {
        didSet { AppSettings.notificationsEnabled = notificationsEnabled }
    }
    var diskWarningThresholdGB: Double = AppSettings.diskWarningThresholdGB {
        didSet { AppSettings.diskWarningThresholdGB = diskWarningThresholdGB }
    }
    var autoClearSchedule: AutoClearSchedule {
        didSet {
            UserDefaults.standard.set(autoClearSchedule.rawValue, forKey: "autoClearSchedule")
            resetAutoClearTimer()
        }
    }

    var displayRows: [ServiceRowViewModel] {
        sortedBySize ? rows.sorted { $0.rawBytes > $1.rawBytes } : rows
    }

    private var autoClearTimer: Timer?

    init(services: [any CleanableService]? = nil) {
        let raw = UserDefaults.standard.string(forKey: "autoClearSchedule") ?? AutoClearSchedule.never.rawValue
        autoClearSchedule = AutoClearSchedule(rawValue: raw) ?? .never
        rows = (services ?? MenuViewModel.defaultServices()).map { ServiceRowViewModel(service: $0) }
    }

    func refreshAll() async {
        await withTaskGroup(of: Void.self) { group in
            for row in rows {
                group.addTask { await row.refresh() }
            }
        }
        updateTotal()
        checkDiskSpace()
        checkXcodeRunning()
    }

    func clearAll() async {
        isClearing = true
        await withTaskGroup(of: Void.self) { group in
            for row in rows where row.isIncludedInClearAll {
                group.addTask { await row.clear() }
            }
        }
        updateTotal()
        isClearing = false
    }

    func updateTotal() {
        totalBytes = rows.reduce(Int64(0)) { $0 + $1.rawBytes }
        totalSize = ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }

    var launchAtLoginEnabled: Bool {
        LaunchAtLoginService.isEnabled
    }

    func toggleLaunchAtLogin() {
        do {
            try LaunchAtLoginService.setEnabled(!LaunchAtLoginService.isEnabled)
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
        }
    }

    func refreshSimulators() async {
        isLoadingSimulators = true
        simulatorError = nil
        do {
            simulatorDevices = try await SimulatorDeviceService().devices()
        } catch {
            simulatorError = error.localizedDescription
        }
        isLoadingSimulators = false
    }

    func deleteSimulator(_ device: SimulatorDevice) async {
        do {
            try await SimulatorDeviceService().delete(device)
            await refreshSimulators()
        } catch {
            simulatorError = error.localizedDescription
        }
    }

    func startAutoClearTimer() {
        resetAutoClearTimer()
    }

    private func resetAutoClearTimer() {
        autoClearTimer?.invalidate()
        autoClearTimer = nil
        guard let interval = autoClearSchedule.interval else { return }
        autoClearTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.clearAll()
            }
        }
    }

    private func checkDiskSpace() {
        let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
        let free = attrs?[.systemFreeSize] as? Int64 ?? Int64.max
        let threshold = Int64(diskWarningThresholdGB * 1_024 * 1_024 * 1_024)
        showLowDiskWarning = free < threshold
    }

    private func checkXcodeRunning() {
        isXcodeRunning = NSWorkspace.shared.runningApplications.contains {
            $0.bundleIdentifier == "com.apple.dt.Xcode"
        }
    }

    private static func defaultServices() -> [any CleanableService] {
        [
            DefaultDerivedDataService(),
            DefaultDeviceSupportService(),
            DefaultSimulatorCacheService(),
            DefaultBuildCacheService(),
            DefaultSPMCacheService(),
            DefaultXcodeCacheService(),
            DefaultArchivesService(),
            DefaultDeviceBackupService(),
            DefaultCrashLogsService()
        ]
    }
}
