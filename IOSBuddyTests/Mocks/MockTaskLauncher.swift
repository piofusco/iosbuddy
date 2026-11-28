import Foundation
@testable import IOSBuddy

/// Holds launched work until the test calls `runPending()`. Intents can then be asserted in two
/// steps: the synchronous state right after the tap, and the result once the work has run.
@MainActor
final class MockTaskLauncher: TaskLauncher {
    private(set) var launchCount = 0
    private var pending: [@MainActor () async -> Void] = []

    func launch(_ operation: @escaping @MainActor () async -> Void) {
        launchCount += 1
        pending.append(operation)
    }

    func runPending() async {
        while !pending.isEmpty {
            let operation = pending.removeFirst()
            await operation()
        }
    }
}
