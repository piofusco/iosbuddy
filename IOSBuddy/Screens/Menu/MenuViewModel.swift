import Foundation
import Observation

@Observable @MainActor final class MenuViewModel {
    var derivedDataSize: String = "Calculating..."
    var isClearing: Bool = false
    var lastClearedAt: Date? = nil
    var error: String? = nil

    private let service: any DerivedDataService

    init(service: any DerivedDataService = DefaultDerivedDataService()) {
        self.service = service
    }

    func refresh() async {
        derivedDataSize = await service.formattedSize()
    }

    func clear() async {
        isClearing = true
        error = nil
        do {
            try await service.clear()
            lastClearedAt = .now
            await refresh()
        } catch {
            self.error = error.localizedDescription
        }
        isClearing = false
    }
}
