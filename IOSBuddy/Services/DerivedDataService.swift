import Foundation

struct DerivedDataProject: Identifiable, Sendable {
    let id: UUID
    let name: String
    let url: URL
    let size: Int64
}

protocol DerivedDataService: CleanableService {
    func projects() async -> [DerivedDataProject]
    func clearProject(_ project: DerivedDataProject) async throws
}

struct DefaultDerivedDataService: DerivedDataService {
    let name = "Derived Data"

    private let derivedDataURL: URL

    init(url: URL = FileManager.default
        .homeDirectoryForCurrentUser
        .appending(path: "Library/Developer/Xcode/DerivedData")
    ) {
        self.derivedDataURL = url
    }

    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: derivedDataURL)
    }

    func projects() async -> [DerivedDataProject] {
        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(
            at: derivedDataURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        return contents
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .map { url in
                DerivedDataProject(
                    id: UUID(),
                    name: url.lastPathComponent,
                    url: url,
                    size: fm.directorySize(at: url)
                )
            }
            .sorted { $0.size > $1.size }
    }

    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: derivedDataURL)
    }

    func clearProject(_ project: DerivedDataProject) async throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: project.url.path) {
            try fm.removeItem(at: project.url)
        }
    }
}
