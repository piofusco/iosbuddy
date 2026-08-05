import Foundation

struct DefaultSimulatorCacheService: CleanableService {
    let name = "Simulator Cache"

    private let cacheURL: URL

    init(url: URL = FileManager.default
        .homeDirectoryForCurrentUser
        .appending(path: "Library/Developer/CoreSimulator/Caches")
    ) {
        self.cacheURL = url
    }

    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: cacheURL)
    }

    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: cacheURL)
    }
}
