import Foundation

protocol CleanableService: Sendable {
    var name: String { get }
    func totalSize() async -> Int64
    func clear() async throws
}

extension CleanableService {
    func formattedSize() async -> String {
        ByteCountFormatter.string(fromByteCount: await totalSize(), countStyle: .file)
    }
}

extension FileManager {
    func directorySize(at url: URL) -> Int64 {
        guard let enumerator = enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }

        return enumerator.reduce(into: Int64(0)) { total, item in
            guard let fileURL = item as? URL,
                  let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
            else { return }
            total += Int64(size)
        }
    }

    func removeAndRecreate(at url: URL) throws {
        if fileExists(atPath: url.path) {
            try removeItem(at: url)
        }
        try createDirectory(at: url, withIntermediateDirectories: true)
    }
}
