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
    private(set) var rawBytes: Int64 = 0

    private let service: any CleanableService

    init(service: any CleanableService) {
        self.id = service.name
        self.name = service.name
        self.service = service
    }

    var history: [SizeRecord] {
        SizeHistoryStore.records(for: name)
    }

    func refresh() async {
        let bytes = await service.totalSize()
        rawBytes = bytes
        formattedSize = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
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
            NotificationService.notify(serviceName: name, bytesFreed: bytesBefore)
        } catch {
            self.error = error.localizedDescription
        }
        isClearing = false
    }
}
