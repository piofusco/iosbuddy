import Foundation
import Testing
@testable import IOSBuddy

@MainActor struct ServiceRowViewModelTests {
    func makeSubject(name: String = "Test", totalSize: Int64 = 0) -> (ServiceRowViewModel, MockCleanableService) {
        let mock = MockCleanableService(name: name, totalSize: totalSize)
        return (ServiceRowViewModel(service: mock), mock)
    }

    @Test func `refresh - fetches size from service and stores raw bytes`() async {
        let (vm, mock) = makeSubject(totalSize: 1_000_000)
        await vm.refresh()
        #expect(mock.totalSizeInvocations == 1)
        #expect(vm.rawBytes == 1_000_000)
        #expect(!vm.formattedSize.isEmpty)
    }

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
}
