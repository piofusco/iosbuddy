import Foundation
@testable import IOSBuddy

@MainActor
final class MockNotificationService: NotificationService {
    private(set) var requestAuthorizationInvocations = 0
    private(set) var notifyClearedInvocations = 0
    private(set) var notifyClearedAllInvocations = 0
    private(set) var lastClearedAllBytesFreed: Int64? = nil

    func requestAuthorization() async {
        requestAuthorizationInvocations += 1
    }

    func notifyCleared(
        serviceName: String,
        bytesFreed: Int64
    ) {
        notifyClearedInvocations += 1
    }

    func notifyClearedAll(bytesFreed: Int64) {
        notifyClearedAllInvocations += 1
        lastClearedAllBytesFreed = bytesFreed
    }
}
