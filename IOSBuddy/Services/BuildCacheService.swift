import Foundation

struct DefaultBuildCacheService: CleanableService {
    let name = "Build Caches"

    private let cacheURLs: [URL]

    init(urls: [URL] = Self.defaultURLs()) {
        self.cacheURLs = urls
    }

    func totalSize() async -> Int64 {
        cacheURLs.reduce(Int64(0)) { $0 + FileManager.default.directorySize(at: $1) }
    }

    func clear() async throws {
        for url in cacheURLs {
            try FileManager.default.removeAndRecreate(at: url)
        }
    }

    private static func defaultURLs() -> [URL] {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        else { return [] }
        return [
            caches.appending(path: "com.apple.dt.Xcode"),
            caches.appending(path: "org.swift.swiftpm")
        ]
    }
}
