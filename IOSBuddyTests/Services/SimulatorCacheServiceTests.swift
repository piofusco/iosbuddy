import Testing
import Foundation
@testable import IOSBuddy

struct SimulatorCacheServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `totalSize - empty cache returns zero`() async throws {
        let service = DefaultSimulatorCacheService(url: try makeTemp())
        let size = await service.totalSize()
        #expect(size == 0)
    }

    @Test func `totalSize - non-empty cache returns positive value`() async throws {
        let url = try makeTemp()
        try "cached data".write(to: url.appending(path: "cache.bin"), atomically: true, encoding: .utf8)
        let service = DefaultSimulatorCacheService(url: url)
        let size = await service.totalSize()
        #expect(size > 0)
    }

    @Test func `clear - empties and recreates cache directory`() async throws {
        let url = try makeTemp()
        try "cached data".write(to: url.appending(path: "cache.bin"), atomically: true, encoding: .utf8)
        let service = DefaultSimulatorCacheService(url: url)
        try await service.clear()
        let contents = try FileManager.default.contentsOfDirectory(atPath: url.path)
        #expect(contents.isEmpty)
        var isDir: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue)
    }
}
