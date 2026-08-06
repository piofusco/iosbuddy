import Foundation

struct SizeRecord: Codable, Identifiable {
    let id: UUID
    let date: Date
    let bytes: Int64

    init(bytes: Int64) {
        self.id = UUID()
        self.date = .now
        self.bytes = bytes
    }
}
