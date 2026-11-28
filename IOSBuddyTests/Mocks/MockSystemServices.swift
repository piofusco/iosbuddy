import Foundation
@testable import IOSBuddy

@MainActor
final class MockLaunchAtLoginService: LaunchAtLoginService {
    var isEnabled = false
    var nextSetEnabledError: Error? = nil
    private(set) var setEnabledInvocations = 0

    func setEnabled(_ enabled: Bool) throws {
        setEnabledInvocations += 1
        if let error = nextSetEnabledError { throw error }
        isEnabled = enabled
    }
}

@MainActor
final class MockSimulatorDeviceService: SimulatorDeviceService {
    var nextDevices: [SimulatorDevice] = []
    var nextError: Error? = nil
    private(set) var devicesInvocations = 0
    private(set) var deleteInvocations = 0

    nonisolated func devices() async throws -> [SimulatorDevice] {
        try await MainActor.run {
            devicesInvocations += 1
            if let error = nextError { throw error }
            return nextDevices
        }
    }

    nonisolated func delete(_ device: SimulatorDevice) async throws {
        try await MainActor.run {
            deleteInvocations += 1
            if let error = nextError { throw error }
        }
    }
}

struct MockDiskSpaceProvider: DiskSpaceProvider {
    var nextFreeBytes: Int64 = .max

    func freeBytes() -> Int64 {
        nextFreeBytes
    }
}

@MainActor
final class MockRunningAppsProvider: RunningAppsProvider {
    var runningBundleIdentifiers: Set<String> = []

    func isRunning(bundleIdentifier: String) -> Bool {
        runningBundleIdentifiers.contains(bundleIdentifier)
    }
}
