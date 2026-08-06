import Foundation

struct SizeHistoryStore {
    private static let maxRecords = 30

    static func records(for service: String) -> [SizeRecord] {
        guard let data = UserDefaults.standard.data(forKey: key(for: service)),
              let records = try? JSONDecoder().decode([SizeRecord].self, from: data)
        else { return [] }
        return records
    }

    static func append(_ record: SizeRecord, for service: String) {
        var records = records(for: service)
        records.append(record)
        if records.count > maxRecords {
            records = Array(records.suffix(maxRecords))
        }
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: key(for: service))
        }
    }

    private static func key(for service: String) -> String {
        "size_history_\(service)"
    }
}
