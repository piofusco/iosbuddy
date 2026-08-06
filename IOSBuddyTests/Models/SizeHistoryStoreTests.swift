import Testing
import Foundation
@testable import IOSBuddy

struct SizeHistoryStoreTests {
    private func uniqueService() -> String {
        UUID().uuidString
    }

    @Test func `records - returns empty for unknown service`() {
        let records = SizeHistoryStore.records(for: uniqueService())
        #expect(records.isEmpty)
    }

    @Test func `append - stores and retrieves record`() {
        let service = uniqueService()
        let record = SizeRecord(bytes: 1_000_000)
        SizeHistoryStore.append(record, for: service)
        let records = SizeHistoryStore.records(for: service)
        #expect(records.count == 1)
        #expect(records[0].bytes == 1_000_000)
    }

    @Test func `append - preserves insertion order`() {
        let service = uniqueService()
        SizeHistoryStore.append(SizeRecord(bytes: 100), for: service)
        SizeHistoryStore.append(SizeRecord(bytes: 200), for: service)
        SizeHistoryStore.append(SizeRecord(bytes: 300), for: service)
        let records = SizeHistoryStore.records(for: service)
        #expect(records.map(\.bytes) == [100, 200, 300])
    }

    @Test func `append - trims to 30 records`() {
        let service = uniqueService()
        for i in 0..<35 {
            SizeHistoryStore.append(SizeRecord(bytes: Int64(i)), for: service)
        }
        let records = SizeHistoryStore.records(for: service)
        #expect(records.count == 30)
        #expect(records.first?.bytes == 5)
        #expect(records.last?.bytes == 34)
    }
}
