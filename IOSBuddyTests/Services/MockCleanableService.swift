import Foundation
@testable import IOSBuddy

@MainActor final class MockCleanableService: CleanableService {
    let name: String
    var totalSizeInvocations = 0
    var clearInvocations = 0
    var nextTotalSize: Int64 = 0
    var nextClearError: Error? = nil

    init(name: String = "Mock", totalSize: Int64 = 0) {
        self.name = name
        self.nextTotalSize = totalSize
    }

    nonisolated func totalSize() async -> Int64 {
        await MainActor.run {
            totalSizeInvocations += 1
            return nextTotalSize
        }
    }

    nonisolated func clear() async throws {
        try await MainActor.run {
            clearInvocations += 1
            if let error = nextClearError { throw error }
        }
    }
}
