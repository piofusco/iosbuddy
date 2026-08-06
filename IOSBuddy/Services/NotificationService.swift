import UserNotifications

struct NotificationService {
    static func requestAuthorization() async {
        try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    static func notify(serviceName: String, bytesFreed: Int64) {
        let content = UNMutableNotificationContent()
        content.title = "\(serviceName) cleared"
        let size = ByteCountFormatter.string(fromByteCount: bytesFreed, countStyle: .file)
        content.body = "\(size) freed"
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
