import Foundation

struct DefaultDeviceBackupService: CleanableService {
    let name = "Device Backups"

    private let backupsURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Application Support/MobileSync/Backup")) {
        self.backupsURL = url
    }

    @concurrent
    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: backupsURL)
    }

    @concurrent
    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: backupsURL)
    }
}
