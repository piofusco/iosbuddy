import Foundation
@testable import IOSBuddy

@MainActor
final class MockSettingsStore: SettingsStore {
    var notificationsEnabled = true
    var diskWarningThresholdGB = 10.0
    var autoClearSchedule = AutoClearSchedule.never
    var lastAutoClearAt: Date? = nil
    var excludedFromClearAll: Set<String> = []

    func isIncludedInClearAll(_ serviceName: String) -> Bool {
        !excludedFromClearAll.contains(serviceName)
    }

    func setIncludedInClearAll(
        _ included: Bool,
        for serviceName: String
    ) {
        if included {
            excludedFromClearAll.remove(serviceName)
        } else {
            excludedFromClearAll.insert(serviceName)
        }
    }
}
