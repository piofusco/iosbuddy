import Foundation

struct DefaultSPMCacheService: CleanableService {
    let name = "SPM Cache"

    private let cacheURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Caches/org.swift.swiftpm")) {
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
