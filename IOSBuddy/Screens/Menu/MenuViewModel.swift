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
    var launchAtLoginError: String? = nil
    var autoClearSchedule: AutoClearSchedule {
        didSet {
            UserDefaults.standard.set(autoClearSchedule.rawValue, forKey: "autoClearSchedule")
            resetAutoClearTimer()
        }
    }

    private var autoClearTimer: Timer?
    private let lowDiskThresholdBytes: Int64 = 10 * 1_024 * 1_024 * 1_024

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
    }

    func clearAll() async {
        isClearing = true
        await withTaskGroup(of: Void.self) { group in
            for row in rows {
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
        showLowDiskWarning = free < lowDiskThresholdBytes
    }

    private static func defaultServices() -> [any CleanableService] {
        [
            DefaultDerivedDataService(),
            DefaultDeviceSupportService(),
            DefaultSimulatorCacheService(),
            DefaultBuildCacheService(),
            DefaultSPMCacheService(),
            DefaultXcodeCacheService()
        ]
    }
}
