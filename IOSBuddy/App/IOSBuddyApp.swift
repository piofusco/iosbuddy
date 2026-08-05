import SwiftUI

@main
struct IOSBuddyApp: App {
    @State private var viewModel = MenuViewModel()

    var body: some Scene {
        MenuBarExtra("IOSBuddy", systemImage: "hammer.fill") {
            MenuView()
                .environment(viewModel)
        }
        .menuBarExtraStyle(.window)
    }
}
