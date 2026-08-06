import Testing
import Foundation
@testable import IOSBuddy

struct DeviceSupportServiceTests {
    private func makeXcodeDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func makeVersionDir(in platformDir: URL, version: String) throws -> URL {
        let url = platformDir.appending(path: version)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try "data".write(to: url.appending(path: "file.bin"), atomically: true, encoding: .utf8)
        return url
    }

    @Test func `totalSize - returns zero when no old versions exist`() async throws {
        let xcodeDir = try makeXcodeDir()
        let service = DefaultDeviceSupportService(url: xcodeDir)
        let size = await service.totalSize()
        #expect(size == 0)
    }

    @Test func `totalSize - includes size of old versions only`() async throws {
        let xcodeDir = try makeXcodeDir()
        let platformDir = xcodeDir.appending(path: "iOS DeviceSupport")
        try FileManager.default.createDirectory(at: platformDir, withIntermediateDirectories: true)
        _ = try makeVersionDir(in: platformDir, version: "16.0")
        _ = try makeVersionDir(in: platformDir, version: "17.0")
        let service = DefaultDeviceSupportService(url: xcodeDir)
        let size = await service.totalSize()
        #expect(size > 0)
    }

    @Test func `clear - removes old versions and keeps newest`() async throws {
        let xcodeDir = try makeXcodeDir()
        let platformDir = xcodeDir.appending(path: "iOS DeviceSupport")
        try FileManager.default.createDirectory(at: platformDir, withIntermediateDirectories: true)
        _ = try makeVersionDir(in: platformDir, version: "16.0")
        _ = try makeVersionDir(in: platformDir, version: "17.0")
        let service = DefaultDeviceSupportService(url: xcodeDir)
        try await service.clear()
        let remaining = try FileManager.default.contentsOfDirectory(atPath: platformDir.path)
        #expect(remaining == ["17.0"])
    }

    @Test func `clear - single version is kept`() async throws {
        let xcodeDir = try makeXcodeDir()
        let platformDir = xcodeDir.appending(path: "iOS DeviceSupport")
        try FileManager.default.createDirectory(at: platformDir, withIntermediateDirectories: true)
        _ = try makeVersionDir(in: platformDir, version: "17.0")
        let service = DefaultDeviceSupportService(url: xcodeDir)
        try await service.clear()
        let remaining = try FileManager.default.contentsOfDirectory(atPath: platformDir.path)
        #expect(remaining == ["17.0"])
    }
}
