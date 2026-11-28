import Foundation

extension UserDefaults {
    /// Every key IOSBuddy stores. Keep the raw strings stable: changing one loses the saved value.
    enum Key {
        static let notificationsEnabled = "notificationsEnabled"
        static let diskWarningThresholdGB = "diskWarningThresholdGB"
        static let autoClearSchedule = "autoClearSchedule"
        static let lastAutoClearAt = "lastAutoClearAt"

        static func includedInClearAll(_ serviceName: String) -> String {
            "clearAll_\(serviceName)"
        }

        static func sizeHistory(_ serviceName: String) -> String {
            "size_history_\(serviceName)"
        }
    }
}
