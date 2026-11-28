import UserNotifications

@MainActor
protocol NotificationService {
    func requestAuthorization() async
    func notifyCleared(
        serviceName: String,
        bytesFreed: Int64
    )
    func notifyClearedAll(bytesFreed: Int64)
}

@MainActor
struct DefaultNotificationService: NotificationService {
    func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func notifyCleared(
        serviceName: String,
        bytesFreed: Int64
    ) {
        post(
            title: "\(serviceName) cleared",
            bytesFreed: bytesFreed
        )
    }

    func notifyClearedAll(bytesFreed: Int64) {
        post(
            title: "Caches cleared",
            bytesFreed: bytesFreed
        )
    }

    private func post(
        title: String,
        bytesFreed: Int64
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        let size = ByteCountFormatter.string(fromByteCount: bytesFreed, countStyle: .file)
        content.body = "\(size) freed"
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
