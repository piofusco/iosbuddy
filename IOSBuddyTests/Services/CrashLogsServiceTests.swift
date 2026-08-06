import Testing
import Foundation
@testable import IOSBuddy

struct CrashLogsServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `totalSize - empty directory returns zero`() async throws {
        let service = DefaultCrashLogsService(url: try makeTemp())
        #expect(await service.totalSize() == 0)
    }

    @Test func `totalSize - non-empty directory returns positive value`() async throws {
        let url = try makeTemp()
        try "crash".write(to: url.appending(path: "MyApp-2024-01-01.ips"), atomically: true, encoding: .utf8)
        let service = DefaultCrashLogsService(url: url)
        #expect(await service.totalSize() > 0)
    }

    @Test func `clear - removes all files and recreates directory`() async throws {
        let url = try makeTemp()
        try "data".write(to: url.appending(path: "file"), atomically: true, encoding: .utf8)
        let service = DefaultCrashLogsService(url: url)
        try await service.clear()
        #expect(try FileManager.default.contentsOfDirectory(atPath: url.path).isEmpty)
        var isDir: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue)
    }

    @Test func `clear - nonexistent directory creates it`() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let service = DefaultCrashLogsService(url: url)
        try await service.clear()
        var isDir: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue)
    }
}
