import Foundation

struct AppSettings {
    static var notificationsEnabled: Bool {
        get {
            guard UserDefaults.standard.object(forKey: "notificationsEnabled") != nil else { return true }
            return UserDefaults.standard.bool(forKey: "notificationsEnabled")
        }
        set { UserDefaults.standard.set(newValue, forKey: "notificationsEnabled") }
    }

    static var diskWarningThresholdGB: Double {
        get {
            let val = UserDefaults.standard.double(forKey: "diskWarningThresholdGB")
            return val == 0 ? 10.0 : val
        }
        set { UserDefaults.standard.set(newValue, forKey: "diskWarningThresholdGB") }
    }
}
