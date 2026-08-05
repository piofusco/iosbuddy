import Testing
import Foundation
@testable import IOSBuddy

struct DerivedDataServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `formattedSize - empty directory returns zero size string`() async throws {
        let url = try makeTemp()
        let service = DefaultDerivedDataService(url: url)
        let size = await service.formattedSize()
        #expect(size.contains("Zero") || size.contains("0"))
    }

    @Test func `formattedSize - non-empty directory returns non-zero size`() async throws {
        let url = try makeTemp()
        try "hello world".write(to: url.appending(path: "test.txt"), atomically: true, encoding: .utf8)
        let service = DefaultDerivedDataService(url: url)
        let size = await service.formattedSize()
        #expect(!size.contains("Zero KB"))
    }

    @Test func `clear - removes all files and recreates directory`() async throws {
        let url = try makeTemp()
        try "data".write(to: url.appending(path: "build.o"), atomically: true, encoding: .utf8)
        let service = DefaultDerivedDataService(url: url)
        try await service.clear()
        let contents = try FileManager.default.contentsOfDirectory(atPath: url.path)
        #expect(contents.isEmpty)
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        #expect(exists && isDir.boolValue)
    }

    @Test func `clear - nonexistent directory creates it`() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let service = DefaultDerivedDataService(url: url)
        try await service.clear()
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        #expect(exists && isDir.boolValue)
    }
}
