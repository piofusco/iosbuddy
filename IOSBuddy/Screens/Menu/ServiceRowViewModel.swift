import Foundation
import Observation

@Observable
@MainActor
final class ServiceRowViewModel: Identifiable {
    let id: String
    let name: String
    var formattedSize: String = "Calculating..."
    var isClearing: Bool = false
    var lastClearedAt: Date? = nil
    var error: String? = nil
    var isIncludedInClearAll: Bool {
        didSet { settings.setIncludedInClearAll(isIncludedInClearAll, for: name) }
    }
    var derivedDataProjects: [DerivedDataProject]? = nil
    var isLoadingProjects: Bool = false
    private(set) var clearingProjectIDs: Set<DerivedDataProject.ID> = []
    private(set) var rawBytes: Int64 = 0

    private let service: any CleanableService
    private let settings: any SettingsStore
    private let historyStore: any SizeHistoryStore
    private let notifications: any NotificationService
    private let taskLauncher: any TaskLauncher

    init(
        service: any CleanableService,
        settings: any SettingsStore = DefaultSettingsStore(),
        historyStore: any SizeHistoryStore = DefaultSizeHistoryStore(),
        notifications: any NotificationService = DefaultNotificationService(),
        taskLauncher: any TaskLauncher = DefaultTaskLauncher()
    ) {
        self.id = service.name
        self.name = service.name
        self.service = service
        self.settings = settings
        self.historyStore = historyStore
        self.notifications = notifications
        self.taskLauncher = taskLauncher
        self.isIncludedInClearAll = settings.isIncludedInClearAll(service.name)
    }

    var history: [SizeRecord] {
        historyStore.records(for: name)
    }

    var supportsProjectBreakdown: Bool {
        service is any DerivedDataService
    }

    func clearTapped() {
        guard !isClearing else { return }
        isClearing = true
        taskLauncher.launch { [weak self] in
            await self?.clear()
        }
    }

    func clearProjectTapped(_ project: DerivedDataProject) {
        guard !clearingProjectIDs.contains(project.id) else { return }
        clearingProjectIDs.insert(project.id)
        taskLauncher.launch { [weak self] in
            await self?.clearProject(project)
            self?.clearingProjectIDs.remove(project.id)
        }
    }

    /// Measures the service and records the size in history (one sample per day).
    func refresh() async {
        let bytes = await service.totalSize()
        rawBytes = bytes
        formattedSize = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
        historyStore.append(SizeRecord(bytes: bytes), for: name)
    }

    func refreshProjects() async {
        guard let derivedService = service as? any DerivedDataService else { return }
        isLoadingProjects = true
        derivedDataProjects = await derivedService.projects()
        isLoadingProjects = false
    }

    func clearProject(_ project: DerivedDataProject) async {
        guard let derivedService = service as? any DerivedDataService else { return }
        error = nil
        do {
            try await derivedService.clearProject(project)
            await refresh()
            await refreshProjects()
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Returns the bytes freed, or 0 if clearing failed. Pass `notifies: false` when the caller
    /// sends its own summary (Clear All).
    @discardableResult
    func clear(notifies: Bool = true) async -> Int64 {
        let bytesBefore = rawBytes
        isClearing = true
        error = nil
        defer { isClearing = false }
        do {
            try await service.clear()
        } catch {
            self.error = error.localizedDescription
            return 0
        }
        lastClearedAt = .now
        await refresh()
        let bytesFreed = max(0, bytesBefore - rawBytes)
        if notifies && settings.notificationsEnabled {
            notifications.notifyCleared(serviceName: name, bytesFreed: bytesFreed)
        }
        return bytesFreed
    }
}
