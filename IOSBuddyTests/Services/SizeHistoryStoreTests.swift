import Testing
import Foundation
@testable import IOSBuddy

@MainActor
struct SizeHistoryStoreTests {
    private let service = "Derived Data"
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func makeSubject() -> DefaultSizeHistoryStore {
        DefaultSizeHistoryStore(
            defaults: UserDefaults(suiteName: UUID().uuidString)!,
            calendar: calendar
        )
    }

    private func date(
        day: Int,
        hour: Int = 9
    ) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: day, hour: hour))!
    }

    @Test func `records - returns empty for unknown service`() {
        let store = makeSubject()
        #expect(store.records(for: service).isEmpty)
    }

    @Test func `append - stores and retrieves record`() {
        let store = makeSubject()
        store.append(SizeRecord(bytes: 1_000_000, date: date(day: 1)), for: service)
        #expect(store.records(for: service).map(\.bytes) == [1_000_000])
    }

    @Test func `append - preserves insertion order across days`() {
        let store = makeSubject()
        store.append(SizeRecord(bytes: 100, date: date(day: 1)), for: service)
        store.append(SizeRecord(bytes: 200, date: date(day: 2)), for: service)
        store.append(SizeRecord(bytes: 300, date: date(day: 3)), for: service)
        #expect(store.records(for: service).map(\.bytes) == [100, 200, 300])
    }

    @Test func `append - trims to 30 records`() {
        let store = makeSubject()
        for day in 1...35 {
            store.append(SizeRecord(bytes: Int64(day), date: date(day: day)), for: service)
        }
        let records = store.records(for: service)
        #expect(records.count == 30)
        #expect(records.first?.bytes == 6)
        #expect(records.last?.bytes == 35)
    }

    @Test func `append - same day replaces that day's record with the latest`() {
        let store = makeSubject()
        store.append(SizeRecord(bytes: 100, date: date(day: 1, hour: 9)), for: service)
        store.append(SizeRecord(bytes: 250, date: date(day: 1, hour: 17)), for: service)
        #expect(store.records(for: service).map(\.bytes) == [250])
    }

    @Test func `append - services are stored separately`() {
        let store = makeSubject()
        store.append(SizeRecord(bytes: 100, date: date(day: 1)), for: "A")
        store.append(SizeRecord(bytes: 200, date: date(day: 1)), for: "B")
        #expect(store.records(for: "A").map(\.bytes) == [100])
        #expect(store.records(for: "B").map(\.bytes) == [200])
    }
}
