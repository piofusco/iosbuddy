#if DEBUG
import Foundation

struct PreviewCleanableService: CleanableService {
    let name: String
    var size: Int64
    var clearError: Error?

    func totalSize() async -> Int64 { size }

    func clear() async throws {
        if let error = clearError { throw error }
    }
}

/// Returns a fixed history for every service. Appends are ignored.
struct PreviewSizeHistoryStore: SizeHistoryStore {
    var records: [SizeRecord]

    func records(for service: String) -> [SizeRecord] { records }

    func append(
        _ record: SizeRecord,
        for service: String
    ) {}

    /// Two weeks of a cache growing about 300 MB a day.
    static let growing = PreviewSizeHistoryStore(
        records: (0..<14).map { day in
            SizeRecord(
                bytes: Int64(day) * 300 * 1_024 * 1_024,
                date: Calendar.current.date(byAdding: .day, value: day - 13, to: .now) ?? .now
            )
        }
    )
}

struct PreviewSimulatorDeviceService: SimulatorDeviceService {
    var devices: [SimulatorDevice] = [
        SimulatorDevice(
            id: "1",
            name: "iPhone 17 Pro",
            runtime: "com.apple.CoreSimulator.SimRuntime.iOS-26-0",
            state: "Booted",
            dataPathSize: 3 * 1_024 * 1_024 * 1_024
        ),
        SimulatorDevice(
            id: "2",
            name: "iPhone 17",
            runtime: "com.apple.CoreSimulator.SimRuntime.iOS-26-0",
            state: "Shutdown",
            dataPathSize: 1_200 * 1_024 * 1_024
        ),
        SimulatorDevice(
            id: "3",
            name: "iPhone 16",
            runtime: "com.apple.CoreSimulator.SimRuntime.iOS-18-4",
            state: "Shutdown",
            dataPathSize: 800 * 1_024 * 1_024
        )
    ]

    func devices() async throws -> [SimulatorDevice] { devices }

    func delete(_ device: SimulatorDevice) async throws {}
}
#endif
