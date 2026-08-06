#if DEBUG
import Foundation

struct PreviewCleanableService: CleanableService {
    let name: String
    var size: Int64
    var clearError: Error?

    func totalSize() async -> Int64 { size }

    func clear() async throws {
        if let error = clearError { throw error }
    }
}
#endif
