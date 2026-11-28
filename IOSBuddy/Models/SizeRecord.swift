import Foundation

struct SizeRecord: Codable, Identifiable {
    let id: UUID
    let date: Date
    let bytes: Int64

    init(
        bytes: Int64,
        date: Date = .now
    ) {
        self.id = UUID()
        self.date = date
        self.bytes = bytes
    }
}
