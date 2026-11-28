import Foundation

/// Starts fire-and-forget work: work the caller doesn't wait for, such as clearing a cache after
/// a tap.
///
/// View models take a `TaskLauncher` instead of writing `Task {}`. In tests, `MockTaskLauncher`
/// holds the work until the test runs it, so tests stay deterministic.
@MainActor
protocol TaskLauncher {
    func launch(_ operation: @escaping @MainActor () async -> Void)
}

@MainActor
struct DefaultTaskLauncher: TaskLauncher {
    func launch(_ operation: @escaping @MainActor () async -> Void) {
        Task { await operation() }
    }
}
