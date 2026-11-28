import Foundation

struct DefaultSimulatorCacheService: CleanableService {
    let name = "Simulator Cache"

    private let cacheURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Developer/CoreSimulator/Caches")) {
        self.cacheURL = url
    }

    @concurrent
    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: cacheURL)
    }

    @concurrent
    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: cacheURL)
    }
}
