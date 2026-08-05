import Foundation
import Testing
@testable import IOSBuddy

@MainActor struct MenuViewModelTests {
    func makeSubject(size: String = "4.2 GB") -> (MenuViewModel, MockDerivedDataService) {
        let mock = MockDerivedDataService()
        mock.nextFormattedSize = size
        return (MenuViewModel(service: mock), mock)
    }

    @Test func `refresh - fetches derived data size from service`() async {
        let (vm, mock) = makeSubject(size: "8.1 GB")
        await vm.refresh()
        #expect(vm.derivedDataSize == "8.1 GB")
        #expect(mock.formattedSizeInvocations == 1)
    }

    @Test func `clear - calls service clear then refreshes size`() async {
        let (vm, mock) = makeSubject(size: "2.0 GB")
        mock.nextFormattedSize = "0 bytes"
        await vm.clear()
        #expect(mock.clearInvocations == 1)
        #expect(vm.derivedDataSize == "0 bytes")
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
