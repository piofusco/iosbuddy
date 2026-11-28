import AppKit
import Foundation

protocol DiskSpaceProvider: Sendable {
    func freeBytes() -> Int64
}

struct DefaultDiskSpaceProvider: DiskSpaceProvider {
    private let path: String

    init(path: String = NSHomeDirectory()) {
        self.path = path
    }

    func freeBytes() -> Int64 {
        let attributes = try? FileManager.default.attributesOfFileSystem(forPath: path)
        return attributes?[.systemFreeSize] as? Int64 ?? Int64.max
    }
}

@MainActor
protocol RunningAppsProvider {
    func isRunning(bundleIdentifier: String) -> Bool
}

@MainActor
struct WorkspaceRunningAppsProvider: RunningAppsProvider {
    func isRunning(bundleIdentifier: String) -> Bool {
        NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == bundleIdentifier }
    }
}
