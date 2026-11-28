import Testing
import Foundation
@testable import IOSBuddy

struct DerivedDataServiceTests {
    private func makeTemp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `totalSize - empty directory returns zero`() async throws {
        let service = DefaultDerivedDataService(url: try makeTemp())
        let size = await service.totalSize()
        #expect(size == 0)
    }

    @Test func `totalSize - non-empty directory returns positive value`() async throws {
        let url = try makeTemp()
        try "hello world".write(to: url.appending(path: "test.txt"), atomically: true, encoding: .utf8)
        let service = DefaultDerivedDataService(url: url)
        let size = await service.totalSize()
        #expect(size > 0)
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

    @Test func `projects - lists subdirectories sorted by size descending`() async throws {
        let url = try makeTemp()
        let small = url.appending(path: "SmallProject-abc")
        let large = url.appending(path: "LargeProject-xyz")
        try FileManager.default.createDirectory(at: small, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: large, withIntermediateDirectories: true)
        try "a".write(to: small.appending(path: "f"), atomically: true, encoding: .utf8)
        try String(repeating: "x", count: 1000).write(to: large.appending(path: "f"), atomically: true, encoding: .utf8)
        let service = DefaultDerivedDataService(url: url)
        let projects = await service.projects()
        #expect(projects.map(\.name) == ["LargeProject-xyz", "SmallProject-abc"])
    }

    @Test func `projects - ids are stable across scans`() async throws {
        let url = try makeTemp()
        try FileManager.default.createDirectory(at: url.appending(path: "App-abc"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: url.appending(path: "Kit-xyz"), withIntermediateDirectories: true)
        let service = DefaultDerivedDataService(url: url)
        let first = await service.projects()
        let second = await service.projects()
        #expect(first.count == 2)
        #expect(first.map(\.id) == second.map(\.id))
    }

    @Test func `clearProject - removes only the specified project directory`() async throws {
        let url = try makeTemp()
        let proj = url.appending(path: "MyProject-abc")
        let other = url.appending(path: "OtherProject-xyz")
        try FileManager.default.createDirectory(at: proj, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        let project = DerivedDataProject(
            name: "MyProject-abc",
            url: proj,
            size: 0
        )
        let service = DefaultDerivedDataService(url: url)
        try await service.clearProject(project)
        #expect(!FileManager.default.fileExists(atPath: proj.path))
        #expect(FileManager.default.fileExists(atPath: other.path))
    }
}
