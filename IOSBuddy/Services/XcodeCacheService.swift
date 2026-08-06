import Foundation

struct DefaultXcodeCacheService: CleanableService {
    let name = "Xcode Caches"

    private let cacheURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Caches/com.apple.dt.Xcode")) {
        self.cacheURL = url
    }

    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: cacheURL)
    }

    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: cacheURL)
    }
}
