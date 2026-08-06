import Foundation

struct DefaultCrashLogsService: CleanableService {
    let name = "Crash Logs"

    private let logsURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Logs/DiagnosticReports")) {
        self.logsURL = url
    }

    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: logsURL)
    }

    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: logsURL)
    }
}
