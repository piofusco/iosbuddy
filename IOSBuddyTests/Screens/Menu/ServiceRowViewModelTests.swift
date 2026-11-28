import Foundation
import Testing
@testable import IOSBuddy

@MainActor
struct ServiceRowViewModelTests {
    let settings = MockSettingsStore()
    let historyStore = MockSizeHistoryStore()
    let notifications = MockNotificationService()
    let taskLauncher = MockTaskLauncher()

    func makeSubject(service: any CleanableService) -> ServiceRowViewModel {
        ServiceRowViewModel(
            service: service,
            settings: settings,
            historyStore: historyStore,
            notifications: notifications,
            taskLauncher: taskLauncher
        )
    }

    func makeSubject(
        name: String = "Test",
        totalSize: Int64 = 0
    ) -> (ServiceRowViewModel, MockCleanableService) {
        let mock = MockCleanableService(name: name, totalSize: totalSize)
        return (makeSubject(service: mock), mock)
    }

    // MARK: - Refresh

    @Test func `refresh - fetches size from service and stores raw bytes`() async {
        let (vm, mock) = makeSubject(totalSize: 1_000_000)
        await vm.refresh()
        #expect(mock.totalSizeInvocations == 1)
        #expect(vm.rawBytes == 1_000_000)
        #expect(!vm.formattedSize.isEmpty)
    }

    @Test func `refresh - records the measured size in history`() async {
        let (vm, _) = makeSubject(name: "Derived Data", totalSize: 4_000)
        await vm.refresh()
        #expect(historyStore.records(for: "Derived Data").map(\.bytes) == [4_000])
    }

    // MARK: - Clear

    @Test func `clear - calls service clear then refreshes`() async {
        let (vm, mock) = makeSubject()
        await vm.clear()
        #expect(mock.clearInvocations == 1)
        #expect(mock.totalSizeInvocations == 1)
        #expect(vm.lastClearedAt != nil)
        #expect(vm.error == nil)
    }

    @Test func `clear - on service error sets error message`() async {
        let (vm, mock) = makeSubject()
        mock.nextClearError = URLError(.cannotRemoveFile)
        await vm.clear()
        #expect(vm.error != nil)
        #expect(vm.lastClearedAt == nil)
        #expect(mock.clearInvocations == 1)
    }

    @Test func `clear - isClearing is false after completion`() async {
        let (vm, mock) = makeSubject()
        await vm.clear()
        #expect(vm.isClearing == false)
        #expect(mock.clearInvocations == 1)
    }

    @Test func `clear - clears previous error before attempting`() async {
        let (vm, mock) = makeSubject()
        mock.nextClearError = URLError(.cannotRemoveFile)
        await vm.clear()
        #expect(vm.error != nil)
        mock.nextClearError = nil
        await vm.clear()
        #expect(vm.error == nil)
    }

    @Test func `clear - records the post-clear size in history once`() async {
        let (vm, mock) = makeSubject(name: "Derived Data", totalSize: 5_000)
        mock.nextTotalSize = 0
        await vm.clear()
        #expect(historyStore.appendInvocations == 1)
        #expect(historyStore.records(for: "Derived Data").map(\.bytes) == [0])
    }

    @Test func `clear - returns the bytes freed`() async {
        let (vm, mock) = makeSubject(totalSize: 5_000)
        await vm.refresh()
        mock.nextTotalSize = 1_000
        let freed = await vm.clear()
        #expect(freed == 4_000)
    }

    @Test func `clear - returns zero when clearing fails`() async {
        let (vm, mock) = makeSubject(totalSize: 5_000)
        await vm.refresh()
        mock.nextClearError = URLError(.cannotRemoveFile)
        let freed = await vm.clear()
        #expect(freed == 0)
    }

    @Test func `clear - notifies when notifications are enabled`() async {
        let (vm, _) = makeSubject()
        await vm.clear()
        #expect(notifications.notifyClearedInvocations == 1)
    }

    @Test func `clear - does not notify when notifications are disabled`() async {
        settings.notificationsEnabled = false
        let (vm, _) = makeSubject()
        await vm.clear()
        #expect(notifications.notifyClearedInvocations == 0)
    }

    @Test func `clear - does not notify when told not to`() async {
        let (vm, _) = makeSubject()
        await vm.clear(notifies: false)
        #expect(notifications.notifyClearedInvocations == 0)
    }

    // MARK: - Intents

    @Test func `clearTapped - marks clearing immediately and launches the clear`() async {
        let (vm, mock) = makeSubject()
        vm.clearTapped()
        #expect(vm.isClearing)
        #expect(taskLauncher.launchCount == 1)
        await taskLauncher.runPending()
        #expect(mock.clearInvocations == 1)
        #expect(vm.isClearing == false)
    }

    @Test func `clearTapped - ignores a repeat tap while clearing`() {
        let (vm, _) = makeSubject()
        vm.clearTapped()
        vm.clearTapped()
        #expect(taskLauncher.launchCount == 1)
    }

    @Test func `clearProjectTapped - clears the project through the derived data service`() async {
        let service = MockDerivedDataService()
        let vm = makeSubject(service: service)
        let project = DerivedDataProject(
            name: "App-abc",
            url: URL(filePath: "/tmp/App-abc"),
            size: 10
        )
        vm.clearProjectTapped(project)
        #expect(taskLauncher.launchCount == 1)
        await taskLauncher.runPending()
        #expect(service.clearProjectInvocations == 1)
    }

    // MARK: - Derived Data breakdown

    @Test func `supportsProjectBreakdown - true for any derived data service`() {
        let vm = makeSubject(service: MockDerivedDataService())
        #expect(vm.supportsProjectBreakdown)
    }

    @Test func `supportsProjectBreakdown - false for other services`() {
        let (vm, _) = makeSubject()
        #expect(vm.supportsProjectBreakdown == false)
    }

    @Test func `refreshProjects - loads projects from the derived data service`() async {
        let service = MockDerivedDataService()
        service.nextProjects = [
            DerivedDataProject(
                name: "App-abc",
                url: URL(filePath: "/tmp/App-abc"),
                size: 10
            )
        ]
        let vm = makeSubject(service: service)
        await vm.refreshProjects()
        #expect(vm.derivedDataProjects?.map(\.name) == ["App-abc"])
    }

    // MARK: - Settings

    @Test func `isIncludedInClearAll - reads and writes the settings store`() {
        settings.excludedFromClearAll = ["Test"]
        let (vm, _) = makeSubject(name: "Test")
        #expect(vm.isIncludedInClearAll == false)
        vm.isIncludedInClearAll = true
        #expect(settings.isIncludedInClearAll("Test"))
    }
}
