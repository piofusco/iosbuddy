import Foundation

enum AutoClearSchedule: String, CaseIterable, Codable {
    case never = "Never"
    case daily = "Daily"
    case weekly = "Weekly"

    var interval: TimeInterval? {
        switch self {
        case .never: nil
        case .daily: 86_400
        case .weekly: 604_800
        }
    }
}
