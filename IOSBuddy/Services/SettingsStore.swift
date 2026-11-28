import Foundation

@MainActor
protocol SettingsStore: AnyObject {
    var notificationsEnabled: Bool { get set }
    var diskWarningThresholdGB: Double { get set }
    var autoClearSchedule: AutoClearSchedule { get set }
    var lastAutoClearAt: Date? { get set }
    func isIncludedInClearAll(_ serviceName: String) -> Bool
    func setIncludedInClearAll(
        _ included: Bool,
        for serviceName: String
    )
}

@MainActor
final class DefaultSettingsStore: SettingsStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var notificationsEnabled: Bool {
        get {
            guard defaults.object(forKey: UserDefaults.Key.notificationsEnabled) != nil else { return true }
            return defaults.bool(forKey: UserDefaults.Key.notificationsEnabled)
        }
        set { defaults.set(newValue, forKey: UserDefaults.Key.notificationsEnabled) }
    }

    var diskWarningThresholdGB: Double {
        get {
            let value = defaults.double(forKey: UserDefaults.Key.diskWarningThresholdGB)
            return value == 0 ? 10.0 : value
        }
        set { defaults.set(newValue, forKey: UserDefaults.Key.diskWarningThresholdGB) }
    }

    var autoClearSchedule: AutoClearSchedule {
        get {
            defaults.string(forKey: UserDefaults.Key.autoClearSchedule)
                .flatMap(AutoClearSchedule.init(rawValue:)) ?? .never
        }
        set { defaults.set(newValue.rawValue, forKey: UserDefaults.Key.autoClearSchedule) }
    }

    var lastAutoClearAt: Date? {
        get { defaults.object(forKey: UserDefaults.Key.lastAutoClearAt) as? Date }
        set { defaults.set(newValue, forKey: UserDefaults.Key.lastAutoClearAt) }
    }

    func isIncludedInClearAll(_ serviceName: String) -> Bool {
        let key = UserDefaults.Key.includedInClearAll(serviceName)
        guard defaults.object(forKey: key) != nil else { return true }
        return defaults.bool(forKey: key)
    }

    func setIncludedInClearAll(
        _ included: Bool,
        for serviceName: String
    ) {
        defaults.set(included, forKey: UserDefaults.Key.includedInClearAll(serviceName))
    }
}
