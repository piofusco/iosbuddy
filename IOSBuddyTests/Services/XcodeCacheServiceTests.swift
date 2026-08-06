import Testing
import Foundation
@testable import IOSBuddy

struct XcodeCacheServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `totalSize - empty directory returns zero`() async throws {
        let service = DefaultXcodeCacheService(url: try makeTemp())
        let size = await service.totalSize()
        #expect(size == 0)
    }

    @Test func `totalSize - non-empty directory returns positive value`() async throws {
        let url = try makeTemp()
        try "xcode cache".write(to: url.appending(path: "data"), atomically: true, encoding: .utf8)
        let service = DefaultXcodeCacheService(url: url)
        let size = await service.totalSize()
        #expect(size > 0)
    }

    @Test func `clear - removes all files and recreates directory`() async throws {
        let url = try makeTemp()
        try "data".write(to: url.appending(path: "file"), atomically: true, encoding: .utf8)
        let service = DefaultXcodeCacheService(url: url)
        try await service.clear()
        let contents = try FileManager.default.contentsOfDirectory(atPath: url.path)
        #expect(contents.isEmpty)
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        #expect(exists && isDir.boolValue)
    }

    @Test func `clear - nonexistent directory creates it`() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let service = DefaultXcodeCacheService(url: url)
        try await service.clear()
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        #expect(exists && isDir.boolValue)
    }
}
