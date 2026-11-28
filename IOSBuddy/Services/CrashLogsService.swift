import Foundation

struct DefaultCrashLogsService: CleanableService {
    let name = "Crash Logs"

    private let logsURL: URL

    init(url: URL = URL.homeDirectory.appending(path: "Library/Logs/DiagnosticReports")) {
        self.logsURL = url
    }

    @concurrent
    func totalSize() async -> Int64 {
        FileManager.default.directorySize(at: logsURL)
    }

    @concurrent
    func clear() async throws {
        try FileManager.default.removeAndRecreate(at: logsURL)
    }
}
