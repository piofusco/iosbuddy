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
        didSet { UserDefaults.standard.set(isIncludedInClearAll, forKey: "clearAll_\(name)") }
    }
    var derivedDataProjects: [DerivedDataProject]? = nil
    var isLoadingProjects: Bool = false
    private(set) var rawBytes: Int64 = 0

    private let service: any CleanableService

    init(service: any CleanableService) {
        self.id = service.name
        self.name = service.name
        self.service = service
        let key = "clearAll_\(service.name)"
        self.isIncludedInClearAll = UserDefaults.standard.object(forKey: key) == nil
            ? true
            : UserDefaults.standard.bool(forKey: key)
    }

    var history: [SizeRecord] {
        SizeHistoryStore.records(for: name)
    }

    var supportsProjectBreakdown: Bool {
        service is DefaultDerivedDataService
    }

    func refresh() async {
        let bytes = await service.totalSize()
        rawBytes = bytes
        formattedSize = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    func refreshProjects() async {
        guard let derivedService = service as? DefaultDerivedDataService else { return }
        isLoadingProjects = true
        derivedDataProjects = await derivedService.projects()
        isLoadingProjects = false
    }

    func clearProject(_ project: DerivedDataProject) async {
        guard let derivedService = service as? DefaultDerivedDataService else { return }
        error = nil
        do {
            try await derivedService.clearProject(project)
            await refresh()
            await refreshProjects()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func clear() async {
        let bytesBefore = rawBytes
        isClearing = true
        error = nil
        do {
            try await service.clear()
            lastClearedAt = .now
            await refresh()
            SizeHistoryStore.append(SizeRecord(bytes: rawBytes), for: name)
            if AppSettings.notificationsEnabled {
                NotificationService.notify(serviceName: name, bytesFreed: bytesBefore)
            }
        } catch {
            self.error = error.localizedDescription
        }
        isClearing = false
    }
}
