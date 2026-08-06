import Foundation

struct SimulatorDeviceService {
    func devices() async throws -> [SimulatorDevice] {
        let output = try await runSimctl(["list", "devices", "--json"])
        return try parseDevices(from: output)
    }

    func delete(_ device: SimulatorDevice) async throws {
        guard !device.isBooted else { throw SimulatorError.deviceBooted }
        try await runSimctl(["delete", device.id])
    }

    @discardableResult
    private func runSimctl(_ arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
            process.arguments = ["simctl"] + arguments
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe()

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
                return
            }

            process.terminationHandler = { proc in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                if proc.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    continuation.resume(throwing: SimulatorError.commandFailed(proc.terminationStatus))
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
                .map { SimulatorDevice(id: $0.udid, name: $0.name, runtime: runtime, state: $0.state, dataPathSize: $0.dataPathSize ?? 0) }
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
