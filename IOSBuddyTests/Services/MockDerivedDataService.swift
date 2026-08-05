import Foundation
@testable import IOSBuddy

@MainActor final class MockDerivedDataService: DerivedDataService {
    var formattedSizeInvocations = 0
    var clearInvocations = 0
    var nextFormattedSize = "0 bytes"
    var nextClearError: Error? = nil

    nonisolated func formattedSize() async -> String {
        await MainActor.run {
            formattedSizeInvocations += 1
            return nextFormattedSize
        }
    }

    nonisolated func clear() async throws {
        try await MainActor.run {
            clearInvocations += 1
            if let error = nextClearError { throw error }
        }
    }
}
