import Foundation
@testable import IOSBuddy

@MainActor final class MockDerivedDataService: DerivedDataService {
    let name = "Derived Data"
    var totalSizeInvocations = 0
    var clearInvocations = 0
    var clearProjectInvocations = 0
    var nextTotalSize: Int64 = 0
    var nextClearError: Error? = nil
    var nextProjects: [DerivedDataProject] = []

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

    nonisolated func projects() async -> [DerivedDataProject] {
        await MainActor.run { nextProjects }
    }

    nonisolated func clearProject(_ project: DerivedDataProject) async throws {
        await MainActor.run { clearProjectInvocations += 1 }
    }
}
