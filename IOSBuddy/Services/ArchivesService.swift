import Foundation

struct DefaultArchivesService: CleanableService {
    let name = "Archives"

    private let archivesURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Developer/Xcode/Archives")) {
        self.archivesURL = url
    }

    @concurrent
    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: archivesURL)
    }

    @concurrent
    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: archivesURL)
    }
}
