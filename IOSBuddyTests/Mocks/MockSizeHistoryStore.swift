import Foundation
@testable import IOSBuddy

@MainActor
final class MockSizeHistoryStore: SizeHistoryStore {
    private(set) var appendInvocations = 0
    private(set) var recordsByService: [String: [SizeRecord]] = [:]

    func records(for service: String) -> [SizeRecord] {
        recordsByService[service] ?? []
    }

    func append(
        _ record: SizeRecord,
        for service: String
    ) {
        appendInvocations += 1
        recordsByService[service, default: []].append(record)
    }
}
