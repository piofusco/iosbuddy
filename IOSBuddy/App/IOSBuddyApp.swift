import SwiftUI

@main
struct IOSBuddyApp: App {
    @State private var viewModel = MenuViewModel()

    var body: some Scene {
        MenuBarExtra("IOSBuddy", image: ImageAsset.menuBarIcon.rawValue) {
            MenuView()
                .environment(viewModel)
        }
        .menuBarExtraStyle(.window)
    }
}
