import Testing
import Foundation
@testable import IOSBuddy

struct BuildCacheServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `totalSize - sums size across all cache directories`() async throws {
        let url1 = try makeTemp()
        let url2 = try makeTemp()
        try "data1".write(to: url1.appending(path: "a"), atomically: true, encoding: .utf8)
        try "data2".write(to: url2.appending(path: "b"), atomically: true, encoding: .utf8)
        let service = DefaultBuildCacheService(urls: [url1, url2])
        let size = await service.totalSize()
        #expect(size > 0)
    }

    @Test func `totalSize - missing directory counts as zero`() async throws {
        let missing = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let service = DefaultBuildCacheService(urls: [missing])
        let size = await service.totalSize()
        #expect(size == 0)
    }

    @Test func `clear - empties all cache directories`() async throws {
        let url1 = try makeTemp()
        let url2 = try makeTemp()
        try "data".write(to: url1.appending(path: "file"), atomically: true, encoding: .utf8)
        let service = DefaultBuildCacheService(urls: [url1, url2])
        try await service.clear()
        #expect(try FileManager.default.contentsOfDirectory(atPath: url1.path).isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: url2.path).isEmpty)
    }
}
