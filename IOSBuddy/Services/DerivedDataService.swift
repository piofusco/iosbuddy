import Foundation

protocol DerivedDataService: Sendable {
    func formattedSize() async -> String
    func clear() async throws
}

struct DefaultDerivedDataService: DerivedDataService {
    private let derivedDataURL: URL

    init(url: URL = FileManager.default
        .homeDirectoryForCurrentUser
        .appending(path: "Library/Developer/Xcode/DerivedData")
    ) {
        self.derivedDataURL = url
    }

    func formattedSize() async -> String {
        let bytes = calculateSize(at: derivedDataURL)
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    func clear() async throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: derivedDataURL.path) {
            try fm.removeItem(at: derivedDataURL)
        }
        try fm.createDirectory(at: derivedDataURL, withIntermediateDirectories: true)
    }

    private func calculateSize(at url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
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
}
