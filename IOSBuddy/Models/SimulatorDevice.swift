import Foundation

struct SimulatorDevice: Identifiable, Sendable {
    let id: String
    let name: String
    let runtime: String
    let state: String
    let dataPathSize: Int64

    var isBooted: Bool { state == "Booted" }

    var runtimeDisplayName: String {
        runtime
            .replacingOccurrences(of: "com.apple.CoreSimulator.SimRuntime.", with: "")
            .replacingOccurrences(of: "-", with: " ")
    }
}
