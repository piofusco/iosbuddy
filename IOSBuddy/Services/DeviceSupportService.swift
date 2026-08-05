import Foundation

struct DefaultDeviceSupportService: CleanableService {
    let name = "Device Support"

    private static let platforms = [
        "iOS DeviceSupport",
        "watchOS DeviceSupport",
        "tvOS DeviceSupport",
        "visionOS DeviceSupport",
        "macOS DeviceSupport"
    ]

    private let xcodeURL: URL

    init(url: URL = FileManager.default
        .homeDirectoryForCurrentUser
        .appending(path: "Library/Developer/Xcode")
    ) {
        self.xcodeURL = url
    }

    func totalSize() async -> Int64 {
        oldVersionURLs().reduce(Int64(0)) { $0 + FileManager.default.directorySize(at: $1) }
    }

    func clear() async throws {
        for url in oldVersionURLs() {
            try FileManager.default.removeItem(at: url)
        }
    }

    private func oldVersionURLs() -> [URL] {
        let fm = FileManager.default
        var result: [URL] = []

        for platform in Self.platforms {
            let platformURL = xcodeURL.appending(path: platform)
            guard let versions = try? fm.contentsOfDirectory(
                at: platformURL,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            let dirs = versions
                .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }

            if dirs.count > 1 {
                result.append(contentsOf: dirs.dropLast())
            }
        }

        return result
    }
}
