import Foundation
import Testing
@testable import IOSBuddy

@MainActor struct MenuViewModelTests {
    func makeSubject(services: [any CleanableService] = []) -> MenuViewModel {
        MenuViewModel(services: services)
    }

    @Test func `rows - count matches services`() async {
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

    @Test func `refreshAll - updates totalSize to sum of all rows`() async {
        let s1 = MockCleanableService(name: "A", totalSize: 500_000)
        let s2 = MockCleanableService(name: "B", totalSize: 500_000)
        let vm = makeSubject(services: [s1, s2])
        await vm.refreshAll()
        #expect(vm.rows[0].rawBytes == 500_000)
        #expect(vm.rows[1].rawBytes == 500_000)
        #expect(!vm.totalSize.isEmpty)
    }

    @Test func `updateTotal - sums rawBytes from all rows`() async {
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

    @Test func `clearAll - calls clear on every service`() async {
        let s1 = MockCleanableService(name: "A")
        let s2 = MockCleanableService(name: "B")
        let vm = makeSubject(services: [s1, s2])
        await vm.clearAll()
        #expect(s1.clearInvocations == 1)
        #expect(s2.clearInvocations == 1)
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
}
