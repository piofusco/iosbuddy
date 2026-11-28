import Foundation
import Testing
@testable import IOSBuddy

@MainActor
struct MenuViewModelTests {
    let settings = MockSettingsStore()
    let historyStore = MockSizeHistoryStore()
    let launchAtLogin = MockLaunchAtLoginService()
    let notifications = MockNotificationService()
    let simulatorService = MockSimulatorDeviceService()
    let runningApps = MockRunningAppsProvider()
    let taskLauncher = MockTaskLauncher()
    let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)

    func makeSubject(
        services: [any CleanableService] = [],
        diskSpace: MockDiskSpaceProvider = MockDiskSpaceProvider()
    ) -> MenuViewModel {
        MenuViewModel(
            services: services,
            settings: settings,
            historyStore: historyStore,
            launchAtLogin: launchAtLogin,
            notifications: notifications,
            simulatorService: simulatorService,
            diskSpace: diskSpace,
            runningApps: runningApps,
            taskLauncher: taskLauncher,
            now: { [fixedNow] in fixedNow }
        )
    }

    private func device(
        id: String = "ABC",
        state: String = "Shutdown"
    ) -> SimulatorDevice {
        SimulatorDevice(
            id: id,
            name: "iPhone 17",
            runtime: "com.apple.CoreSimulator.SimRuntime.iOS-26-0",
            state: state,
            dataPathSize: 0
        )
    }

    // MARK: - Rows and totals

    @Test func `rows - count matches services`() {
        let vm = makeSubject(services: [
            MockCleanableService(name: "A"),
            MockCleanableService(name: "B"),
            MockCleanableService(name: "C")
        ])
        #expect(vm.rows.count == 3)
    }

    @Test func `refreshAll - calls totalSize on every service`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 1_000_000)
        let s2 = MockCleanableService(name: "B", totalSize: 2_000_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        #expect(s1.totalSizeInvocations == 1)
        #expect(s2.totalSizeInvocations == 1)
    }

    @Test func `refreshAll - stores each row's raw bytes`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 500_000)
        let s2 = MockCleanableService(name: "B", totalSize: 700_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        #expect(vm.rows.map(\.rawBytes) == [500_000, 700_000])
    }

    @Test func `refreshAll - formats totalSize as the sum of all rows`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 1_000_000)
        let s2 = MockCleanableService(name: "B", totalSize: 3_000_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        let expected = ByteCountFormatter.string(fromByteCount: 4_000_000, countStyle: .file)
        #expect(vm.totalSize == expected)
    }

    @Test func `refreshAll - updates totalBytes to sum of all rows`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 1_000_000)
        let s2 = MockCleanableService(name: "B", totalSize: 3_000_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        #expect(vm.totalBytes == 4_000_000)
    }

    @Test func `refreshAll - warns when free space is below the threshold`() async {
        settings.diskWarningThresholdGB = 10
        let vm = makeSubject(diskSpace: MockDiskSpaceProvider(nextFreeBytes: 5 * 1_024 * 1_024 * 1_024))
        await vm.refreshAll()
        #expect(vm.showLowDiskWarning)
    }

    @Test func `refreshAll - no warning when free space is above the threshold`() async {
        settings.diskWarningThresholdGB = 10
        let vm = makeSubject(diskSpace: MockDiskSpaceProvider(nextFreeBytes: 50 * 1_024 * 1_024 * 1_024))
        await vm.refreshAll()
        #expect(vm.showLowDiskWarning == false)
    }

    @Test func `refreshAll - detects a running Xcode`() async {
        runningApps.runningBundleIdentifiers = ["com.apple.dt.Xcode"]
        let vm = makeSubject()
        await vm.refreshAll()
        #expect(vm.isXcodeRunning)
    }

    @Test func `defaultServices - no service measures folders another one already covers`() {
        let names = MenuViewModel.defaultServices().map(\.name)
        #expect(!names.contains("Build Caches"))
        #expect(Set(names).count == names.count)
    }

    // MARK: - Clear All

    @Test func `clearAll - calls clear on every service`() async {
        let s1 = MockCleanableService(name: "A")
        let s2 = MockCleanableService(name: "B")
        let vm = makeSubject(services: [s1, s2])
        await vm.clearAll()
        #expect(s1.clearInvocations == 1)
        #expect(s2.clearInvocations == 1)
    }

    @Test func `clearAll - skips rows excluded from Clear All`() async {
        settings.excludedFromClearAll = ["B"]
        let s1 = MockCleanableService(name: "A")
        let s2 = MockCleanableService(name: "B")
        let vm = makeSubject(services: [s1, s2])
        await vm.clearAll()
        #expect(s1.clearInvocations == 1)
        #expect(s2.clearInvocations == 0)
    }

    @Test func `clearAll - updates totalBytes after clearing`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 1_000_000)
        let s2 = MockCleanableService(name: "B", totalSize: 2_000_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        s1.nextTotalSize = 0
        s2.nextTotalSize = 0
        await vm.clearAll()
        #expect(vm.totalBytes == 0)
    }

    @Test func `clearAll - isClearing is false after completion`() async {
        let vm = makeSubject(services: [MockCleanableService(name: "A")])
        await vm.clearAll()
        #expect(vm.isClearing == false)
    }

    @Test func `clearAll - sends one summary notification with the total freed`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 1_000)
        let s2 = MockCleanableService(name: "B", totalSize: 2_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        s1.nextTotalSize = 0
        s2.nextTotalSize = 0
        await vm.clearAll()
        #expect(notifications.notifyClearedInvocations == 0)
        #expect(notifications.notifyClearedAllInvocations == 1)
        #expect(notifications.lastClearedAllBytesFreed == 3_000)
    }

    @Test func `clearAll - no notification when notifications are disabled`() async {
        settings.notificationsEnabled = false
        let vm = makeSubject(services: [MockCleanableService(name: "A", totalSize: 1_000)])
        await vm.clearAll()
        #expect(notifications.notifyClearedInvocations == 0)
        #expect(notifications.notifyClearedAllInvocations == 0)
    }

    // MARK: - Intents

    @Test func `refreshTapped - launches one refresh and ignores repeat taps`() async {
        let service = MockCleanableService(name: "A", totalSize: 1_000)
        let vm = makeSubject(services: [service])
        vm.refreshTapped()
        vm.refreshTapped()
        #expect(taskLauncher.launchCount == 1)
        await taskLauncher.runPending()
        #expect(vm.totalBytes == 1_000)
    }

    @Test func `refreshTapped - allows another refresh once the first finishes`() async {
        let vm = makeSubject(services: [MockCleanableService(name: "A")])
        vm.refreshTapped()
        await taskLauncher.runPending()
        vm.refreshTapped()
        #expect(taskLauncher.launchCount == 2)
    }

    @Test func `clearAllTapped - marks clearing immediately and ignores repeat taps`() async {
        let service = MockCleanableService(name: "A")
        let vm = makeSubject(services: [service])
        vm.clearAllTapped()
        #expect(vm.isClearing)
        vm.clearAllTapped()
        #expect(taskLauncher.launchCount == 1)
        await taskLauncher.runPending()
        #expect(service.clearInvocations == 1)
        #expect(vm.isClearing == false)
    }

    @Test func `deleteSimulatorTapped - deletes the device and reloads the list`() async {
        let vm = makeSubject()
        vm.deleteSimulatorTapped(device())
        #expect(taskLauncher.launchCount == 1)
        await taskLauncher.runPending()
        #expect(simulatorService.deleteInvocations == 1)
        #expect(simulatorService.devicesInvocations == 1)
    }

    // MARK: - Auto-clear

    @Test func `checkAutoClear - clears when the interval has passed`() async {
        settings.autoClearSchedule = .daily
        settings.lastAutoClearAt = fixedNow.addingTimeInterval(-2 * 86_400)
        let service = MockCleanableService(name: "A")
        let vm = makeSubject(services: [service])
        vm.checkAutoClear()
        await taskLauncher.runPending()
        #expect(service.clearInvocations == 1)
        #expect(settings.lastAutoClearAt == fixedNow)
    }

    @Test func `checkAutoClear - does nothing before the interval has passed`() async {
        settings.autoClearSchedule = .daily
        settings.lastAutoClearAt = fixedNow.addingTimeInterval(-3_600)
        let service = MockCleanableService(name: "A")
        let vm = makeSubject(services: [service])
        vm.checkAutoClear()
        await taskLauncher.runPending()
        #expect(service.clearInvocations == 0)
    }

    @Test func `checkAutoClear - does nothing when the schedule is never`() async {
        settings.autoClearSchedule = .never
        settings.lastAutoClearAt = fixedNow.addingTimeInterval(-30 * 86_400)
        let service = MockCleanableService(name: "A")
        let vm = makeSubject(services: [service])
        vm.checkAutoClear()
        await taskLauncher.runPending()
        #expect(service.clearInvocations == 0)
    }

    @Test func `checkAutoClear - first check starts the clock without clearing`() async {
        settings.autoClearSchedule = .daily
        settings.lastAutoClearAt = nil
        let service = MockCleanableService(name: "A")
        let vm = makeSubject(services: [service])
        vm.checkAutoClear()
        await taskLauncher.runPending()
        #expect(service.clearInvocations == 0)
        #expect(settings.lastAutoClearAt == fixedNow)
    }

    @Test func `autoClearSchedule - changing it saves it and restarts the clock`() {
        settings.lastAutoClearAt = fixedNow.addingTimeInterval(-10 * 86_400)
        let vm = makeSubject()
        vm.autoClearSchedule = .weekly
        #expect(settings.autoClearSchedule == .weekly)
        #expect(settings.lastAutoClearAt == fixedNow)
    }

    // MARK: - Launch at login

    @Test func `toggleLaunchAtLogin - flips the login item`() {
        let vm = makeSubject()
        vm.toggleLaunchAtLogin()
        #expect(launchAtLogin.isEnabled)
        #expect(vm.launchAtLoginError == nil)
    }

    @Test func `toggleLaunchAtLogin - shows the error when it fails`() {
        launchAtLogin.nextSetEnabledError = URLError(.unknown)
        let vm = makeSubject()
        vm.toggleLaunchAtLogin()
        #expect(launchAtLogin.isEnabled == false)
        #expect(vm.launchAtLoginError != nil)
    }

    // MARK: - Simulators

    @Test func `refreshSimulators - loads devices`() async {
        simulatorService.nextDevices = [device(id: "A"), device(id: "B")]
        let vm = makeSubject()
        await vm.refreshSimulators()
        #expect(vm.simulatorDevices.map(\.id) == ["A", "B"])
        #expect(vm.isLoadingSimulators == false)
        #expect(vm.simulatorError == nil)
    }

    @Test func `refreshSimulators - shows the error when simctl fails`() async {
        simulatorService.nextError = SimulatorError.commandFailed(1)
        let vm = makeSubject()
        await vm.refreshSimulators()
        #expect(vm.simulatorError != nil)
    }
}
