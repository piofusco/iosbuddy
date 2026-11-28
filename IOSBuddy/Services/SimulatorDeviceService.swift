import Foundation

protocol SimulatorDeviceService: Sendable {
    func devices() async throws -> [SimulatorDevice]
    func delete(_ device: SimulatorDevice) async throws
}

struct SimctlSimulatorDeviceService: SimulatorDeviceService {
    func devices() async throws -> [SimulatorDevice] {
        let output = try await runSimctl(["list", "devices", "--json"])
        return try parseDevices(from: output)
    }

    func delete(_ device: SimulatorDevice) async throws {
        guard !device.isBooted else { throw SimulatorError.deviceBooted }
        try await runSimctl(["delete", device.id])
    }

    /// Runs on a background queue and reads stdout while the process runs. Reading only after exit
    /// deadlocks once the output fills the pipe buffer (~64 KB), which `simctl list` can exceed.
    @discardableResult
    private func runSimctl(_ arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(filePath: "/usr/bin/xcrun")
                process.arguments = ["simctl"] + arguments
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = FileHandle.nullDevice

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                if process.terminationStatus == 0 {
                    continuation.resume(returning: String(decoding: data, as: UTF8.self))
                } else {
                    continuation.resume(throwing: SimulatorError.commandFailed(process.terminationStatus))
                }
            }
        }
    }

    private func parseDevices(from json: String) throws -> [SimulatorDevice] {
        guard let data = json.data(using: .utf8) else { return [] }

        struct Response: Decodable {
            let devices: [String: [DeviceJSON]]
        }
        struct DeviceJSON: Decodable {
            let udid: String
            let name: String
            let state: String
            let isAvailable: Bool
            let dataPathSize: Int64?
        }

        let response = try JSONDecoder().decode(Response.self, from: data)
        return response.devices.flatMap { runtime, devices in
            devices
                .filter { $0.isAvailable }
                .map {
                    SimulatorDevice(
                        id: $0.udid,
                        name: $0.name,
                        runtime: runtime,
                        state: $0.state,
                        dataPathSize: $0.dataPathSize ?? 0
                    )
                }
        }
        .sorted { $0.runtimeDisplayName > $1.runtimeDisplayName }
    }
}

enum SimulatorError: Error, LocalizedError {
    case commandFailed(Int32)
    case deviceBooted

    var errorDescription: String? {
        switch self {
        case .commandFailed(let code): "simctl exited with code \(code)"
        case .deviceBooted: "Cannot delete a booted simulator"
        }
    }
}
