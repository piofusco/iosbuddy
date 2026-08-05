import Foundation
import Observation

@Observable
@MainActor
final class MenuViewModel {
    let rows: [ServiceRowViewModel]
    var totalSize: String = "Calculating..."

    init(services: [any CleanableService]? = nil) {
        rows = (services ?? MenuViewModel.defaultServices()).map { ServiceRowViewModel(service: $0) }
    }

    func refreshAll() async {
        await withTaskGroup(of: Void.self) { group in
            for row in rows {
                group.addTask { await row.refresh() }
            }
        }
        updateTotal()
    }

    func updateTotal() {
        let bytes = rows.reduce(Int64(0)) { $0 + $1.rawBytes }
        totalSize = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private static func defaultServices() -> [any CleanableService] {
        [
            DefaultDerivedDataService(),
            DefaultDeviceSupportService(),
            DefaultSimulatorCacheService(),
            DefaultBuildCacheService()
        ]
    }
}
