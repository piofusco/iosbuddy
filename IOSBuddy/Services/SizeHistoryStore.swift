import Foundation

@MainActor
protocol SizeHistoryStore {
    func records(for service: String) -> [SizeRecord]
    func append(
        _ record: SizeRecord,
        for service: String
    )
}

@MainActor
struct DefaultSizeHistoryStore: SizeHistoryStore {
    private static let maxRecords = 30

    private let defaults: UserDefaults
    private let calendar: Calendar

    init(
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func records(for service: String) -> [SizeRecord] {
        guard let data = defaults.data(forKey: UserDefaults.Key.sizeHistory(service)),
              let records = try? JSONDecoder().decode([SizeRecord].self, from: data)
        else { return [] }
        return records
    }

    /// Keeps one record per day: a record from a day that already has one replaces it.
    func append(
        _ record: SizeRecord,
        for service: String
    ) {
        var records = records(for: service)
        if let last = records.last, calendar.isDate(last.date, inSameDayAs: record.date) {
            records.removeLast()
        }
        records.append(record)
        if records.count > Self.maxRecords {
            records = Array(records.suffix(Self.maxRecords))
        }
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: UserDefaults.Key.sizeHistory(service))
        }
    }
}
