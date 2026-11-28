import Foundation

protocol CleanableService: Sendable {
    var name: String { get }
    func totalSize() async -> Int64
    func clear() async throws
}
